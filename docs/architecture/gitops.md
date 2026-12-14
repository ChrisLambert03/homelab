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
| **`6`** | **Configs & Core Stores** | `traefik-config`, `cert-manager-config`, `external-secrets-config`, `elasticsearch`, `oauth2-proxy`, `trivy-operator`, `kyverno` | Wildcard TLS store, `ClusterSecretStore` (`vault-backend`), single-node ES engine, continuous CVE scanning & policy engine |
| **`7`** | **Control & Telemetry UIs** | `argocd`, `headlamp`, `policy-reporter`, `tailscale-operator`, `guacamole`, `kibana`, `logstash`, `fleet-server` | Management portals, unified Kyverno/Trivy policy UI, `ovn-ad-vpc` Tailscale router, HTML5 bastion, SIEM analytics, Elastic Fleet API |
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

### Automated Drift & CI Validation
* **Controller-Safe Diffing (`ignoreDifferences`):** StatefulSet PVC annotations and KubeVirt/CDI runtime status hashes are selectively excluded so ArgoCD never reports false drift while maintaining strict Git authority over desired specs.
* **Multi-Layer CI Verification:** CI uses `yamllint`, `ansible-lint`, `terraform validate`, `tflint`, and `mkdocs build --strict`. Kubernetes manifest validation uses `kubeconform` with upstream Kubernetes schemas, version-pinned local CRD schemas, and Datree's CRD catalog.

### Helm override documentation

Argo CD pins the upstream chart version and passes the repository's `values.yaml` to Helm. A generated `README.md` beside each values file shows the overrides used in LambertLab and their descriptions. GitHub displays that table below the directory listing. [Example from etcd-defrag](https://github.com/ChrisLambert03/homelab/tree/main/kubernetes/infrastructure/etcd-defrag)

| File | Role |
| :--- | :--- |
| `values.yaml` | Helm overrides. Put a `# --` description directly above the setting it describes. |
| `Chart.yaml` | Discovery metadata for `helm-docs`. Match its version to the pin in the Argo CD Application when upgrading a chart. |
| `kubernetes/helm-overrides.gotmpl` | Shared Go template that renders the key, type, configured value, and description. The **Our value** column labels the value set in the repository. |
| `README.md` | Generated table. Commit it with the values or template change that produced it. |

Run these commands from the repository root.

```bash
# Preview the tables
helm-docs --chart-search-root kubernetes --template-files ./helm-overrides.gotmpl --dry-run

# Write the READMEs beside their values files
helm-docs --chart-search-root kubernetes --template-files ./helm-overrides.gotmpl
```

The Kubernetes CI workflow runs on relevant pushes to `main` and through manual dispatch. It lints the YAML, previews the tables, and regenerates them in the runner checkout. It fails if Git detects a changed or newly generated README. The workflow has read-only repository permissions. [Kubernetes CI workflow](https://github.com/ChrisLambert03/homelab/blob/main/.github/workflows/kubernetes.yaml)

When a chart directory also serves as an Argo CD source for raw manifests, its `directory.exclude` skips both `values.yaml` and `Chart.yaml`. The CI schema filter also skips both files so `kubeconform` validates the Kubernetes resources in that directory.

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
