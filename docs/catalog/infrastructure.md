# Service Catalog: Core Infrastructure & Networking

This section details the foundational control plane components, software-defined networking fabrics, storage drivers, and hypervisor operators supporting the **LambertLab** cluster.

---

## 📊 Quick Reference Matrix

| Component | Namespace | Version | Sync Wave | Endpoint / Scope |
| :--- | :--- | :--- | :--- | :--- |
| **ArgoCD HA** | `argocd` | Helm HA | `Wave 7` (`0` AppProjects) | `https://argocd.lambertlab.us` |
| **Headlamp** | `headlamp` | Helm `0.46.0` | `Wave 7` | `https://headlamp.lambertlab.us` |
| **Traefik Ingress** | `kube-system` | Helm `43.0.0` | `Wave 5 / 6` | Ports `80`, `443` (Edge) |
| **Cert-Manager** | `cert-manager` | Helm `v1.21.3` | `Wave 5 / 6` | `*.lambertlab.us` ACME DNS-01 |
| **Kube-OVN** | `kube-system` / `vms` | Helm `v1.17.2` | `Wave 3 / 4` | `ovn-ad-vpc` (`10.10.0.0/24`) |
| **Multus CNI** | `kube-system` | Helm `v4.3.104` | `Wave 2` | Multi-network NADs |
| **CoreDNS AD Forwarder** | `kube-system` | Config Patch | `Wave 4` | `ad.lambertlab.us:53` → `10.10.0.10` |
| **Tailscale Operator & Router** | `tailscale` | Helm `1.106.4` | `Wave 7` | `k8s-ovn-ad-vpc` (`10.10.0.0/24`) |
| **NVIDIA GPU Operator** | `gpu-operator` | Helm | `Wave 5` | `workstation` RTX A4500 |
| **Longhorn CSI** | `longhorn-system` | Helm `1.13.0` | `Wave 3` | `https://longhorn.lambertlab.us` |
| **KubeVirt & CDI** | `kubevirt` / `cdi` | `v1.10.0` / `v1.66.1` | `Wave 5 / 6` | `https://cdi.lambertlab.us` |
| **TerraMaster TOS** | `external` | Appliance OS | `Wave 7` | `https://nas.lambertlab.us` |
| **ECK Operator** | `observability` | Helm `3.5.0` | `Wave 5` | Elastic CRDs |
| **Metrics Server** | `kube-system` | Helm `3.14.0` | `Wave 2` | `metrics.k8s.io` |
| **Cilium eBPF CNI** | `kube-system` | Helm `1.20.5` | `Wave 1 / 2` | Primary CNI + L2 LB (`10.0.0.202–215`) |
| **etcd-defrag** | `kube-system` | Helm `1.7.3` | `Wave 2` | `0 */12 * * *` CronJob |

---

## 🛠️ Workload Directory

### 1. ArgoCD High Availability (HA)
**Namespace:** `argocd` · **Sync Wave:** `Wave 7` (`Wave 0` AppProjects) · **Endpoint:** `https://argocd.lambertlab.us` · <span class="pill pill-ephemeral">Redis HA Sentinel</span>

GitOps continuous delivery engine reconciling cluster state against `origin/main` across ordered synchronization waves.

??? note "HA Architecture, SSO & RBAC"
    * Multi-replica application controller and Redis Sentinel high availability.
    * Integration with Microsoft Entra ID OIDC for admin SSO.
    * Default-deny RBAC policy (`policy.default: role:''`) preventing unauthorized view access.
    * Traefik `IngressRoute` with custom internal `ServersTransport` supporting insecure backend transport.

---

### 1a. Headlamp Kubernetes Web UI
**Namespace:** `headlamp` · **Version:** Helm `0.46.0` · **Wave:** `Wave 7` · **Endpoint:** `https://headlamp.lambertlab.us` · <span class="pill pill-ephemeral">Ephemeral</span>

Extensible Kubernetes cluster dashboard for inspecting workloads, pods, logs, CRDs, and events.

??? note "Authentication, Plugins & Ingress Configuration"
    * Authenticated natively via **Microsoft Entra ID OIDC** (Authorization Code + PKCE, client secret synced from Vault via ESO) forwarding user `id_token` claims directly to `kube-apiserver` for per-user Kubernetes RBAC.
    * Protected at Traefik ingress with `default-https-redirect` and `default-admin-only-access` (LAN & Tailscale IP allowlist).
    * `pluginsManager` enabled with `headlamp_kubevirt` (`0.3.1`), `headlamp_trivy` (`0.3.2`), `headlamp_cert-manager` (`0.1.1`), and `headlamp_argocd` (`0.1.0-alpha`).

