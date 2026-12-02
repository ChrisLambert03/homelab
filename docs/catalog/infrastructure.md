# Service Catalog: Core Infrastructure & Networking

This section details the foundational control plane components, software-defined networking fabrics, storage drivers, and hypervisor operators supporting the **LambertLab** cluster.

---

## 🛠️ Workload Directory

### 1. ArgoCD High Availability (HA)
* **Namespace:** `argocd`
* **Sync Wave:** `Wave 7` (AppProjects in `Wave 0`)
* **Ingress Endpoint:** `https://argocd.lambertlab.us`
* **Architectural Role:** GitOps continuous delivery engine. Reconciles cluster state against `origin/main` across deterministic synchronization waves.
* **Key Configuration:**
  * Multi-replica application controller and Redis Sentinel high availability.
  * Integration with Microsoft Entra ID OIDC for admin SSO.
  * Default-deny RBAC policy (`policy.default: role:''`) preventing unauthorized view access.
  * Traefik IngressRoute with custom internal `ServersTransport` supporting insecure backend transport.

---

### 1a. Headlamp Kubernetes Web UI
* **Namespace:** `headlamp`
* **Version:** Helm `0.46.0` (App `0.46.0`)
* **Sync Wave:** `Wave 7`
* **Ingress Endpoint:** `https://headlamp.lambertlab.us`
* **Architectural Role:** Extensible Kubernetes cluster dashboard for inspecting workloads, pods, logs, CRDs, and events.
* **Key Configuration:**
  * Deployed in-cluster (`cluster-admin` ServiceAccount) behind Traefik with `default-https-redirect` and `default-admin-only-access` (LAN & Tailscale IP allowlist).
  * `pluginsManager` enabled with `headlamp_kubevirt` (`0.3.1`) for KubeVirt VM/VMI/DataVolume management and `headlamp_trivy` (`0.3.2`) for Trivy Operator security reports.

---

### 2. Traefik Edge Ingress Controller
* **Namespace:** `kube-system`
* **Version:** Helm `43.0.0`
* **Sync Waves:** `Wave 5` (DaemonSet Controller), `Wave 6` (Middlewares & TLSStore)
* **Endpoints:** Ports 80 (HTTP redirect), 443 (HTTPS termination)
* **Architectural Role:** Cluster edge reverse proxy terminating external client TLS and enforcing security middlewares.
* **Key Configuration:**
  * Wildcard TLSStore configured in `kube-system` referencing `lambertlab-wildcard-tls`.
  * Security middlewares: `default-https-redirect` and `default-admin-only-access` restricting administrative dashboards.
  * Direct Tailscale multi-A round-robin ingress preserving remote client source IPs without intermediate SNAT.

---

### 3. Cert-Manager
* **Namespace:** `cert-manager`
* **Version:** Helm `v1.21.3`
* **Sync Waves:** `Wave 5` (Operator & Webhooks), `Wave 6` (ExternalSecret, ClusterIssuer, Wildcard Certificate)
* **Architectural Role:** Automated TLS x509 certificate management.
* **Key Configuration:**
  * `ClusterIssuer` utilizing Let's Encrypt ACME with Cloudflare DNS-01 API challenges.
  * Issues wildcard certificate `*.lambertlab.us` stored in `kube-system`.
  * Cloudflare API tokens stored in HashiCorp Vault and synchronized via External Secrets Operator.

---

### 4. Kube-OVN Software-Defined L2 VPC (`ovn-ad-vpc`)
* **Namespace:** `kube-system` (Engine) & `vms` (Networks)
* **Version:** Helm `v1.17.2` (Secondary CNI)
* **Sync Waves:** `Wave 3` (Operator & Engine), `Wave 4` (Subnets & NADs)
* **Architectural Role:** Software-Defined Networking (SDN) overlay providing isolated Layer 2 VPCs, embedded IPAM, and Geneve UDP encapsulation.
* **Key Configuration:**
  * Replaces legacy NMState Linux host bridge (`br-lab0`) with Geneve UDP encapsulation, eliminating host bridge boot-race lockouts, multicast VXLAN limits, and host `iptables` `FORWARD` drops.
  * VPC Subnet `ovn-ad-vpc` (`10.10.0.0/24`) configured with placeholder gateway `10.10.0.254` and `disableGatewayCheck: true` to bypass ARP reachability probes and allow the virtualized OPNsense firewall to claim `10.10.0.1`.
  * High-Availability OVN central databases: Deploys a 3-node OVSDB Raft cluster for OVN Northbound & Southbound databases across control-plane nodes (`opti74`, `opti76`, `optiplex`).
  * Embedded DHCP server delivering Active Directory DNS (`10.10.0.10`) and default gateway (`10.10.0.1`) directly to virtual machines and secondary pod interfaces.
  * *(Archived Infrastructure: The NMState Operator and Linux host bridge policies have been completely archived and pruned from ArgoCD in favor of Kube-OVN).*

