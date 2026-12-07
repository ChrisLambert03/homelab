# Service Catalog: Security & Productivity Tools

This section documents secrets orchestration, centralized Security Information and Event Management (SIEM) observability, developer environments, homelab dashboards, and management utilities supporting **LambertLab**.

---

## 📊 Quick Reference Matrix

| Service | Namespace / Host | Sync Wave | Endpoint | Storage |
| :--- | :--- | :--- | :--- | :--- |
| **HashiCorp Vault** | `security` | `Wave 5` | `https://vault.lambertlab.us` | <span class="pill pill-longhorn">Longhorn 1 GiB</span> |
| **External Secrets Operator** | `external-secrets` (`v2.15.0`) | `Wave 5 / 6` | In-Cluster API (`vault-backend`) | <span class="pill pill-ephemeral">Ephemeral</span> |
| **OAuth2-Proxy** | `security` | `Wave 6` | `https://auth.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Aqua Trivy Operator** | `trivy-system` (`0.38.1`) | `Wave 6` | Headlamp (`headlamp_trivy`) | <span class="pill pill-ephemeral">Ephemeral (24h TTL)</span> |
| **FleetDM (`osquery` / MDM)** | `fleetdm` (`v4.96.0`) | `Wave 6 / 7` | `https://fleetdm.lambertlab.us` | <span class="pill pill-iscsi">NAS iSCSI 10 GiB (MySQL)</span> + <span class="pill pill-ephemeral">Ephemeral (Valkey)</span> |
| **Elastic Stack & Agent** | `observability` / `kube-system` | `Wave 5–9` | `https://kibana.lambertlab.us` | <span class="pill pill-nvme">Local NVMe (`workstation`)</span> |
| **Homarr Dashboard** | `observability` | `Wave 8` | `https://homarr.lambertlab.us` | <span class="pill pill-longhorn">Longhorn 2 GiB</span> |
| **Ntfy Notifications** | `observability` | `Wave 8` | `https://ntfy.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Beszel Hub & Agents** | `lenovo` / Nodes (Docker) | Standalone | `https://beszel.lambertlab.us` | <span class="pill pill-nvme">Local Docker Volume</span> |
| **Zero-Trust Network Policies** | Cluster-wide | `Wave 1` | Cilium eBPF Ingress ACLs | <span class="pill pill-ephemeral">Ephemeral</span> |

---

## 🔒 Workload Directory

### 1. HashiCorp Vault
**Namespace:** `security` (`AppProject: security`) · **Wave:** `Wave 5` · **Endpoint:** `https://vault.lambertlab.us` · <span class="pill pill-longhorn">Longhorn 1 GiB</span>

Centralized cryptographic secrets engine and identity broker.

??? note "Storage, Auth & Secrets Scope"
    * **Storage Backend:** 1 GiB distributed Longhorn block storage with `longhorn-retain` StorageClass.
    * Stores Cloudflare API tokens, Tailscale authentication keys, database passwords, and Active Directory service account credentials.
    * Native Kubernetes authentication engine granting cluster pods time-limited, scoped tokens based on ServiceAccounts.
    * Integrated with Microsoft Entra ID via OIDC SSO for administrative console access.

---

### 2. External Secrets Operator (ESO)
**Namespace:** `external-secrets` · **Version:** Helm `v2.15.0` · **Waves:** `Wave 5` (Operator), `Wave 6` (`ClusterSecretStore` & `ExternalSecret`) · <span class="pill pill-ephemeral">Ephemeral</span>

Kubernetes operator dynamically synchronizing external secret backends into native Kubernetes Secret objects.

??? note "Vault Backend & Secret Sync Details"
    * Configures `ClusterSecretStore` named `vault-backend` pointing directly to in-cluster HashiCorp Vault (`http://vault.security.svc:8200`).
    * Authenticates using a scoped Vault token via `tokenSecretRef` stored in `external-secrets/vault-token`.
    * Eliminates plaintext secrets from Git repositories while allowing workloads across all namespaces to consume standard Kubernetes secrets declaratively via `ExternalSecret` manifests (such as `kibana-secure-settings` in `observability`, `oauth2-proxy-auth` in `security`, and `argocd-oidc-secret` in `argocd`).

---

### 3. OAuth2-Proxy & Traefik ForwardAuth
**Namespace:** `security` · **Wave:** `Wave 6` · **Endpoint:** `https://auth.lambertlab.us` · <span class="pill pill-ephemeral">Ephemeral</span>

Zero-Trust authentication gateway leveraging Microsoft Entra ID (OIDC) to protect internal applications via Traefik `ForwardAuth` middlewares.

??? note "ForwardAuth & Session Configuration"
    * Configured with the **`static://202` upstream pattern**: acts purely as an authentication oracle for Traefik, returning HTTP 202 (Accepted) for valid sessions.
    * Bound to the primary Microsoft Entra ID tenant via OIDC SSO.
    * Secures wildcard subdomains (`cookie-domain: .lambertlab.us`), allowing a single login event at the perimeter to grant access across all protected internal portals.
    * Synchronizes Entra ID group claims into headers for downstream application RBAC.