---

### 2. Traefik Edge Ingress Controller
**Namespace:** `kube-system` · **Version:** Helm `43.0.0` · **Waves:** `Wave 5` (DaemonSet), `Wave 6` (Middlewares & TLSStore) · **Ports:** `80`, `443` · <span class="pill pill-ephemeral">Ephemeral</span>

Cluster edge reverse proxy terminating external client TLS and enforcing security middlewares.

??? note "TLS, ACLs & Client IP Preservation"
    * Wildcard `TLSStore` configured in `kube-system` referencing `lambertlab-wildcard-tls`.
    * Security middlewares: `default-https-redirect` and `default-admin-only-access` restricting administrative dashboards.
    * Direct Tailscale multi-A round-robin ingress preserving remote client source IPs without intermediate SNAT.

---

### 3. Cert-Manager
**Namespace:** `cert-manager` · **Version:** Helm `v1.21.3` · **Waves:** `Wave 5` (Operator), `Wave 6` (`ClusterIssuer` & Certificate) · <span class="pill pill-ephemeral">Ephemeral</span>

Automated TLS x509 certificate management via Let's Encrypt ACME.

??? note "DNS-01 & Secret Sync Configuration"
    * `ClusterIssuer` utilizing Let's Encrypt ACME with Cloudflare DNS-01 API challenges.
    * Issues wildcard certificate `*.lambertlab.us` stored in `kube-system`.
    * Cloudflare API tokens stored in HashiCorp Vault and synchronized via External Secrets Operator.

---

### 4. Kube-OVN Software-Defined L2 VPC (`ovn-ad-vpc`)
**Namespaces:** `kube-system` (Engine) & `vms` (Networks) · **Version:** Helm `v1.17.2` · **Waves:** `Wave 3` (Engine), `Wave 4` (Subnets & NADs) · <span class="pill pill-ephemeral">Ephemeral</span>

Software-Defined Networking (SDN) overlay providing isolated Layer 2 VPCs, embedded IPAM, and Geneve UDP encapsulation.

??? note "Geneve Overlay, OVSDB Raft & DHCP"
    * Replaces legacy NMState Linux host bridge (`br-lab0`) with Geneve UDP encapsulation, eliminating host bridge boot-race lockouts, multicast VXLAN limits, and host `iptables` `FORWARD` drops.
    * VPC Subnet `ovn-ad-vpc` (`10.10.0.0/24`) configured with placeholder gateway `10.10.0.254` and `disableGatewayCheck: true` to bypass ARP reachability probes and allow OPNsense to claim `10.10.0.1`.
    * Deploys a 3-node OVSDB Raft cluster for OVN Northbound & Southbound databases across control-plane nodes (`opti74`, `opti76`, `optiplex`).
    * Embedded DHCP server delivering Active Directory DNS (`10.10.0.10`) and default gateway (`10.10.0.1`) directly to virtual machines and secondary pod interfaces.
    * *(Archived Infrastructure: NMState Operator and Linux host bridge policies have been pruned from ArgoCD.)*

---

### 5. Multus CNI (Thick CNI DaemonSet)
**Namespace:** `kube-system` · **Version:** Helm `v4.3.104` · **Wave:** `Wave 2` · <span class="pill pill-ephemeral">Ephemeral</span>

Multi-network interface plugin enabling pods and VMs to attach directly to multiple network fabrics.

??? note "NADs, `managedTap` & QoS Tuning"
    * `NetworkAttachmentDefinition` named `ovn-ad-vpc` mapped to provider `ovn-ad-vpc.vms.ovn`.
    * Attaches secondary interfaces for Apache Guacamole (dynamic DHCP) and CoreDNS forwarders.
    * Pairs with KubeVirt's `managedTap` network binding plugin to give KVM virtual machines direct Layer 2 connectivity without DHCP lease interception.
    * Operates burstable QoS (`requests: 100m, 100Mi` with no hard limits) to absorb concurrent CNI creation bursts during node reboots without kernel OOM-kills.

---

### 6. CoreDNS Active Directory Conditional Forwarder
**Namespace:** `kube-system` · **Wave:** `Wave 4` · **Forwarder:** `ad.lambertlab.us:53` → `10.10.0.10` · <span class="pill pill-ephemeral">Ephemeral</span>

