# Application & Service Catalog

The **LambertLab** service catalog documents over 30 containerized workloads, virtual appliances, and infrastructure services running across the high-availability Kubernetes cluster and bare-metal Docker engines.

---

## 🧭 Catalog Architecture & Organization

Workloads are logically grouped into four functional categories:

1. [**Core Infrastructure & Networking**](infrastructure.md): The foundational control planes, GitOps engines, storage drivers, and ingress controllers powering the cluster.
2. [**Virtual Machines & Identity**](workstations-vms.md): Bare-metal virtualized Windows infrastructure, edge routing firewalls, and remote access gateways.
3. [**Media & Automation**](media-automation.md): High-throughput media streaming, GPU transcoding pipelines, and automated download indexing stacks.
4. [**Security & Productivity Tools**](security-tools.md): Centralized secrets management, Security Information and Event Management (SIEM) telemetry, homelab dashboards, and developer tool suites.

---

## 📊 Master Service Matrix

| Workload | Category | Environment / Namespace | Management Engine | Ingress / Endpoint | Storage Tier |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Cilium & Hubble UI** | Networking / Observability | `kube-system` | ArgoCD Helm (Wave 1) | `hubble.lambertlab.us` | Ephemeral |
| **Network Policies** | Security | Cluster-wide | ArgoCD Manifest (Wave 1) | In-Cluster CNI Enforcement | Ephemeral |
| **Multus CNI** | Infrastructure | `kube-system` | ArgoCD Manifest (Wave 2) | Host CNI Plugins | Ephemeral |
| **Metrics Server** | Infrastructure | `kube-system` | ArgoCD Helm (Wave 2) | In-Cluster API (`metrics.k8s.io`) | Ephemeral |
| **etcd-defrag** | Infrastructure | `kube-system` | ArgoCD Helm CronJob (Wave 2) | In-Cluster `etcd` Cluster | Host `/etc/kubernetes/pki/etcd` |
| **Kube-OVN** | Infrastructure | `kube-system` | ArgoCD Helm (Wave 3) | In-Cluster SDN Engine | Ephemeral |
| **Longhorn** | Storage | `longhorn-system` | ArgoCD Helm (Wave 3) | `longhorn.lambertlab.us` | Distributed Replicated Block |
| **Kube-OVN Networks** | Infrastructure | `vms` | ArgoCD Manifest (Wave 4) | L2 VPC Subnet (`ovn-ad-vpc`) | Ephemeral |
| **CoreDNS Forwarder** | Infrastructure | `kube-system` | ArgoCD Manifest (Wave 4) | Port 53 (ClusterIP) | Ephemeral |
| **Traefik Ingress** | Infrastructure | `kube-system` | ArgoCD Helm DaemonSet (Wave 5/6) | Ports 80, 443 (Edge) | Ephemeral |
| **Cert-Manager** | Infrastructure | `cert-manager` | ArgoCD Helm (Wave 5/6) | In-Cluster API | Ephemeral |
| **External Secrets Operator** | Security | `external-secrets` | ArgoCD Helm (Wave 5/6) | In-Cluster API (`vault-backend`) | Ephemeral |
| **HashiCorp Vault** | Security | `security` | ArgoCD Manifest (Wave 5) | `vault.lambertlab.us` | 1 GiB Longhorn Retained |
| **KubeVirt Operator & Config** | Infrastructure | `kubevirt` | ArgoCD Kustomize (Wave 5/6) | In-Cluster API | Ephemeral |
| **CDI Operator & Config** | Infrastructure | `cdi` | ArgoCD Kustomize (Wave 5/6) | `cdi.lambertlab.us` | Longhorn Scratch |
| **NVIDIA GPU Operator** | Infrastructure | `gpu-operator` | ArgoCD Helm (Wave 5) | `workstation` Host | Host Driver / Passthrough |
| **ECK Operator** | Infrastructure | `observability` | ArgoCD Helm (Wave 5) | In-Cluster Operator API | Ephemeral Controller |
| **Elasticsearch** | SIEM / Logging | `observability` | ECK Operator (Wave 6) | `es.lambertlab.us` / `:9200` | Dedicated Local NVMe (`workstation`) |
| **OAuth2-Proxy** | Security | `security` | ArgoCD Helm (Wave 6) | `auth.lambertlab.us` | Ephemeral (`static://202`) |
| **Trivy Operator** | Security | `trivy-system` | ArgoCD Helm (Wave 6) | In-Cluster CRDs (Headlamp) | Ephemeral (24h Report TTL) |
| **ArgoCD HA** | Infrastructure | `argocd` | ArgoCD Helm (Wave 7) | `argocd.lambertlab.us` | Redis HA Sentinel |
| **Headlamp** | Infrastructure | `headlamp` | ArgoCD Helm (Wave 7) | `headlamp.lambertlab.us` | Ephemeral |
| **KubeVirt Manager** | Virtualization | `kubevirt-manager` | ArgoCD Helm (Wave 7) | `kubevirt-manager.lambertlab.us` | Ephemeral |
| **Apache Guacamole** | Remote Access | `guacamole` | ArgoCD Helm (Wave 7) | `guacamole.lambertlab.us` | 6 GiB Longhorn PostgreSQL |
| **Kibana** | SIEM / Logging | `observability` | ECK Operator (Wave 7) | `kibana.lambertlab.us` | Ephemeral (`workstation`) |
| **Logstash** | SIEM / Logging | `observability` | ECK Operator (Wave 7) | Port 12201 (GELF UDP/TCP) | Ephemeral Pipeline (`workstation`) |
| **Fleet Server** | SIEM / Logging | `observability` | ECK Operator (Wave 7) | `fleet.lambertlab.us` | Ephemeral (Cluster Scheduled) |
| **TerraMaster TOS** | Infrastructure | `external` / Appliance | ExternalName & Ingress (Wave 7) | `nas.lambertlab.us` | Appliance OS |
| **DC01 Active Directory** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `dc01.ad.lambertlab.us` | 80 GB SAN iSCSI LUN |
| **Windows 11 Workstation** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `win11.ad.lambertlab.us` | 64 GB SAN iSCSI LUN |
| **Power BI Report Server (`pbirs01`)** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `pbirs01.ad.lambertlab.us` | 80 GB SAN iSCSI LUN |
| **SQL Server 2022 (`sql01`)** | Database | `vms` (`StatefulSet`) | ArgoCD Manifest (Wave 8) | `sql01.ad.lambertlab.us` | 50 GB SAN iSCSI LUN |
| **OPNsense Firewall** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `opnsense.lambertlab.us` | 40 GB SAN iSCSI LUN |
| **Jellyfin** | Media | `media` | ArgoCD Multi-Source (Wave 8) | `jellyfin.lambertlab.us` | Host NVMe (15Gi) + 14TB Bulk NFS |
| **Sonarr** | Media | `media` | ArgoCD Manifest (Wave 8) | `sonarr.lambertlab.us` | 20 GB SAN iSCSI LUN + Bulk NFS |
| **Radarr** | Media | `media` | ArgoCD Manifest (Wave 8) | `radarr.lambertlab.us` | 20 GB SAN iSCSI LUN + Bulk NFS |
| **Prowlarr** | Media | `media` | ArgoCD Manifest (Wave 8) | `prowlarr.lambertlab.us` | 2 GB SAN iSCSI LUN |
| **Palworld Dedicated** | Gaming | `gaming` | ArgoCD Manifest (Wave 8) | `10.0.0.205:8211` (`opti74`) | Longhorn 1-Replica Volume (25Gi) |
| **Homarr Dashboard** | Observability | `observability` | ArgoCD Manifest (Wave 8) | `homarr.lambertlab.us` | Longhorn Distributed Storage (2 GiB) |
| **Ntfy Notifications** | Observability | `observability` | ArgoCD Manifest (Wave 8) | `ntfy.lambertlab.us` | Longhorn Retained Volume (1Gi) |
| **Elastic Agent (Cluster DaemonSet)** | SIEM / Logging | `kube-system` | ArgoCD Helm (Wave 9) | In-Cluster Host DaemonSet | Ephemeral DaemonSet |
| **Elastic Agent Syslog VIP** | SIEM / Logging | `observability` | ArgoCD Manifest (Wave 9) | `10.0.0.210:5514` (UDP/TCP) | Cilium LoadBalancer (`lan-pool`) |
| **Elastic Agent (Windows AD)** | SIEM / Identity | `vms` (`dc01`, `win11`, `pbirs01`) | Native Windows Service (GPO) | `fleet.lambertlab.us` / LDAPS `:636` | Windows Host Service |
| **Elastic AutoOps** | Observability | `autoops-agents` | ArgoCD Manifest (Wave 9) | Elastic Cloud AutoOps | Ephemeral Agent |
| **Tailscale Subnet Router** | Infrastructure | `optiplex` (Host) | Ansible / Host Daemon | `*.lambertlab.us` Mesh | Host System |
| **Tdarr (Transcoder)** | Media | `workstation` (Docker) | Terraform Docker | `tdarr.lambertlab.us` | 14TB TerraMaster NFS Pool |
| **Beszel Hub & Agents** | Observability | `lenovo` (Hub) / Nodes | Terraform Docker | `beszel.lambertlab.us` | Local Docker Volume |
| **Pi-hole** | Security | `external` / Docker | ExternalName & Ingress | `pihole.lambertlab.us` | Local Docker Volume |
| **Portainer** | Management | `optiplex` (Docker) | Terraform Docker | `portainer.lambertlab.us` | Local Docker Volume |
| **Cockpit** | Management | `workstation` / Node | ExternalName & Ingress | `cockpit.lambertlab.us` | Host System |
| **Code-Server** | Developer Tools | `lenovo` / Node | ExternalName & Ingress | `code.lambertlab.us` | Host Filesystem |
| **Firefox Web Sandbox** | Developer Tools | `external` (`opti74`) | ExternalName & Ingress | `firefox.lambertlab.us` | Ephemeral Container |
