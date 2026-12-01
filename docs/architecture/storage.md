# Tiered Storage & SAN Architecture

The **LambertLab** storage platform matches application I/O profiles to four specialized storage tiers across distributed block replication, dedicated iSCSI SAN LUNs, bulk network shares, and local NVMe.

---

## 💾 Storage Topology & Workload Mapping

```mermaid
graph TD
    subgraph ComputeWorkloads["Kubernetes & Virtualized Workloads"]
        VMs["KubeVirt Virtual Machines<br/>(DC01, Win11, OPNsense, SQL/BI)"]
        StatefulPods["Stateful Cluster Pods<br/>(Vault, Guacamole DB, Ntfy, Game Servers)"]
        MediaPods["Media Automation<br/>(Sonarr, Radarr, Prowlarr, Jellyfin)"]
        SIEM["Elastic Stack SIEM & GPU Cache<br/>(Elasticsearch NVMe PV)"]
    end

    subgraph StorageTiers["Multi-Tier Storage Backends"]
        Tier1["Tier 1: Raw SAN iSCSI LUNs<br/>san.lambertlab.us"]
        Tier2["Tier 2: Longhorn Distributed Block<br/>Synchronous Multi-Node NVMe/SSD"]
        Tier3["Tier 3: Bulk NFSv4 Pools<br/>Media Libraries & ISO Repositories"]
        Tier4["Tier 4: Local Host NVMe<br/>Low-Latency Direct I/O"]
    end

    VMs -->|"Direct Block Access"| Tier1
    MediaPods -->|"Dedicated Database LUNs"| Tier1
    StatefulPods -->|"CSI Persistent Volumes (Retain)"| Tier2
    MediaPods -->|"ReadWriteMany NFSv4"| Tier3
    SIEM -->|"Node-Pinned Local PV"| Tier4
```

---

## 📊 Storage Tiers & Design Rationale

| Storage Tier | Protocol / Engine | Primary Workloads | Key Engineering Guarantees |
| :--- | :--- | :--- | :--- |
| **Tier 1: Dedicated Block SAN** | Raw iSCSI LUNs (TerraMaster NAS) | KubeVirt guest OS disks & SQLite media databases | Sub-2ms random I/O, zero overlay filesystem overhead, direct user-space image streaming |
| **Tier 2: Distributed Cluster Block** | Longhorn CSI | Vault Raft data, PostgreSQL, messaging & game state | Synchronous cross-node replication, `Retain` reclaim policies, automated volume snapshots |
| **Tier 3: Bulk Network Storage** | NFSv4 Exports | Multi-terabyte media libraries, OS ISOs, VirtIO drivers | High sequential throughput, `ReadWriteMany` concurrency, hardlink-preserving media pipelines |
| **Tier 4: Node-Pinned NVMe** | Local Persistent Volumes | Single-node Elastic SIEM indices & GPU transcoding | Maximum write IOPS and zero network latency for heavy telemetry indexing |

---

## 🔧 Reliability & Data Protection Patterns

### Direct Line-Rate VM Provisioning vs. HTTP Proxy Uploads
Standard Kubernetes Containerized Data Importer (CDI) uploads route 25+ GB VM images through ingress proxies and temporary scratch volumes. To eliminate proxy timeouts and unnecessary disk wear, golden images are converted and streamed directly onto SAN iSCSI targets over TCP, cutting provisioning time to minutes.

### Stateful Data Preservation (`Retain` & Rolling Upgrades)
* **Anti-Pruning Safeguard:** Custom Longhorn `StorageClass` profiles enforce `Retain` reclaim policies so GitOps application resyncs or namespace recreation never destroy persistent databases.
* **Cost-Matched Replication:** Critical state uses replicated StorageClasses alongside automated snapshots, while ephemeral/high-churn workloads use single-replica classes to avoid unnecessary cross-node write amplification.
* **Zero-Downtime Maintenance:** Host-level iSCSI initiator timeouts and Longhorn's single-volume rolling engine upgrade limits protect active VMs and stateful pods from transient storage or node maintenance blips.