---

### 3a. Aqua Trivy Operator (Continuous Vulnerability & Config Auditing)
**Namespace:** `trivy-system` · **Version:** Helm `0.38.1` (App `0.36.1`) · **Wave:** `Wave 6` · <span class="pill pill-ephemeral">Ephemeral (24h TTL)</span>

In-cluster continuous vulnerability, configuration audit, exposed secret, and RBAC assessment scanner emitting native Kubernetes CRDs (`VulnerabilityReport`, `ConfigAuditReport`, `ExposedSecretReport`, `RbacAssessmentReport`).

??? note "Scanner & Headlamp Integration"
    * Configured with `operator.builtInTrivyServer: true`, `trivy.ignoreUnfixed: true`, `operator.scanJobsConcurrentLimit: 1`, and `operator.scannerReportTTL: "24h"` to cache `trivy-db` in-cluster and re-scan running workloads every 24 hours.
    * Visualized in Headlamp (`https://headlamp.lambertlab.us`) via the `headlamp_trivy` (`0.3.2`) plugin.

---

### 3b. FleetDM (`osquery` Visibility & Cross-Platform MDM)
**Namespace:** `fleetdm` (`AppProject: security`) · **Version:** Helm `v7.0.34` (App `v4.96.0`) · **Waves:** `Wave 6` (`fleetdm-db`), `Wave 7` (`fleetdm`) · **Endpoint:** `https://fleetdm.lambertlab.us` · <span class="pill pill-iscsi">NAS iSCSI 10 GiB (MySQL)</span>

Cross-platform endpoint visibility, CVE inventory, compliance policy auditing, and global MDM server.

??? note "Storage, Cache, Secrets & Ingress"
    * **MySQL 8 Backend:** Dedicated `fleet-mysql` StatefulSet (`mysql:8.0`) backed by a static 10 GiB iSCSI LUN (`iqn.2026-12.us.lambertlab:fleetdm-mysql`) on the NAS (`10.0.0.60:3260`).
    * **Cache:** Bundled Valkey (`redis.enabled: true`) running ephemerally via `emptyDir`.
    * **Secrets:** Database credentials (`fleetdm_mysql_password`, `fleetdm_mysql_root_password`) and Windows MDM WSTEP identity cert/key (`wstep.crt`, `wstep.key`) synced from HashiCorp Vault (`secret/data/homelab`) via `ExternalSecret`s (`fleet-mysql`, `fleet`).
    * **Ingress & Security:** Exposed internally via Traefik Ingress (`default-https-redirect`, `default-admin-only-access`) with TLS terminated at the ingress and `readOnlyRootFilesystem: true` enforced on the Fleet server pod.

---

### 4. Centralized Elastic Stack & Elastic Agent (SIEM)
**Namespaces:** `observability` (ECK on `workstation`) & `kube-system` (DaemonSet) · **Waves:** `Wave 5–9` · **Endpoints:** `https://kibana.lambertlab.us`, `https://fleet.lambertlab.us`, `https://es.lambertlab.us` (`:12201` GELF) · <span class="pill pill-nvme">Local NVMe (`workstation`)</span>

Security Information and Event Management (SIEM), identity entity analytics, and distributed telemetry pipeline.

??? note "ILM, Ingestion Pipelines & Endpoint Security"
    * **Storage Backend:** Dedicated local NVMe storage (`/home/chris/services/elasticsearch/data`) on `workstation`.
    * **Single-Node ILM Invariant:** Enforces `number_of_replicas: 0` (`shards [1]/[0]`) via `logs@custom` and `metrics@custom` to preserve solid `GREEN` cluster health and prevent ILM stalls.
    * **Perimeter Firewall & DNS Telemetry:** Dedicated Cilium L4 LoadBalancer VIP `10.0.0.210:5514` (UDP/TCP) ingesting RFC 5424 structured syslog from OPNsense (`filterlog` and `unbound`), enriched with automated MaxMind GeoIP and ASN mappings.
    * **Active Directory & Identity Ingestion (`dc01`):** Native Windows Service Elastic Agent on Windows Server 2025 (`10.10.0.10`), ingesting Windows Security events and synchronizing domain users/devices via LDAPS (`:636`).
    * **Workstation Endpoint Security (EDR):** Native Elastic Agent and Elastic Defend (`endpoint-9.3.2`) on Windows 11 (`win11-01`), streaming kernel process trees, DLL injection hooks, and malware prevention into Kibana Security (`logs-endpoint.*`).
    * **Docker & K8s Telemetry:** Logstash GELF input (`:12201` UDP/TCP) for standalone Docker logs (`lenovo`) + Elastic Agent DaemonSet in `kube-system` for node, pod, and `kube-state-metrics`.
    * **Curated SIEM Dashboards:** Pre-staged dashboards including `Firewall - Dashboard [pfSense]`, `Unbound - Dashboard [pfSense]`, `[System Windows Security] User Logons`, `Failed and Blocked Accounts`, `User & Group Management Events`, and `[Metrics System] Host overview`.
    * **Kibana & Ingress:** Tuned with `NODE_OPTIONS=--max-old-space-size=2048` and secured with `default-admin-only-access`.

