# Disaster Recovery & Quorum Resilience

**LambertLab** is architected around deterministic recovery sequencing, fault-tolerant control-plane consensus, and multi-layered break-glass access so single-node failures or complete site power outages recover cleanly without manual reconstruction.

!!! info "Recovery Profile"
    * **Target Scope:** All 4 Kubernetes nodes (`optiplex`, `opti74`, `opti76`, `workstation`) + TerraMaster SAN (`10.0.0.60`)
    * **Quorum Tolerance:** `2/3` stacked `etcd` control-plane nodes (`kube-vip` API VIP failover)
    * **Cold-Boot Order:** `SAN Storage` → `Control Plane` → `etcd Quorum` → `Workstation GPU/SIEM` → `KubeVirt VMs`

---

## ⚡ Deterministic Cold-Boot Sequencing

Following an unplanned power event or scheduled site maintenance, platform dependencies recover in five ordered stages:

```mermaid
graph TD
    Step1["Stage 1: Shared Storage Appliance<br/>TerraMaster SAN (iSCSI Targets & NFSv4 Exports)"] --> Step2["Stage 2: Primary Control Plane<br/>optiplex / opti74 API Server & kube-vip"]
    Step2 --> Step3["Stage 3: etcd Raft Quorum Restored<br/>2/3 Consensus + Cilium eBPF & Kube-OVN SDN"]
    Step3 --> Step4["Stage 4: Dedicated Heavy Compute<br/>workstation (GPU Runtime & NVMe ECK SIEM)"]
    Step4 --> Step5["Stage 5: Enterprise VMs & GitOps<br/>KubeVirt Mounts SAN LUNs (DC01, OPNsense, Win11)"]
```

* **Storage-First Ordering:** Booting shared SAN storage before Kubernetes compute prevents KubeVirt `ReadWriteOnce` iSCSI mounts from stalling in restart loops.
* **Quorum-Based Control-Plane Recovery:** Once any two of the three stacked control-plane nodes rejoin, `etcd` re-establishes Raft majority consensus (2/3 quorum) and `kube-vip` fails over the cluster API VIP.

---

## ⚖️ Control-Plane Quorum & Lifecycle Safety

* **Zero-Downtime Maintenance:** Rolling kernel and Kubernetes version upgrades execute strictly one node at a time against the 3-node stacked `etcd` quorum, with host package pinning (`apt-mark hold`) preventing accidental version skew.
* **Safe Node Replacement Rule:** Replacing a hardware node always scales out (`3 → 4` quorum) and validates etcd synchronization *before* draining workloads and cleanly pruning the retired peer from Raft membership—avoiding fragile 2-node states where any single hiccup breaks consensus.
* **Automated `etcd` Compaction & Defragmentation:** A scheduled `etcd-defrag` job (`Wave 2`) keeps `bbolt` database fragmentation minimal for fast peer snapshots and predictable API latency.

---

## 🛡️ Stateful Preservation & Break-Glass Resilience

| Failure Scenario | Built-In Safeguard | Recovery Guarantee |
| :--- | :--- | :--- |
| **GitOps Resync / Accidental Prune** | `longhorn-retain` StorageClasses | Persistent database volumes are never auto-deleted on workload or PVC teardown. |
| **Virtual Edge Firewall Recovery** | Declarative `config.xml` Backup | Restores firewall rules, routing, Unbound DNS, NAT, and CAs directly onto a fresh OPNsense VM boot disk. |
| **On-Prem Active Directory Outage** | Dedicated Cloud Break-Glass Global Admin | Independent Entra ID tenant administration remains accessible even if local hypervisors and AD DS are offline. |
| **Internet / Entra OIDC Outage** | On-Prem AD & Ordered Auth Chaining (`*,openid`) | Guacamole evaluates local database credentials before OIDC redirects, and VMs remain manageable directly via local AD / hypervisor console. |
