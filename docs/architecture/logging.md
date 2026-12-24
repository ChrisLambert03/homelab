# Security Information, Event Management (SIEM) & Telemetry

Centralized threat detection, log aggregation, and infrastructure observability in **LambertLab** are powered by the **Elastic Stack** (**Elasticsearch 9.x, Kibana, Logstash, Elastic Fleet & AutoOps**) orchestrated by the **ECK Operator (`v3.5.0`)** on dedicated workstation NVMe storage.

The platform operates as a unified **SIEM and EDR fabric**, correlating perimeter firewall flows and recursive DNS queries from OPNsense alongside Windows Active Directory security events, endpoint kernel telemetry, and Kubernetes cluster metrics.

---

## 📊 Global SIEM & Telemetry Fabric

```mermaid
flowchart TD
    subgraph EdgePerimeter["1. Edge Network & Perimeter Security"]
        OPN["OPNsense Edge Firewall<br/>(10.0.0.15)"]
        PF["Packet Filter (filterlog)<br/>Stateful Allow/Block Telemetry"]
        UB["Unbound DNS Resolver<br/>Queries, Replies, SERVFAIL"]
        OPN --> PF
        OPN --> UB
    end

    subgraph IdentityCompute["2. Enterprise Identity & Host Infrastructure"]
        DC["dc01 (Windows Server 2025)<br/>Active Directory Domain Controller"]
        SecLog["Windows Security Audit Log<br/>Logon, Privilege & Directory Events"]
        NTDS["Active Directory Entity Analytics<br/>LDAPS Port 636"]
        DC --> SecLog
        DC --> NTDS

        K8sNodes["4-Node Kubernetes Cluster<br/>optiplex, opti74, opti76, workstation"]
        K8sHostSys["Host Telemetry, Audit & Metrics<br/>kube-state-metrics, systemd, journald"]
        K8sNodes --> K8sHostSys

        MgmtHost["Lenovo Management Host<br/>Docker & IaC Runtime"]
        MgmtDocker["Standalone Container Streams"]
        MgmtHost --> MgmtDocker
    end

    subgraph IngestionFabric["3. Ingestion & Load Balancing Fabric"]
        CiliumLB["Cilium L4 LoadBalancer VIP<br/>10.0.0.210:5514 (UDP/TCP)"]
        LogstashGELF["Logstash GELF Engine (:12201)<br/>Tailscale Mesh Transport"]
        TraefikIngress["Traefik HTTPS Ingress<br/>https://fleet.lambertlab.us"]
        PF -->|"RFC 5424 UDP"| CiliumLB
        UB -->|"RFC 5424 UDP"| CiliumLB
        MgmtDocker -->|"GELF over WireGuard"| LogstashGELF
    end

    subgraph ElasticFleet["4. Elastic Fleet & Telemetry Shippers"]
        K8sAgent["Per-Node Elastic Agent DaemonSet"]
        WinAgent["Windows Elastic Agent + Elastic Defend EDR"]
        FleetServer["Fleet Server Control Plane"]

        CiliumLB --> K8sAgent
        K8sHostSys --> K8sAgent
        SecLog --> WinAgent
        NTDS -->|"LDAPS Entity Sync :636"| WinAgent

        WinAgent -.->|"HTTPS Check-in & Policy Sync"| FleetServer
        K8sAgent -.->|"HTTPS Check-in & Policy Sync"| FleetServer
        TraefikIngress --> FleetServer
    end

    subgraph ElasticsearchCore["5. Single-Node Elasticsearch (Workstation NVMe)"]
        Pipelines["Ingest Processing Pipelines<br/>MaxMind GeoIP, ASN, ECS Normalization"]

        StreamPFS[("Firewall & DNS<br/>logs-pfsense.*")]
        StreamWIN[("AD Security & EDR<br/>logs-system.security-* / endpoint.*")]
        StreamENT[("Identity Entity Store<br/>logs-entityanalytics_ad.*")]
        StreamSYS[("Cluster & Host Telemetry<br/>logs-kubernetes.* / metrics-*")]
        StreamDOCK[("Overlay Docker Streams<br/>logstash-*")]

        K8sAgent -->|"mTLS Bulk Ingest"| Pipelines
        WinAgent -->|"HTTPS Bulk Ingest"| Pipelines
        LogstashGELF -->|"Bulk Indexing"| Pipelines

        Pipelines --> StreamPFS
        Pipelines --> StreamWIN
        Pipelines --> StreamENT
        Pipelines --> StreamSYS
        Pipelines --> StreamDOCK

        ILM["Single-Node ILM Engine<br/>@custom 0-Replica Enforcement (GREEN)"]
        ILM -.-> StreamPFS
        ILM -.-> StreamWIN
        ILM -.-> StreamENT
        ILM -.-> StreamSYS
        ILM -.-> StreamDOCK
    end

    subgraph KibanaAnalytics["6. Kibana SIEM & Cloud Diagnostics"]
        DashNet["Perimeter Threat & GeoIP Intelligence"]
        DashSec["AD Identity & EDR Process Trees"]
        DashHost["Cluster Capacity & PV/PVC Health"]
        EntityStore["Elastic Security Entity Correlation + AutoOps"]

        StreamPFS --> DashNet
        StreamWIN --> DashSec
        StreamENT --> EntityStore
        StreamSYS --> DashHost
        StreamWIN --> EntityStore
        StreamPFS --> EntityStore
    end
```

---

## 🔬 Four-Tier Telemetry Architecture