---

### 5. Homarr Dashboard
**Namespace:** `observability` (`AppProject: observability`) · **Wave:** `Wave 8` · **Endpoint:** `https://homarr.lambertlab.us` · <span class="pill pill-longhorn">Longhorn 2 GiB</span>

Customizable homelab landing portal and application launcher.

??? note "Storage, TLS & Secrets"
    * **Storage Backend:** Distributed Longhorn Block Storage (`homarr-data` PVC, 2 GiB).
    * Displays real-time operational status and ping health across cluster services.
    * Secured via Traefik HTTPS termination using the cluster-wide default TLSStore.
    * Database encryption key (`SECRET_ENCRYPTION_KEY`) synced from HashiCorp Vault (`secret/data/homelab`) via `ExternalSecret` (`homarr-secrets`).

---

### 6. Ntfy Push Notification Service
**Namespace:** `observability` (`AppProject: observability`) · **Wave:** `Wave 8` · **Endpoint:** `https://ntfy.lambertlab.us` · <span class="pill pill-ephemeral">Ephemeral</span>

Lightweight, HTTP-based publish-subscribe push notification service.

??? note "Storage & GitOps Configuration"
    * Ephemeral `emptyDir` cache (`/var/cache/ntfy/cache.db`) with `ntfy`'s default `12h` message retention.
    * Deployed as a single-replica `Deployment` (`Recreate` strategy) with no Longhorn PVC overhead.
    * Dispatches real-time alerts from backup scripts, CI/CD pipelines, and health monitors directly to mobile devices.

---

### 7. Beszel Hub & Distributed Agents
**Hosts:** Hub on `lenovo` (Docker); Agents on `lenovo`, `optiplex`, `workstation` · **Engine:** Terraform Docker · **Endpoint:** `https://beszel.lambertlab.us` · <span class="pill pill-nvme">Local Docker Volume</span>

Lightweight resource telemetry, CPU/RAM utilization tracking, and hardware monitoring.

??? note "Deployment & Telemetry Details"
    * Managed via `docker/lenovo/app-beszel.tf` and `app-beszel-agent.tf`.
    * Hub runs natively in Docker on `lenovo` with persistent local host storage (`/home/chris/services/beszel/beszel_data`), kept outside Kubernetes for low overhead.
    * Distributed `beszel-agent` containers mount `/var/run/docker.sock` and `/dev/dri` to report CPU, memory, per-container metrics, disk I/O, and GPU utilization.

---

### 8. External Services Suite (`ExternalName` Integrations)
**Namespace:** `external` (`kubernetes/apps/external-services.yaml`) · **Wave:** `Wave 7`

Standalone node services, containers, and network appliances mapped into Kubernetes via `type: ExternalName` Services backed by CoreDNS static LAN host resolution (`*.lan`):

| Service | Host / Address | Ingress Endpoint | Description |
| :--- | :--- | :--- | :--- |
| **Pi-hole** | `pihole.lan:80` (`100.124.184.120`) | `https://pihole.lambertlab.us` | Network-wide DNS sinkhole, local domain resolution, and tracking ad-blocker running in Tailscale network container. |
| **Portainer** | `optiplex.lan:9000` | `https://portainer.lambertlab.us` | Graphical management web interface for standalone Docker hosts and containers. |
| **Cockpit** | `workstation.lan:9090` | `https://cockpit.lambertlab.us` | Web-based Linux system administration, storage controller monitoring, and terminal access. |
| **Code-Server** | `lenovo.lan:9882` | `https://code.lambertlab.us` | Browser-based Visual Studio Code IDE environment running directly on the cluster manager. |
| **Firefox Web** | `opti74.lan:4000` | `https://firefox.lambertlab.us` | Isolated browser sandbox running on port 4000 for secure, disposable web browsing and testing. |

---

### 9. Zero-Trust Network Policies
**Namespace:** Cluster-wide (`kubernetes/network-policies`) · **AppProject:** `security` · **Wave:** `Wave 1` · <span class="pill pill-ephemeral">Ephemeral</span>

Declarative namespace-level network isolation rules enforcing default-deny ingress semantics across `security`, `media`, `observability`, and `gaming` namespaces.

??? note "Policy Rules & Exceptions"
    * Enforces `policyTypes: [Ingress]` across target namespaces to restrict unauthorized lateral pod-to-pod movement while preserving outbound egress and DNS functionality.
    * Allows cross-namespace ingress exclusively from `traefik` and CoreDNS (`kube-system`).
    * Dedicated gaming policy (`gaming-default-deny`) allows incoming player traffic on ports `8211/UDP`, `25575/TCP`, and `8212/TCP` from `0.0.0.0/0` directly to the Palworld LoadBalancer VIP (`10.0.0.205`).
