# Architectural Evolution & Platform Migrations

Rather than staying on static initial setups, **LambertLab** continuously evolves toward cleaner cloud-native patterns—migrating infrastructure when real-world bottlenecks (driver hangs, bridge carrier races, proxy timeouts, or single-point Docker sprawl) emerge.

!!! info "Case Study Scope"
    * **Control Plane & CNI:** `K3s + Flannel` → `kubeadm HA (v1.37) + Cilium eBPF`
    * **Observability:** `Docker Compose ELK` → `ECK Operator (9.x) + Elastic AutoOps`
    * **VM Networking:** `NMState VXLAN Bridge (br-lab0)` → `Kube-OVN Geneve SDN + managedTap`

---

## 1. Legacy K3s → Vanilla HA `kubeadm` (`v1.37`) & Cilium eBPF

**Problem:** An embedded single-binary K3s + Flannel topology limited low-level control-plane observability, kernel-level eBPF routing, and standard multi-master `kubeadm` tooling.

```mermaid
flowchart LR
    subgraph Before["Initial Architecture"]
        K3s["K3s + Flannel VXLAN<br/>iptables kube-proxy"]
    end

    subgraph Migration["Zero-Data-Loss Cutover"]
        Snap["Longhorn NAS Snapshots +<br/>Vault Raft Backup"] --> Clean["Host Teardown &<br/>systemd cgroup Prep"]
    end

    subgraph After["Target Production Cluster"]
        HA["3-Node Stacked kubeadm HA<br/>kube-vip Floating VIP + Cilium eBPF"]
    end

    Before --> Migration --> After
```

* **Engineering Solution:** Took coordinated Vault Raft snapshots and Longhorn remote NFS backups, purged legacy CNI state, and bootstrapped an upstream **`kubeadm` HA** cluster backed by a 3-node stacked `etcd` quorum, **`kube-vip`** L2 failover, and **Cilium** in pure `kube-proxy`-replacement eBPF mode.
* **Outcome:** Deterministic upstream Kubernetes conformance, `O(1)` eBPF kernel service routing replacing `iptables` `kube-proxy` chains, native bare-metal L2 LoadBalancer VIPs with Hubble flow visibility, kernel-enforced Default-Deny `NetworkPolicies`, and seamless ArgoCD GitOps replay.

---

## 2. Standalone Docker ELK → ECK Operator & AutoOps Cloud Connect

**Problem:** Running Elasticsearch, Logstash, and Fleet Server as standalone Docker containers required manual TLS rotation, lacked Kubernetes scheduling/GitOps lifecycle control, and risked single-node Index Lifecycle Management (ILM) shard stalls.

```mermaid
flowchart TD
    subgraph Legacy["Legacy Standalone Docker"]
        D_ES["Unmanaged Containers<br/>Static Passwords & Manual TLS"]
    end

    subgraph Cutover["Config-Only Migration"]
        CfgSnap["50 MB Metadata Snapshot<br/>(.kibana, .fleet, .security)"]
    end

    subgraph Target["Declarative ECK GitOps Stack"]
        K8S_ES["ECK Elasticsearch 9.x (NVMe PV)<br/>@custom 0-Replica ILM (GREEN)"]
        K8S_FS["Kibana, Fleet Server & Logstash (:12201 GELF)"]
        K8S_AO["Elastic AutoOps Wolfi OTel Collector<br/>Self-Healing Liveness Probe"]
    end

    Legacy -->|"Zero-Bloat Snapshot"| Cutover --> Target
    K8S_FS --> K8S_ES
    K8S_AO -->|"Cluster Diagnostics"| K8S_ES
```

* **Engineering Solution:** Executed a **config-only snapshot** capturing dashboards, saved searches, and Fleet policies while leaving redundant historical logs behind; migrated to **ECK Operator (`v3.5.0`)** CRDs backed by Vault-synced secrets via External Secrets Operator, enforced `number_of_replicas: 0` cleanly through `@custom` templates, and deployed **Elastic AutoOps Cloud Connect** via remote Kustomize with a pipeline-client liveness probe.
* **Outcome:** Full GitOps-driven observability, zero manual certificate management, stable **`GREEN`** single-node ILM pruning, and proactive cloud cluster diagnostics.

---

## 3. NMState VXLAN Bridge → Kube-OVN Geneve SDN VPC

**Problem:** The original VM Layer-2 overlay (`br-lab0`) relied on host Linux bridges and multicast VXLAN managed via NMState, tying overlay stability to host NIC enslavement and `iptables` rules. Asynchronous USB Ethernet enumeration on reboot triggered bridge `NO-CARRIER` lockouts (requiring a custom BusyBox watchdog DaemonSet), while manual static IP tracking lacked native SDN DHCP/IPAM.

```mermaid
flowchart LR
    subgraph Old["Legacy Host Bridge (Retired)"]
        Bridge["NMState Linux Bridge (br-lab0)<br/>Multicast VXLAN + Watchdog Workaround"]
    end

    subgraph New["Software-Defined Geneve VPC"]
        OVN["Kube-OVN Secondary CNI (ovn-ad-vpc)<br/>3-Node OVSDB Raft + Multus managedTap"]
    end

    Old -->|"Eliminated Bridge Boot Races<br/>& Host Netfilter Coupling"| New
```

* **Engineering Solution:** Replaced host bridge enslavement with **Kube-OVN** operating as a secondary Multus CNI using Geneve UDP encapsulation, a 3-node HA OVSDB Raft database, embedded OVN DHCP (`10.10.0.0/24`), and KubeVirt **`managedTap`** bindings.
* **Outcome:** Permanently eliminated the `bridge-watchdog` DaemonSet workaround, decoupled VM networking from host interface state across nodes, and added native SDN IPAM/DHCP with Active Directory DNS delivery.
