# Software-Defined Networking & Zero-Trust Ingress

**LambertLab** layers **Cilium eBPF** primary pod networking, **Kube-OVN** Geneve L2 virtual private clouds via **Multus**, **CoreDNS** split-horizon resolution, and a **Tailscale + Cloudflare + Traefik** two-tier edge ingress.

---

## 🌐 End-to-End Network Topology

```mermaid
graph TD
    Client["Remote Client"] --> CF["Cloudflare DNS (*.lambertlab.us)<br/>Multi-A Round-Robin"]
    CF --> TS["Tailscale WireGuard Mesh<br/>Direct Peer-to-Peer Encryption"]
    TS --> Traefik["Traefik Edge Ingress :443<br/>Wildcard TLS + IP ACLs"]

    subgraph Cilium["Cilium eBPF Primary CNI (10.244.0.0/16)"]
        Traefik --> GuacPod["Guacamole Gateway :8080"]
        Traefik --> KibanaPod["Kibana SIEM :5601"]
        CoreDNS["CoreDNS Forwarder"]
        KibanaPod --> Elasticsearch["Elasticsearch (:9200 mTLS)"]
    end

    subgraph OVN["Kube-OVN Geneve L2 VPC (ovn-ad-vpc / 10.10.0.0/24)"]
        OVNSwitch["Kube-OVN Geneve Overlay"]
        OPNsense["OPNsense Firewall VM<br/>Gateway 10.10.0.1"] <--> OVNSwitch
        GuacPod -.->|"Multus Dual-Homed NIC"| OVNSwitch
        OVNSwitch --> DC01["DC01 Active Directory<br/>10.10.0.10 (:636 LDAPS)"]
        OVNSwitch --> Win11["Windows 11 / SQL / BI VMs"]
        CoreDNS -.->|"Multus Dual-Homed NIC"| DC01
    end
```

---

## 🚪 Zero-Exposure Edge Ingress

Cluster applications are never exposed to the public internet or inbound router port forwarding:

1. **Cloudflare Multi-A Round-Robin:** Terraform manages `*.lambertlab.us` records pointing directly to nodes' Tailscale WireGuard IPv4 addresses.
2. **True Client IP Preservation:** Because connections terminate over node-to-node Tailscale sockets rather than an intermediate NAT proxy, Traefik receives authentic source client IPs for L7 ACL enforcement.
3. **Automated Wildcard PKI:** Cert-Manager resolves Cloudflare DNS-01 ACME challenges to maintain a cluster-wide `*.lambertlab.us` TLS certificate in `kube-system`.

---

## 🛡️ Two-Tier Zero-Trust Edge Access Control

Traefik `Middleware` policies inspect source client IPs at the ingress edge *before* traffic ever reaches application pods or SSO screens:

```mermaid
graph TD
    subgraph ClientTiers["Tailscale Mesh Clients"]
        AdminClients["Admin Endpoints<br/>(Workstations, Cluster Nodes)"]
        MediaClients["Trusted Media Clients<br/>(Family Streaming Devices)"]
        Untrusted["External / Unauthorized IPs"]
    end

    subgraph TraefikMiddlewares["Traefik Edge Middlewares"]
        AdminACL["admin-only-access"]
        MediaACL["media-user-access"]
    end

    subgraph ProtectedWorkloads["Protected Services"]
        AdminPortal["Control Plane & Admin UIs<br/>(ArgoCD, Vault, Guacamole, ARR Suite)"]
        MediaPortal["Consumer Portal<br/>(Jellyfin)"]
    end

    AdminClients -->|"Allow"| AdminACL
    MediaClients -->|"403 Forbidden"| AdminACL
    Untrusted -->|"403 Forbidden"| AdminACL

    AdminClients -->|"Allow"| MediaACL
    MediaClients -->|"Allow"| MediaACL
    Untrusted -->|"403 Forbidden"| MediaACL

    AdminACL --> AdminPortal
    MediaACL --> MediaPortal
```

---

## 🌉 Kube-OVN Software-Defined L2 VPC

To provide Active Directory and enterprise VMs with an isolated Layer 2 broadcast domain decoupled from physical host bridges and `iptables` routing rules, LambertLab pairs **Cilium** (primary `eth0`) with **Kube-OVN** (secondary `net1` via Multus CNI):

* **Geneve UDP Encapsulation:** Decouples VM L2 networking from host bridge enslavement, `iptables` `FORWARD` drops, and multicast VXLAN limits.
* **3-Node HA OVSDB Raft:** OVN Northbound and Southbound databases synchronize across the three control-plane nodes.
* **Embedded IPAM & DHCP:** Delivers `10.10.0.0/24` leases, OPNsense gateway routing (`10.10.0.1`), and Active Directory DNS (`10.10.0.10`) natively to KubeVirt VMs and dual-homed pods (Guacamole, CoreDNS).

---

## 🔗 Tailscale Subnet Routing into Kube-OVN

To give authorized Tailscale clients direct Layer 3 reachability into the isolated `ovn-ad-vpc` overlay (`10.10.0.0/24`) without exposing workloads publicly or funneling every session through Guacamole, the **Tailscale Kubernetes Operator** (`tailscale` namespace, ArgoCD Wave 7) deploys a dual-homed subnet router pod:

