# Application & Service Catalog

The **LambertLab** service catalog documents over 40 containerized workloads, virtual appliances, and infrastructure services running across the high-availability Kubernetes cluster and standalone Docker hosts.

---

## 🧭 Catalog Architecture & Organization

Workloads are logically grouped into four functional categories:

<div class="grid cards" markdown>

-   :material-kubernetes:{ .lg .middle } **Core Infrastructure & Networking**

    ---

    The foundational control planes, GitOps engines, storage drivers, and ingress controllers powering the cluster.

    [:octicons-arrow-right-24: View Infrastructure](infrastructure.md)

-   :material-desktop-classic:{ .lg .middle } **Virtual Machines & Identity**

    ---

    Virtualized Windows infrastructure, edge routing firewalls, and remote access gateways.

    [:octicons-arrow-right-24: View VMs & Identity](workstations-vms.md)

-   :material-filmstrip-box-multiple:{ .lg .middle } **Media & Automation**

    ---

    High-throughput media streaming, GPU transcoding pipelines, and automated download indexing stacks.

    [:octicons-arrow-right-24: View Media Stack](media-automation.md)

-   :material-shield-check-outline:{ .lg .middle } **Security & Productivity Tools**

    ---

    Centralized secrets management, SIEM telemetry, homelab dashboards, and developer tool suites.

    [:octicons-arrow-right-24: View Security & Tools](security-tools.md)

</div>

---

## 📊 Master Service Matrix

