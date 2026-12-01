# GitOps Engine & Infrastructure-as-Code Architecture

In **LambertLab**, Git serves as the single declarative source of truth across Kubernetes workloads, cloud DNS, identity directories, and bare-metal host configuration. Cluster state is reconciled automatically by **ArgoCD High Availability (HA)** using a 10-wave App-of-Apps dependency graph.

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
| **`6`** | **Configs & Core Stores** | `traefik-config`, `cert-manager-config`, `external-secrets-config`, `elasticsearch`, `oauth2-proxy` | Wildcard TLS store, `ClusterSecretStore` (`vault-backend`), single-node ES engine |
| **`7`** | **Control & Telemetry UIs** | `argocd`, `kubevirt-manager`, `guacamole`, `kibana`, `logstash`, `fleet-server` | Management portals, dual-homed HTML5 bastion, SIEM analytics & Fleet API |
| **`8`** | **VMs & Applications** | `dc01`, `win11`, `opnsense`, `sql01`, `pbirs01`, ARR media stack, `homarr`, `ntfy`, `palworld` | Enterprise Windows/BSD VMs on `ovn-ad-vpc` + end-user & media applications |
| **`9`** | **Host Telemetry & Cloud Ops** | `elastic-agent`, `autoops` | Cluster-wide host/container/audit telemetry + Elastic AutoOps Cloud diagnostics |

---

## 🏗️ Full-Stack Infrastructure as Code & CI Gates

### Terraform & Ansible Provisioning
* **Terraform (`terraform/`):** Declaratively manages **Cloudflare** edge DNS records, **Active Directory** OUs/security groups/service accounts over WinRM, and auxiliary **Docker** workloads with secrets injected from **HashiCorp Vault**.
* **Ansible (`ansible/`):** Automates idempotent bare-metal host readiness across cluster nodes (iSCSI initiator timeouts, storage multipath safety, NIC hardware offload tuning, and system patching).

### Automated Drift & Pre-Merge Validation
* **Controller-Safe Diffing (`ignoreDifferences`):** StatefulSet PVC annotations and KubeVirt/CDI runtime status hashes are selectively excluded so ArgoCD never reports false drift while maintaining strict Git authority over desired specs.
* **Multi-Layer CI Verification:** Pull requests validate manifests and configurations through `yamllint`, `ansible-lint`, `terraform validate` / `tflint`, strict `mkdocs build --strict`, and **`kubeconform`** combining upstream Kubernetes OpenAPI specs, Datree's CRD catalog, and version-pinned local cluster CRD schemas.

---

## 🔄 App-of-Apps Topology & Sync Waves

```mermaid
graph TD
    Root["root-apps Application<br/>(App-of-Apps Pattern)"]

    subgraph W0["Sync Wave 0: Bootstrap Scaffolding & Credentials"]
        Wave0["AppProjects & cluster-base"]
        P["AppProjects Scaffolding"]
        CB["cluster-base (Secrets & Admin RBAC)"]
    end

    subgraph W1["Sync Wave 1: Primary CNI Fabric"]
        Wave1["Cilium & Policies"]
        Cilium["Cilium eBPF CNI"]
        NetPol["Network Policies"]
    end

    subgraph W2["Sync Wave 2: Secondary CNI, Metrics & Quorum"]
        Wave2["Multus, Metrics & etcd"]
        Multus["Multus Meta-CNI"]
        CiliumCfg["cilium-config (L2 Pools)"]
        Metrics["Metrics Server & etcd-defrag"]
    end

    subgraph W3["Sync Wave 3: SDN Engine & Storage"]
        Wave3["Overlay SDN & PVs"]
        KubeOVN["Kube-OVN Engine"]
        LocalPath["Local Path Provisioner"]
        Longhorn["Longhorn Storage"]
        MediaStorage["Media Storage PVs"]
    end

    subgraph W4["Sync Wave 4: SDN Networks & Dual-Homed DNS"]
        Wave4["VPCs & CoreDNS"]
        OVNNet["kube-ovn-networks (ovn-ad-vpc)"]
        CoreDNS["coredns (AD Forwarder & Multus Patch)"]
    end

    subgraph W5["Sync Wave 5: Ingress & Compute Operators"]
        Wave5["Foundational Operators"]
        Traefik["Traefik Ingress DaemonSet"]
        CertMgr["Cert-Manager Operator"]
        ESO["External Secrets Operator"]
        Vault["HashiCorp Vault"]
        KubeVirt["KubeVirt & CDI Operators"]
        GPU["NVIDIA GPU Operator"]
        ECK["ECK Operator"]
    end

    subgraph W6["Sync Wave 6: Ingress Config, Certs & Runtimes"]
        Wave6["Runtimes & Configs"]
        TraefikCfg["traefik-config (Middlewares & TLSStore)"]
        CertMgrCfg["cert-manager-config (Issuer & Wildcard)"]
        ESOCfg["external-secrets-config (vault-backend)"]
        KubeVirtCfg["KubeVirt & CDI Configs"]
        ES["Elasticsearch Cluster"]
        OAuth2Proxy["OAuth2-Proxy"]
    end

    subgraph W7["Sync Wave 7: Management Platforms & Observability"]
        Wave7["Platform Gateways"]
        ArgoHA["ArgoCD HA & Ingress"]
        KVMgr["KubeVirt Manager"]
        ExtSvc["External Services"]
        Guac["Apache Guacamole (ovn-ad-vpc)"]
        Kibana["Kibana & Logstash"]
        Fleet["Fleet Server"]
    end

    subgraph W8["Sync Wave 8: Workloads, VMs & Consumer Apps"]
        Wave8["Workloads & Guests"]
        DC01VM["DC01 Active Directory"]
        Win11VM["Win11 Workstation"]
        OPNsenseVM["OPNsense Firewall"]
        DataVMs["SQL Server & Power BI RS"]
        Workloads["Media Stack, Homarr, Ntfy, Palworld"]
    end

    subgraph W9["Sync Wave 9: Host Telemetry & Day-2 Operations"]
        Wave9["Host Telemetry"]
        ElasticAgent["Elastic Agent DaemonSet"]
        AutoOps["Elastic AutoOps Cloud Connect"]
    end

    Root --> W0
    W0 --> W1 --> W2 --> W3 --> W4 --> W5 --> W6 --> W7 --> W8 --> W9
```