In-cluster DNS resolver providing Active Directory hostname resolution via dual-homed Multus attachment.

??? note "Health Checking & Multus Attachment"
    * Configured via `kubernetes/config/coredns/coredns.yaml` and `coredns-patch.yaml`.
    * Conditional zone forwarder for `ad.lambertlab.us:53` pointing to DC01 (`10.10.0.10`).
    * Enforces active health checking (`health_check 5s`, `max_fails 2`), failing fast when DC01 reboots to eliminate 30+ second UDP lookup timeouts.
    * Dual-homed pod attachment via Multus annotation `k8s.v1.cni.cncf.io/networks: vms/ovn-ad-vpc`.

---

### 7. Tailscale Operator & Mesh Gateway
**Namespace:** `tailscale` (`Wave 7`) · **Exit Node:** `optiplex` · <span class="pill pill-ephemeral">OAuth + Multus</span>

Zero-trust WireGuard mesh overlay networking providing remote access to the isolated Kube-OVN VM VPC (`10.10.0.0/24`) and exit-node egress (`optiplex`).

??? note "In-Cluster Operator, Multus `ProxyClass` & Split DNS"
    * **In-Cluster Subnet Router (`tailscale-operator`):** Deployed via ArgoCD Wave 7 (`1.106.4`) with OAuth credentials synced from Vault via ESO (`operator-oauth`). Uses `ProxyClass` (`ovn-ad-vpc-multus`) to attach a Multus `vms/ovn-ad-vpc` interface onto the `Connector` (`k8s-ovn-ad-vpc`) pod, advertising `10.10.0.0/24` to Tailscale clients.
    * **Exit Node (`optiplex`):** Provides full-tunnel exit-node egress without advertising `10.0.0.0/24`, avoiding Tailscale `table 52` route shadowing for Linux LAN hosts using `--accept-routes`.
    * **Split DNS:** Tailscale Split DNS routes `ad.lambertlab.us` queries directly to `DC01` (`10.10.0.10`) over `k8s-ovn-ad-vpc` for native RDP (`win11-01.ad.lambertlab.us`), HTTPS (`pbirs01.ad.lambertlab.us/Reports`), and SQL (`sql01.ad.lambertlab.us`).
    * **Cloudflare DNS:** Automated via Terraform Cloudflare provider referencing node Tailscale IPs.

---

### 8. NVIDIA GPU Operator
**Namespace:** `gpu-operator` · **Wave:** `Wave 5` · **Target Node:** `workstation` · <span class="pill pill-nvme">Host Driver / Passthrough</span>

Automates management of NVIDIA software components on GPU worker nodes (`workstation`).

??? note "GPU Provisioning Details"
    * Probes and provisions NVIDIA drivers, Container Toolkit, and Kubernetes device plugins for the host **RTX A4500 (20 GB VRAM)**.
    * Exposes `nvidia.com/gpu` schedulable resources for hardware-accelerated transcoding (Jellyfin, Tdarr).
    * Configures the existing DCGM exporter to report device-level GPU metrics with Kubernetes pod mapping disabled. This covers both Kubernetes and host workloads on the GPU. Elastic Agent scrapes the same exporter endpoint.

---

### 9. Longhorn Distributed Block Storage
**Namespace:** `longhorn-system` · **Version:** Helm `1.13.0` · **Wave:** `Wave 3` · **Endpoint:** `https://longhorn.lambertlab.us` · <span class="pill pill-longhorn">Longhorn CSI</span>

Highly available, distributed cloud-native block storage across node SSDs/NVMes.

