# GitOps Engine & Infrastructure-as-Code Architecture

In **LambertLab**, Git serves as the single declarative source of truth across Kubernetes workloads, cloud DNS, identity directories, and physical host configuration. Cluster state is reconciled automatically by **ArgoCD High Availability (HA)** using a 10-wave App-of-Apps dependency graph.

*(Jump to the [App-of-Apps Topology & Sync Waves Diagram](#app-of-apps-topology-sync-waves) below.)*

---

## ⚡ High-Availability Controller Architecture

ArgoCD runs in HA mode across the 3-node control-plane quorum (`optiplex`, `opti74`, `opti76`):

* **Redis Sentinel HA:** Multi-replica state caching with automatic failover.
* **Sharded Reconciliation:** Active-active application controllers distribute sync loops evenly across nodes.
* **Zero-Trust Identity & RBAC:** Authenticated via Microsoft Entra ID OIDC SSO with strict default-deny RBAC (`role:''`), restricting administrative actions to verified directory groups.

---

## 🌊 Deterministic 10-Wave Synchronization (`Waves 0–9`)

The `root-apps` orchestrator reconciles **40+ child ArgoCD Applications** sequentially by wave. Wave `N+1` does not start until Wave `N` passes health checks:

| Wave | Layer | Key Platform Components | Dependency Guarantee |
| :---: | :--- | :--- | :--- |
| **`0`** | **Governance & Bootstrap** | `projects`, `cluster-base` | AppProject blast-radius isolation, Entra RBAC, base cluster secrets |
| **`1`** | **Primary eBPF CNI** | `cilium`, `network-policies` | Pod IPAM, eBPF `kube-proxy` replacement, namespace Default-Deny policies |
| **`2`** | **Meta-CNI & Quorum Ops** | `multus`, `cilium-config`, `metrics-server`, `etcd-defrag` | Multus NAD CRDs, Cilium L2 LoadBalancer IP pools, scheduled `etcd` defrag |
| **`3`** | **SDN Engine & Storage** | `kube-ovn`, `local-path-provisioner`, `longhorn`, `media-storage` | Kube-OVN secondary CNI engine, distributed block CSI & bulk NFS mounts |
| **`4`** | **SDN VPCs & DNS** | `kube-ovn-networks`, `coredns` | Isolated `ovn-ad-vpc` (`10.10.0.0/24`), health-checked AD forwarder & split-horizon DNS |
| **`5`** | **Edge, Secrets & Operators** | `traefik`, `cert-manager`, `external-secrets`, `vault`, `kubevirt`, `cdi`, `gpu-operator`, `eck-operator` | Ingress controller, automated ACME issuer, Vault operator, hypervisor & SIEM CRDs |
| **`6`** | **Configs & Core Stores** | `traefik-config`, `cert-manager-config`, `external-secrets-config`, `elasticsearch`, `oauth2-proxy`, `trivy-operator`, `fleetdm-db` | Wildcard TLS store, `ClusterSecretStore` (`vault-backend`), single-node ES engine, continuous CVE scanning, FleetDM MySQL backend |
| **`7`** | **Control & Telemetry UIs** | `argocd`, `headlamp`, `tailscale-operator`, `guacamole`, `kibana`, `logstash`, `fleet-server`, `fleetdm` | Management portals, `ovn-ad-vpc` Tailscale router, HTML5 bastion, SIEM analytics, Fleet API & FleetDM MDM |
| **`8`** | **VMs & Applications** | `dc01`, `win11`, `opnsense`, `sql01`, `pbirs01`, ARR media stack, `homarr`, `ntfy`, `palworld` | Enterprise Windows/BSD VMs on `ovn-ad-vpc` + end-user & media applications |
| **`9`** | **Host Telemetry & Cloud Ops** | `elastic-agent`, `autoops` | Cluster-wide host/container/audit telemetry + Elastic AutoOps Cloud diagnostics |

---

## 🏗️ Full-Stack Infrastructure as Code & CI Gates

### Terraform & Ansible Provisioning
* **Terraform (`terraform/`):** Declaratively manages **Cloudflare** edge DNS records, **Active Directory** OUs/security groups/service accounts over WinRM, and auxiliary **Docker** workloads with secrets injected from **HashiCorp Vault**.
* **Ansible (`ansible/`):** Automates idempotent physical host readiness and day-2 configuration across cluster and management nodes:
  * **Storage & SAN Readiness:** Configures `open-iscsi` initiator resilience timers and `multipathd` blacklists for Longhorn and SAN LUN stability.
  * **Kernel Driver & Host Networking:** Applies deterministic `ethtool` offload fixes for Intel I219-LM (`e1000e`) NICs, host bridge/routing alignment, and static IP configuration.
  * **Docker PKI & Centralized Logging:** Generates and deploys mutual TLS daemon certificates and configures cross-node Docker GELF log shipping over Tailscale to Logstash.
  * **Fleet Maintenance:** Executes coordinated OS patching and administrative CLI/runtime tooling updates across Linux hosts.

### Automated Drift & Pre-Merge Validation
* **Controller-Safe Diffing (`ignoreDifferences`):** StatefulSet PVC annotations and KubeVirt/CDI runtime status hashes are selectively excluded so ArgoCD never reports false drift while maintaining strict Git authority over desired specs.
* **Multi-Layer CI Verification:** Pull requests validate manifests and configurations through `yamllint`, `ansible-lint`, `terraform validate` / `tflint`, strict `mkdocs build --strict`, and **`kubeconform`** combining upstream Kubernetes OpenAPI specs, Datree's CRD catalog, and version-pinned local cluster CRD schemas.

---

## 🔄 App-of-Apps Topology & Sync Waves

```mermaid
flowchart TB
    subgraph Row1["Waves 0–3: Bootstrap, CNI & Storage (Left → Right)"]
        direction LR
        Root["root-apps<br/>(App-of-Apps)"] --> W0["Wave 0: Bootstrap<br/>AppProjects & cluster-base<br/>(Secrets, Entra RBAC)"]
        W0 --> W1["Wave 1: Primary CNI<br/>Cilium eBPF &<br/>NetworkPolicies"]
        W1 --> W2["Wave 2: Meta-CNI & Ops<br/>Multus, Cilium L2 Pools,<br/>Metrics & etcd-defrag"]
        W2 --> W3["Wave 3: SDN & Storage<br/>Kube-OVN, Longhorn CSI,<br/>Local Path & Media PVs"]
    end

    subgraph Row2["Waves 4–6: VPCs, Core Operators & Runtimes (Right → Left)"]
        direction RL
        W4["Wave 4: VPCs & DNS<br/>ovn-ad-vpc &<br/>Dual-Homed CoreDNS"] --> W5["Wave 5: Core Operators<br/>Traefik, Cert-Manager, Vault,<br/>ESO, KubeVirt, GPU & ECK"]
        W5 --> W6["Wave 6: Configs & Stores<br/>TLSStore, vault-backend,<br/>Elasticsearch & OAuth2-Proxy"]
    end

    subgraph Row3["Waves 7–9: Platforms, VMs & Telemetry (Left → Right)"]
        direction LR
        W7["Wave 7: Control & UIs<br/>ArgoCD HA, Guacamole,<br/>KubeVirt Mgr, Kibana & Fleet"] --> W8["Wave 8: VMs & Workloads<br/>DC01, Win11, OPNsense, SQL/BI,<br/>Media Stack, Homarr & Palworld"]
        W8 --> W9["Wave 9: Day-2 Telemetry<br/>Elastic Agent DaemonSet &<br/>Elastic AutoOps Cloud"]
    end

    Row1 --> Row2 --> Row3
```