---

### 5. Multus CNI (Thick CNI DaemonSet)
* **Namespace:** `kube-system`
* **Version:** Helm `v4.3.104` (Thick CNI DaemonSet)
* **Sync Wave:** `Wave 2`
* **Architectural Role:** Multi-network interface plugin enabling pods and VMs to attach directly to multiple network fabrics.
* **Key Configuration:**
  * `NetworkAttachmentDefinition` named `ovn-ad-vpc` mapped to provider `ovn-ad-vpc.vms.ovn`.
  * Intercepts secondary interface attachments for Apache Guacamole (dynamic DHCP) and CoreDNS forwarders.
  * Pairs with KubeVirt's `managedTap` network binding plugin to provide KVM virtual machines with direct Layer 2 connectivity without DHCP lease interception.
  * Resource tuning: Operates burstable QoS (`requests: 100m, 100Mi` with no hard limits) to absorb concurrent CNI creation bursts during node reboots without kernel OOM-kills.

---

### 6. CoreDNS Active Directory Conditional Forwarder
* **Namespace:** `kube-system`
* **Sync Wave:** `Wave 4`
* **Architectural Role:** In-cluster DNS resolver providing transparent Active Directory hostname resolution.
* **Key Configuration:**
  * Configured via `kubernetes/config/coredns/coredns.yaml` and `coredns-patch.yaml`.
  * Conditional zone forwarder for `ad.lambertlab.us:53` pointing to DC01 (`10.10.0.10`).
  * Enforces active health checking: `health_check 5s` and `max_fails 2`, failing fast when DC01 reboots to eliminate 30+ second application UDP lookup timeouts.
  * Dual-homed pod attachment via Multus annotation `k8s.v1.cni.cncf.io/networks: vms/ovn-ad-vpc`.

---

### 7. Tailscale Operator & Mesh Gateway
* **Namespace:** `tailscale`
* **Sync Wave:** Inactive / Commented Out
* **Architectural Role:** Zero-trust WireGuard mesh overlay networking.
* **Key Configuration:**
  * Enables remote access without open public firewall ports.
  * High-availability subnet router running on `optiplex` advertising both the primary physical LAN and Kube-OVN VPC overlay (`10.10.0.0/24`).
  * Automated DNS automation via Terraform Cloudflare provider referencing Tailscale node IPs.

---

### 8. NVIDIA GPU Operator
* **Namespace:** `gpu-operator`
* **Sync Wave:** `Wave 5`
* **Architectural Role:** Automates management of NVIDIA software components on GPU worker nodes (`workstation`).
* **Key Configuration:**
  * Probes and provisions NVIDIA drivers, Container Toolkit, and Kubernetes device plugins for the host **RTX A4500 (20 GB VRAM)**.
  * Exposes `nvidia.com/gpu` schedulable resources for hardware-accelerated transcoding (Jellyfin, Tdarr).

---