??? note "Replication, Retain Policy & ArgoCD Config"
    * Synchronous block replication (2x–3x) across physical node SSDs/NVMes.
    * Custom StorageClass `longhorn-retain` with `reclaimPolicy: Retain` protecting databases and stateful volume claims from accidental deletion.
    * Automated snapshot scheduling and volume backup integration.
    * Deployed via upstream Helm chart (`longhorn:1.13.0`) with `preUpgradeChecker.jobEnabled: false` per [Longhorn Argo CD guidelines](https://longhorn.io/docs/1.13.0/deploy/install/install-with-argocd/).

---

### 10. KubeVirt Operator & Containerized Data Importer (CDI)
**Namespaces:** `kubevirt`, `cdi` · **Versions:** KubeVirt `v1.10.0`, CDI `v1.66.1` · **Waves:** `Wave 5` (Operators), `Wave 6` (Config) · **Endpoint:** `https://cdi.lambertlab.us` · <span class="pill pill-longhorn">Longhorn Scratch</span>

KVM virtualization management and virtual disk ingestion engine.

??? note "Decoupled GitOps & Upload Proxy"
    * Decoupled GitOps architecture (`kubevirt`/`cdi` in Wave 5 and `kubevirt-config`/`cdi-config` in Wave 6) eliminating cold-start webhook race conditions.
    * Native virtualization running on Linux KVM/QEMU hypervisor with `virtctl` lifecycle operations.
    * Traefik custom `ServersTransport` proxying `cdi-uploadproxy` with certificate validation bypass.

---

### 11. TerraMaster TOS Web Portal
**Namespace:** `external` (`kubernetes/apps/external-services.yaml`) · **Wave:** `Wave 7` · **Endpoint:** `https://nas.lambertlab.us` (`nas.lan:8181`) · <span class="pill pill-ephemeral">Appliance OS</span>

Centralized storage appliance operating system web management console.

??? note "Ingress & ACL Configuration"
    * Traefik Ingress with automatic wildcard TLS termination (`*.lambertlab.us`).
    * Protected by `default-admin-only-access` Traefik middleware, restricting appliance access to administrative Tailscale clients.
    * Enables browser management of iSCSI target LUNs, NFS pools, and hardware health over HTTPS.

---

### 12. Elastic Cloud on Kubernetes (ECK) Operator
**Namespace:** `observability` · **Version:** Helm `3.5.0` · **Wave:** `Wave 5` · <span class="pill pill-ephemeral">Ephemeral Controller</span>

Kubernetes operator automating provisioning and lifecycle management of the Elastic Stack (Elasticsearch, Kibana, Logstash, Beats, and Elastic Agent).

??? note "Controller & CRD Details"
    * Deployed via official Elastic Helm repository (`https://helm.elastic.co`, chart: `eck-operator`).
    * Manages global Custom Resource Definitions (`kibanas`, `elasticsearches`, `logstashes`, `agents`).
    * Resource-bounded controller with `100m` CPU / `150Mi` RAM baseline requests and `1000m` CPU / `1Gi` RAM burst limits.

---

### 13. Kubernetes Metrics Server
**Namespace:** `kube-system` · **Version:** Helm `3.14.0` · **Wave:** `Wave 2` · <span class="pill pill-ephemeral">Ephemeral</span>

Core metrics aggregator exposing `metrics.k8s.io` for `kubectl top node`, `kubectl top pod`, and autoscaling pipelines.

??? note "TLS & Aggregation Layer"
    * Configured with `--kubelet-insecure-tls` to scrape Kubelet Summary APIs over HTTPS without rejecting self-signed Kubelet serving certificates.
    * Registers `v1beta1.metrics.k8s.io` directly with the Kubernetes API aggregation layer.

---

### 14. Cilium eBPF CNI & L2 Announcement
**Namespace:** `kube-system` · **Version:** Helm `1.20.5` · **Waves:** `Wave 1` (eBPF CNI), `Wave 2` (L2 Pools) · <span class="pill pill-ephemeral">Ephemeral</span>

Primary cluster CNI providing eBPF `kube-proxy` replacement, pod IPAM, network policies, and Layer 2 service load balancing.

??? note "eBPF & L2 LoadBalancer Details"
    * eBPF routing replacing `iptables` `kube-proxy`.
    * `CiliumLoadBalancerIPPool` (`lan-pool`, `10.0.0.202–215`) providing bare-metal LoadBalancer IPs.
    * Node-targeted L2 announcement policies (e.g., pinning Palworld VIPs to `opti74`).

---

### 15. etcd Automated Defragmentation (`etcd-defrag`)
**Namespace:** `kube-system` · **Version:** Helm `1.7.3` (`etcd v3.7.4`) · **Wave:** `Wave 2` · <span class="pill pill-nvme">Host `/etc/kubernetes/pki/etcd`</span>

Twice-daily scheduled database hygiene job to prevent `bbolt` freelist bloat and eliminate peer snapshot storms across control-plane nodes.

??? note "CronJob & Quorum Safety"
    * Deployed as a `CronJob` scheduled every 12 hours (`0 */12 * * *`).
    * Uses `hostNetwork: true` with `hostAccess` mounting `/etc/kubernetes/pki/etcd/` certificates directly from control-plane nodes.
    * Runs `etcdctl defrag --cluster` to discover all cluster endpoints (`opti74`, `opti76`, `optiplex`) and sequentially defragment each member without impacting Raft consensus or write availability.