| Workload | Category | Environment / Namespace | Management Engine | Ingress / Endpoint | Storage Tier |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Cilium & Hubble UI** | Networking / Observability | `kube-system` | ArgoCD Helm (Wave 1) | `hubble.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Network Policies** | Security | Cluster-wide | ArgoCD Manifest (Wave 1) | In-Cluster CNI Enforcement | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Multus CNI** | Infrastructure | `kube-system` | ArgoCD Manifest (Wave 2) | Host CNI Plugins | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Metrics Server** | Infrastructure | `kube-system` | ArgoCD Helm (Wave 2) | In-Cluster API (`metrics.k8s.io`) | <span class="pill pill-ephemeral">Ephemeral</span> |
| **etcd-defrag** | Infrastructure | `kube-system` | ArgoCD Helm CronJob (Wave 2) | In-Cluster `etcd` Cluster | <span class="pill pill-nvme">Host `/etc/kubernetes/pki/etcd`</span> |
| **Kube-OVN** | Infrastructure | `kube-system` | ArgoCD Helm (Wave 3) | In-Cluster SDN Engine | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Longhorn** | Storage | `longhorn-system` | ArgoCD Helm (Wave 3) | `longhorn.lambertlab.us` | <span class="pill pill-longhorn">Longhorn CSI</span> |
| **Kube-OVN Networks** | Infrastructure | `vms` | ArgoCD Manifest (Wave 4) | L2 VPC Subnet (`ovn-ad-vpc`) | <span class="pill pill-ephemeral">Ephemeral</span> |
| **CoreDNS Forwarder** | Infrastructure | `kube-system` | ArgoCD Manifest (Wave 4) | Port 53 (ClusterIP) | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Traefik Ingress** | Infrastructure | `kube-system` | ArgoCD Helm DaemonSet (Wave 5/6) | Ports 80, 443 (Edge) | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Cert-Manager** | Infrastructure | `cert-manager` | ArgoCD Helm (Wave 5/6) | In-Cluster API | <span class="pill pill-ephemeral">Ephemeral</span> |
| **External Secrets Operator** | Security | `external-secrets` | ArgoCD Helm (Wave 5/6) | In-Cluster API (`vault-backend`) | <span class="pill pill-ephemeral">Ephemeral</span> |
| **HashiCorp Vault** | Security | `security` | ArgoCD Manifest (Wave 5) | `vault.lambertlab.us` | <span class="pill pill-longhorn">Longhorn 1 GiB</span> |
| **KubeVirt Operator & Config** | Infrastructure | `kubevirt` | ArgoCD Kustomize (Wave 5/6) | In-Cluster API | <span class="pill pill-ephemeral">Ephemeral</span> |
| **CDI Operator & Config** | Infrastructure | `cdi` | ArgoCD Kustomize (Wave 5/6) | `cdi.lambertlab.us` | <span class="pill pill-longhorn">Longhorn Scratch</span> |
| **NVIDIA GPU Operator** | Infrastructure | `gpu-operator` | ArgoCD Helm (Wave 5) | `workstation` Host | <span class="pill pill-nvme">Host Driver / Passthrough</span> |
| **ECK Operator** | Infrastructure | `observability` | ArgoCD Helm (Wave 5) | In-Cluster Operator API | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Elasticsearch** | SIEM / Logging | `observability` | ECK Operator (Wave 6) | `es.lambertlab.us` / `:9200` | <span class="pill pill-nvme">Local NVMe (`workstation`)</span> |
| **OAuth2-Proxy** | Security | `security` | ArgoCD Helm (Wave 6) | `auth.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Trivy Operator** | Security | `trivy-system` | ArgoCD Helm (Wave 6) | In-Cluster CRDs (Headlamp) | <span class="pill pill-ephemeral">Ephemeral (24h TTL)</span> |
| **ArgoCD HA** | Infrastructure | `argocd` | ArgoCD Helm (Wave 7) | `argocd.lambertlab.us` | <span class="pill pill-ephemeral">Redis HA Sentinel</span> |
| **Headlamp** | Infrastructure | `headlamp` | ArgoCD Helm (Wave 7) | `headlamp.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral</span> |
| **Apache Guacamole** | Remote Access | `guacamole` | ArgoCD Helm (Wave 7) | `guacamole.lambertlab.us` | <span class="pill pill-longhorn">Longhorn 6 GiB (PostgreSQL)</span> |
| **Kibana** | SIEM / Logging | `observability` | ECK Operator (Wave 7) | `kibana.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral (`workstation`)</span> |
| **Logstash** | SIEM / Logging | `observability` | ECK Operator (Wave 7) | Port 12201 (GELF UDP/TCP) | <span class="pill pill-ephemeral">Ephemeral (`workstation`)</span> |
| **Fleet Server** | SIEM / Logging | `observability` | ECK Operator (Wave 7) | `fleet.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral</span> |
| **TerraMaster TOS** | Infrastructure | `external` / Appliance | ExternalName & Ingress (Wave 7) | `nas.lambertlab.us` | <span class="pill pill-ephemeral">Appliance OS</span> |
| **Tailscale Operator & `ovn-ad-vpc` Router** | Networking | `tailscale` | ArgoCD Helm (Wave 7) | `k8s-ovn-ad-vpc` (`10.10.0.0/24`) | <span class="pill pill-ephemeral">Ephemeral</span> |
| **DC01 Active Directory** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `dc01.ad.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (80 GB)</span> |
| **Windows 11 Workstation** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `win11.ad.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (64 GB)</span> |
| **Power BI Report Server (`pbirs01`)** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `pbirs01.ad.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (80 GB)</span> |
| **SQL Server 2022 (`sql01`)** | Database | `vms` (`StatefulSet`) | ArgoCD Manifest (Wave 8) | `sql01.ad.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (50 GB)</span> |
| **OPNsense Firewall** | Virtualization | `vms` (KubeVirt) | ArgoCD Manifest (Wave 8) | `opnsense.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (40 GB)</span> |
| **Jellyfin** | Media | `media` | ArgoCD Multi-Source (Wave 8) | `jellyfin.lambertlab.us` | <span class="pill pill-nvme">Host NVMe (15Gi)</span> <span class="pill pill-nfs">Bulk NFS</span> |
| **Sonarr** | Media | `media` | ArgoCD Manifest (Wave 8) | `sonarr.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (20 GB)</span> <span class="pill pill-nfs">Bulk NFS</span> |
| **Radarr** | Media | `media` | ArgoCD Manifest (Wave 8) | `radarr.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (20 GB)</span> <span class="pill pill-nfs">Bulk NFS</span> |
| **Prowlarr** | Media | `media` | ArgoCD Manifest (Wave 8) | `prowlarr.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (2 GB)</span> |
| **Palworld Dedicated** | Gaming | `gaming` | ArgoCD Manifest (Wave 8) | `10.0.0.205:8211` (`opti74`) | <span class="pill pill-longhorn">Longhorn 1-Replica (25Gi)</span> |
| **Homarr Dashboard** | Observability | `observability` | ArgoCD Manifest (Wave 8) | `homarr.lambertlab.us` | <span class="pill pill-longhorn">Longhorn 2 GiB</span> |
| **Ntfy Notifications** | Observability | `observability` | ArgoCD Manifest (Wave 8) | `ntfy.lambertlab.us` | <span class="pill pill-longhorn">Longhorn 1 GiB</span> |
| **Elastic Agent (Cluster DaemonSet)** | SIEM / Logging | `kube-system` | ArgoCD Helm (Wave 9) | In-Cluster Host DaemonSet | <span class="pill pill-ephemeral">Ephemeral DaemonSet</span> |
| **Elastic Agent Syslog VIP** | SIEM / Logging | `observability` | ArgoCD Manifest (Wave 9) | `10.0.0.210:5514` (UDP/TCP) | <span class="pill pill-ephemeral">Cilium LB (`lan-pool`)</span> |
| **Elastic Agent (Windows AD)** | SIEM / Identity | `vms` (`dc01`, `win11`, `pbirs01`) | Native Windows Service (GPO) | `fleet.lambertlab.us` / LDAPS `:636` | <span class="pill pill-ephemeral">Windows Host Service</span> |
| **Elastic AutoOps** | Observability | `autoops-agents` | ArgoCD Manifest (Wave 9) | Elastic Cloud AutoOps | <span class="pill pill-ephemeral">Ephemeral Agent</span> |
| **Tailscale Subnet Router** | Infrastructure | `optiplex` (Host) | Ansible / Host Daemon | `*.lambertlab.us` Mesh | <span class="pill pill-ephemeral">Host System</span> |
| **Tdarr (Transcoder)** | Media | `workstation` (Docker) | Terraform Docker | `tdarr.lambertlab.us` | <span class="pill pill-nfs">14TB TerraMaster NFS</span> |
| **Beszel Hub & Agents** | Observability | `lenovo` (Hub) / Nodes | Terraform Docker | `beszel.lambertlab.us` | <span class="pill pill-nvme">Local Docker Volume</span> |
| **Pi-hole** | Security | `external` / Docker | ExternalName & Ingress | `pihole.lambertlab.us` | <span class="pill pill-nvme">Local Docker Volume</span> |
| **Portainer** | Management | `optiplex` (Docker) | Terraform Docker | `portainer.lambertlab.us` | <span class="pill pill-nvme">Local Docker Volume</span> |
| **Cockpit** | Management | `workstation` / Node | ExternalName & Ingress | `cockpit.lambertlab.us` | <span class="pill pill-ephemeral">Host System</span> |
| **Code-Server** | Developer Tools | `lenovo` / Node | ExternalName & Ingress | `code.lambertlab.us` | <span class="pill pill-nvme">Host Filesystem</span> |
| **Firefox Web Sandbox** | Developer Tools | `external` (`opti74`) | ExternalName & Ingress | `firefox.lambertlab.us` | <span class="pill pill-ephemeral">Ephemeral Container</span> |