```mermaid
flowchart LR
    Client["Tailscale Client / lenovo"] -->|"WireGuard / DERP (10.10.0.0/24 + ad.lambertlab.us)"| TS["ts-ovn-ad-vpc-router (k8s-ovn-ad-vpc)"]
    subgraph Pod["Dual-Homed Subnet Router Pod"]
        TS
        ETH0["eth0: Cilium Pod Network"]
        NET1["net1: Multus vms/ovn-ad-vpc (10.10.0.25)"]
    end
    NET1 -->|"DNS 53 / LDAP 389"| DC01["DC01 (10.10.0.10)"]
    NET1 -->|"RDP 3389"| WIN11["WIN11-01 (10.10.0.24)"]
    NET1 -->|"TDS 1433"| SQL01["SQL01 (10.10.0.19)"]
    NET1 -->|"HTTPS 443"| PBIRS["PBIRS01 (10.10.0.20)"]
```

* **`ProxyClass` + `Connector` Architecture:** `ProxyClass/ovn-ad-vpc-multus` injects the `k8s.v1.cni.cncf.io/networks: vms/ovn-ad-vpc` Multus annotation onto the `Connector/ovn-ad-vpc-router` StatefulSet pod, giving it both a Cilium control-plane/WireGuard interface (`eth0`) and a native `ovn-ad-vpc` interface (`net1`) while advertising `10.10.0.0/24` to the tailnet.
* **Kube-OVN IPAM vs. VM DHCP:** Unlike KubeVirt VMs that request DHCP leases over `managedTap`, the subnet-router pod receives its `10.10.0.25` address directly from Kube-OVN CNI IPAM at pod startup and releases it automatically on termination.
* **Tailscale Split DNS (`ad.lambertlab.us`):** Tailscale Admin Console routes `ad.lambertlab.us` DNS queries directly to `DC01` (`10.10.0.10`) over `k8s-ovn-ad-vpc`, enabling seamless hostname resolution (`dc01.ad.lambertlab.us`, `win11-01.ad.lambertlab.us`, `pbirs01.ad.lambertlab.us`) across Tailscale clients.
* **Linux `--accept-routes` & `table 52` Hygiene:** Linux Tailscale clients must enable `tailscale set --accept-routes` to install `10.10.0.0/24` into routing table `52`. Because `table 52` takes precedence over the kernel `main` table, the physical LAN (`10.0.0.0/24`) is intentionally **not** advertised by any tailnet node—ensuring LAN workstations keep local `10.0.0.0/24` traffic on physical Ethernet (`eno1`) rather than hairpinning over Tailscale.

---

## 🔍 Split-Horizon DNS & Active Health-Checked Forwarding

```mermaid
flowchart LR
    subgraph Hairpin["External Hairpin Path (Eliminated)"]
        direction TB
        P1["Pod / VM"] -->|External Query| CF["Cloudflare DNS"]
        CF -->|Tailscale IP| TS["WireGuard Loopback"]
        TS --> T1["Traefik Ingress"]
    end

    subgraph Direct["In-Cluster Split-Horizon Path"]
        direction TB
        P2["Pod / VM"] -->|Internal Query| CD["CoreDNS Template / AD Forwarder"]
        CD -->|Dynamic CNAME / VPC Lookup| T2["Traefik ClusterIP / DC01"]
        P2 -->|Direct Sub-ms TCP| T2
    end
```

* **AD Conditional Forwarding:** CoreDNS attaches to `ovn-ad-vpc` via Multus and forwards `ad.lambertlab.us` queries directly to DC01 with fast `5s` health checks (`max_fails: 2`) to prevent 30-second UDP stalls during DC restarts.
* **Dynamic Ingress Split-Horizon:** A regex CoreDNS `template` aliases `*.lambertlab.us` internally to Traefik's live Kubernetes Service CNAME—eliminating external DNS dependency and WireGuard hairpinning while remaining immune to ClusterIP changes.

---

## 🛡️ Kernel-Level Microsegmentation & Cilium eBPF

Cilium runs in full **`kube-proxy` replacement mode**, substituting linear-scan `iptables` rules with `O(1)` eBPF kernel hash-map lookups—delivering lower service latency, native bare-metal L2 LoadBalancer VIP announcements (without MetalLB), live flow observability via **Hubble**, and non-exclusive CNI chaining alongside Multus.

Every sensitive namespace (`media`, `guacamole`, `observability`, `gaming`, `external-secrets`) enforces a centralized **Default-Deny Ingress** baseline deployed globally in ArgoCD Wave 1 before workloads schedule:

* Permits explicit intra-namespace traffic, Traefik ingress from `kube-system`, and mTLS-authenticated API server admission webhook ports.
* Enforces kernel-space packet drops via Cilium eBPF to block lateral movement if any container is compromised.
* Paired with automated Ansible host tuning (e.g., disabling problematic `e1000e` NIC segmentation offloads on Intel I219-LM controllers) for zero packet loss under load.
