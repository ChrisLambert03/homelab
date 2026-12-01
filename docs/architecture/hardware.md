# Hardware Architecture & Cluster Topology

The **LambertLab** bare-metal platform pairs a fault-tolerant, 3-node stacked Kubernetes control plane with dedicated multi-socket compute, hardware GPU acceleration, and enterprise network-attached block/file storage.

---

## 🖥️ Physical Infrastructure Fleet

| Node | Hardware Platform | Compute & Memory | Storage Tier | Primary Role |
| :--- | :--- | :--- | :--- | :--- |
| **`optiplex`** | Dell OptiPlex 9020 | Intel Core i7-4770 (4c/8t) · 16 GB | 250 GB SSD | Control Plane #1, `etcd` Quorum, Tailscale Subnet Router |
| **`opti74`** | Dell OptiPlex 7040 | Intel Core i7-6700 (4c/8t) · 32 GB | 256 GB NVMe + 1 TB HDD | Control Plane #2, `etcd` Quorum, Worker Workloads |
| **`opti76`** | Dell OptiPlex 7060 | Intel Core i7-8700 (6c/12t) · 32 GB | 240 GB SSD | Control Plane #3, `etcd` Quorum, Worker Workloads |
| **`workstation`** | Supermicro X10DAi | Dual Xeon E5-2667 v4 (16c/32t) · 128 GB ECC · **NVIDIA RTX A4500 (20 GB)** | NVMe + Multi-SSD Array | Heavy Compute Worker: KubeVirt VMs, ECK SIEM Stack, GPU Media Compute |
| **`lenovo`** | Lenovo ThinkCentre M700 | Intel Core i7-6700T (4c/8t) · 32 GB | 128 GB SSD | Dedicated Management, IaC Execution & Local Docker Host |
| **`san.lambertlab.us`** | TerraMaster F4-425 Plus | Intel Quad-Core · 8 GB | 4-Bay NVMe / SATA Array | Multi-Tier SAN: Raw iSCSI Boot LUNs & 14 TB NFSv4 Pool |

---

## ⚖️ Control Plane High Availability & Quorum Topology

Bootstrapped cleanly via upstream **`kubeadm` (`v1.37.2`)**, the control plane operates a stacked **`etcd` Raft quorum** behind a virtual floating IP managed by **`kube-vip`**.

```mermaid
graph LR
    subgraph ControlPlane["3-Node Stacked etcd Quorum (HA Control Plane)"]
        O1["optiplex<br/>Control Plane / Worker"] --- O2["opti74<br/>Control Plane / Worker"]
        O2 --- O3["opti76<br/>Control Plane / Worker"]
        O3 --- O1
    end

    subgraph ComputeCluster["Dedicated Heavy Compute"]
        W["workstation (Worker)<br/>Dual Xeon 16c/32t + 128 GB ECC + RTX A4500"]
    end

    subgraph Management["Management & IaC Host"]
        L["lenovo<br/>GitOps / Terraform / Ansible"]
    end

    subgraph StorageSAN["Storage Appliance"]
        SAN["TerraMaster F4-425 Plus<br/>san.lambertlab.us (iSCSI / NFSv4)"]
    end

    O1 -->|"Kubelet Scheduling"| W
    W -.->|"iSCSI / NFSv4"| SAN
    L -->|"API / GitOps / Multi-Host Docker"| ControlPlane
```

### Key Reliability Design Choices
* **Single-Node Failure Tolerance (2/3 Quorum):** Distributing 3 stacked `etcd` members across independent physical hosts ensures zero API downtime or split-brain during rolling kernel patches or hardware maintenance.
* **Workload Isolation on Dual-Socket ECC Compute:** Memory- and I/O-intensive systems—including the **ECK Elasticsearch SIEM engine**, **KubeVirt hypervisor guests**, and **RTX A4500 GPU pipelines**—are isolated onto the 128 GB ECC `workstation` node so control-plane nodes remain lightweight and deterministic.
* **Unified Multi-Node Management:** All hosts are automated declaratively via Ansible playbooks and managed remotely over WireGuard-backed SSH and Docker contexts.