### Tier 1: Perimeter Firewall & Recursive DNS (OPNsense)
```mermaid
sequenceDiagram
    autonumber
    participant Client as VPC Client (win11)
    participant OPN as OPNsense Firewall (10.0.0.15)
    participant Cilium as Cilium L4 LB VIP (10.0.0.210:5514)
    participant Agent as Elastic Agent DaemonSet
    participant ES as Elasticsearch (NVMe)
    participant Kibana as Kibana SIEM

    Client->>OPN: Outbound Connection
    Note over OPN: LAN ingress rule logs pre-NAT client IP.<br/>WAN outbound pass logging disabled to avoid duplicate NAT entries.
    OPN->>Cilium: RFC 5424 Syslog (UDP 5514)
    Cilium->>Agent: eBPF L4 Load-Balanced Routing
    Agent->>ES: Bulk Index + ECS Enrichment
    Note over ES: Automated GeoIP & ASN Lookup
    ES-->>Kibana: Live Firewall & DNS Dashboards
```
* **Zero-Grok Native Normalization:** Streams RFC 5424 firewall (`filterlog`) and Unbound DNS logs into a Cilium eBPF `LoadBalancer` VIP, preserving true pre-NAT client source IPs while enriching outbound egress with MaxMind GeoIP and Autonomous System (ASN) metadata.

### Tier 2: Active Directory Auditing & Endpoint EDR (`dc01` & `win11`)
```mermaid
sequenceDiagram
    autonumber
    participant User as Domain Principal
    participant DC as dc01 (Windows Server 2025)
    participant Agent as Elastic Agent (Windows Service)
    participant Fleet as Fleet Server
    participant ES as Elasticsearch
    participant SIEM as Elastic Security Entity Store

    User->>DC: Kerberos / NTLM Logon
    Agent->>DC: Real-Time Windows Event Log API
    Agent->>DC: Scheduled LDAPS Entity Sync (:636)
    Agent->>Fleet: Policy & Integration Sync (:443)
    Agent->>ES: Bulk Index (Security & Entity Streams)
    ES->>SIEM: Correlate User Identities & Source IPs
    SIEM-->>User: Identity & Threat Hunting Dashboards
```
* **Directory & Authentication Auditing:** Captures Windows Security channel logons, failed brute-force attempts, privilege assignments, and AD account/group changes alongside encrypted LDAPS entity correlation.
* **Kernel EDR (`Elastic Defend`):** Workstations run GPO-deployed Elastic Defend to stream real-time process execution trees, DLL loads, filesystem mutations, and socket-level network attribution directly into Kibana Security detection rules.

### Tier 3 & Tier 4: Kubernetes Infrastructure & WireGuard GELF Streaming
* **Cluster & Host Coverage:** A `kube-system` DaemonSet collects host syslog/auth telemetry, systemd health, container logs, and `kube-state-metrics` resource telemetry across all 4 nodes. `agent-pernode-elastic-agent` mounts the host `/etc/machine-id` and `/usr/lib/os-release` → `/etc/os-release` (`readOnly: true`) so ECS `host.id` and `host.os.*` reflect each underlying Ubuntu node rather than the RHEL-based container image, and enables `hostPID: true`, `privileged: true`, and read-only `/sys/firmware/dmi/tables` and `/var/lib/dpkg` mounts so Osquery can inspect host processes, listening sockets, SMBIOS hardware metadata, and installed APT packages. `fleet-server` sets `hostname: fleet-server` without host identity mounts so it remains distinct from underlying Kubernetes nodes in Elastic Security Entity Store.
* **Cross-Node Docker GELF Ingestion:** Logstash binds on `hostNetwork` port `12201` on `workstation` so remote hosts (e.g., `lenovo`) stream container logs over the encrypted Tailscale mesh without wearing out local host SSDs.

---

Fleet Server keeps its ECK Elasticsearch association for internal bootstrap. Its container uses the system CA bundle, which ECK augments with the internal Elasticsearch CA at startup. This lets Fleet Server also verify the public certificate presented by the Elasticsearch ingress.

## 🏛️ Fleet Governance & Cloud Operations

| Fleet Policy | Scope | Primary Telemetry Integrations |
| :--- | :--- | :--- |
| **ECK Infrastructure Policy** | 4-Node Kubernetes Cluster | `pfsense` (Syslog VIP `:5514`), Host `system`, `kubernetes` (`kube-state-metrics`) |
| **Domain Controller Policy** | `dc01` (Windows Server 2025) | Windows `Security`/`System` channels, `entityanalytics_ad` over LDAPS `:636` |
| **Endpoint Workstation Policy** | Domain-Joined Windows Hosts | **Elastic Defend EDR**, Windows Event Logs (incl. PowerShell & Defender), `system` |

* **Elastic AutoOps Cloud Connect:** Runs a Wolfi-based OpenTelemetry monitoring collector with a self-healing liveness check to export shard, task, and JVM diagnostics to Elastic Cloud AutoOps for proactive performance tuning.

---

## 💾 Storage Engineering: Single-Node ILM Invariant

Running Elasticsearch single-node on dedicated workstation NVMe introduces a classic operational failure mode: default templates expect `1` replica shard, which cannot be allocated on a single node—turning cluster health **`YELLOW`** and halting **Index Lifecycle Management (ILM)** rollover until disk exhaustion.

* **Custom `@custom` Component Templates:** Enforces `number_of_replicas: 0` via Elastic's supported extension points—preserving 100% factory integrity of managed Fleet packages while maintaining **`GREEN`** cluster status.
* **Deterministic Retention:** Automated ILM phases roll logs on a 3-day retention window and infrastructure metrics on a 7-day window, balancing forensic visibility with NVMe capacity.