### 9. Longhorn Distributed Block Storage
* **Namespace:** `longhorn-system`
* **Sync Wave:** `Wave 3`
* **Ingress Endpoint:** `https://longhorn.lambertlab.us`
* **Architectural Role:** Highly available, distributed cloud-native block storage.
* **Key Configuration:**
  * Synchronous block replication (2x–3x) across physical node SSDs/NVMes.
  * Custom StorageClass `longhorn-retain` with `reclaimPolicy: Retain` protecting databases and stateful volume claims from accidental deletion.
  * Automated snapshot scheduling and volume backup integration.
  * Deployed via upstream Helm chart (`longhorn:1.13.0`) with `preUpgradeChecker.jobEnabled: false` per [Longhorn Argo CD guidelines](https://longhorn.io/docs/1.13.0/deploy/install/install-with-argocd/).

---

### 10. KubeVirt Operator & Containerized Data Importer (CDI)
* **Namespaces:** `kubevirt`, `cdi`
* **Versions:** KubeVirt `v1.10.0`, CDI `v1.66.1`
* **Sync Wave:** Decoupled into `Wave 5` (Operators & CRDs) and `Wave 6` (Runtime Config & Ingress)
* **Ingress Endpoint:** `https://cdi.lambertlab.us` (CDI uploadproxy)
* **Architectural Role:** Bare-metal virtualization management and virtual disk ingestion engine.
* **Key Configuration:**
  * Decoupled GitOps architecture (`kubevirt` / `cdi` in Wave 5 and `kubevirt-config` / `cdi-config` in Wave 6) eliminating cold-start webhook race conditions.
  * Native virtualization running on Linux KVM/QEMU hypervisor.
  * Facilitates live VM lifecycle operations (`virtctl`).
  * Traefik custom `ServersTransport` proxying `cdi-uploadproxy` with certificate validation bypass.

---

### 11. TerraMaster TOS Web Portal
* **Namespace:** `external` (Managed via `kubernetes/apps/external-services.yaml`)
* **Sync Wave:** `Wave 7`
* **Ingress Endpoint:** `https://nas.lambertlab.us`
* **Backend Target:** Port 8181 on `nas.lan` via Kubernetes `type: ExternalName` Service
* **Architectural Role:** Centralized storage appliance operating system web management console.
* **Key Configuration:**
  * Traefik Ingress with automatic wildcard TLS termination (`*.lambertlab.us`).
  * Protected by the `default-admin-only-access` Traefik middleware, restricting appliance access to administrative Tailscale clients.
  * Enables secure browser management of iSCSI target LUNs, NFS pools, and hardware health over HTTPS.

---

### 12. Elastic Cloud on Kubernetes (ECK) Operator
* **Namespace:** `observability`
* **Version:** Helm `3.5.0`
* **Sync Wave:** `Wave 5`
* **Architectural Role:** Kubernetes operator automating the provisioning, orchestration, and lifecycle management of the Elastic Stack (Elasticsearch, Kibana, Logstash, Beats, and Elastic Agent).
* **Key Configuration:**
  * Deployed via official Elastic Helm repository (`https://helm.elastic.co`, chart: `eck-operator`).
  * Manages global Custom Resource Definitions (`kibanas`, `elasticsearches`, `logstashes`, `agents`).
  * Resource-bounded controller with `100m` CPU / `150Mi` RAM baseline requests and `1000m` CPU / `1Gi` RAM burst limits.

---

### 13. Kubernetes Metrics Server
* **Namespace:** `kube-system`
* **Version:** Helm `3.14.0` (upstream `kubernetes-sigs/metrics-server`)
* **Sync Wave:** `Wave 2`
* **Architectural Role:** Core metrics aggregator exposing the `metrics.k8s.io` API for `kubectl top node`, `kubectl top pod`, and autoscaling pipelines.
* **Key Configuration:**
  * Configured with `--kubelet-insecure-tls` to scrape Kubelet Summary APIs over HTTPS across nodes without rejecting self-signed Kubelet serving certificates.
  * Registers `v1beta1.metrics.k8s.io` directly with the Kubernetes API aggregation layer.

---

### 14. Cilium eBPF CNI & L2 Announcement
* **Namespace:** `kube-system`
* **Version:** Helm `1.20.5`
* **Sync Waves:** `Wave 1` (eBPF CNI & IPAM), `Wave 2` (`cilium-config` L2 pools & announcement policies)
* **Architectural Role:** Primary cluster CNI providing eBPF kube-proxy replacement, pod IPAM, network policies, and Layer 2 service load balancing.
* **Key Configuration:**
  * eBPF routing replacing iptables kube-proxy.
  * `CiliumLoadBalancerIPPool` (`lan-pool`, 10.0.0.202–215) providing bare-metal LoadBalancer IPs.
  * Node-targeted L2 announcement policies (e.g., pinning Palworld VIPs to `opti74`).

---

### 15. etcd Automated Defragmentation (`etcd-defrag`)
* **Namespace:** `kube-system`
* **Version:** Helm `1.7.3` (upstream `christianhuth/etcd-defrag`, `etcd` `v3.7.4`)
* **Sync Wave:** `Wave 2`
* **Architectural Role:** Twice-daily scheduled database hygiene job to prevent bbolt freelist bloat and eliminate control-plane peer snapshot storms across control-plane nodes.
* **Key Configuration:**
  * Deployed as a `CronJob` scheduled every 12 hours (`0 */12 * * *`).
  * Uses `hostNetwork: true` with `hostAccess` mounting `/etc/kubernetes/pki/etcd/` certificates directly from control-plane nodes.
  * Runs `etcdctl defrag --cluster` to discover all cluster endpoints (`opti74`, `opti76`, `optiplex`) and sequentially defragment each member without impacting Raft consensus or write availability.


