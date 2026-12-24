# LambertLab Infrastructure & Platform Engineering

[![Secret Scan (TruffleHog)](https://github.com/ChrisLambert03/homelab/actions/workflows/trufflehog.yaml/badge.svg)](https://github.com/ChrisLambert03/homelab/actions/workflows/trufflehog.yaml)
[![Deploy Documentation](https://github.com/ChrisLambert03/homelab/actions/workflows/docs.yml/badge.svg)](https://github.com/ChrisLambert03/homelab/actions/workflows/docs.yml)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-kubeadm_v1.37-326CE5?logo=kubernetes&logoColor=white)](https://kubernetes.io)
[![GitOps](https://img.shields.io/badge/GitOps-ArgoCD_HA-EF6036?logo=argo&logoColor=white)](https://argoproj.github.io)
[![Cilium](https://img.shields.io/badge/CNI-Cilium_eBPF-F8C517?logo=cilium&logoColor=black)](https://cilium.io)
[![KubeVirt](https://img.shields.io/badge/Virtualization-KubeVirt_v1.10-326CE5?logo=kubernetes&logoColor=white)](https://kubevirt.io)
[![Terraform](https://img.shields.io/badge/IaC-Terraform-844FBA?logo=terraform&logoColor=white)](https://www.terraform.io)
[![Ansible](https://img.shields.io/badge/Automation-Ansible-EE0000?logo=ansible&logoColor=white)](https://www.ansible.com)
[![HashiCorp Vault](https://img.shields.io/badge/Secrets-HashiCorp_Vault-FFEC6E?logo=vault&logoColor=black)](https://www.vaultproject.io)
[![Elastic Stack](https://img.shields.io/badge/SIEM-Elastic_Stack_9.x-005571?logo=elastic&logoColor=white)](https://www.elastic.co)
[![Traefik](https://img.shields.io/badge/Ingress-Traefik-24A1C1?logo=traefikproxy&logoColor=white)](https://traefik.io)
[![Tailscale](https://img.shields.io/badge/Mesh_VPN-Tailscale-242424?logo=tailscale&logoColor=white)](https://tailscale.com)
[![Entra ID](https://img.shields.io/badge/Identity-Entra_ID_%2B_AD-0078D4?logo=microsoftazure&logoColor=white)](https://learn.microsoft.com/en-us/entra/identity/)

Welcome to **LambertLab**, a self-hosted, bare-metal **Zero-Trust infrastructure portfolio** orchestrated declaratively through **10-Wave GitOps**, **Kubernetes High Availability**, **Software-Defined Networking**, and **Full-Stack Security Telemetry**.

---

## 🎯 Platform at a Glance

| Engineering Domain | Core Stack & Architecture | Key Outcome |
| :--- | :--- | :--- |
| **Control Plane & Compute** | 4-Node Physical Cluster · Upstream `kubeadm` (`v1.37`) · 3-Node Stacked `etcd` · `kube-vip` · NVIDIA RTX A4500 GPU | Single-node failure resilience with isolated dual-socket ECC compute for SIEM & VMs |
| **GitOps & Infrastructure as Code (IaC)** | ArgoCD HA (40+ Apps, 10 Waves) · Terraform (Cloudflare DNS, Active Directory, Docker) · Ansible (Host Provisioning) · Vault + ESO · `kubeconform` CI | 100% declarative Kubernetes, cloud DNS, directory, and host OS state with zero plaintext secrets in Git |
| **Networking & Zero-Trust** | Cilium eBPF (`kube-proxy`-less + L2 LB) · Kube-OVN Geneve L2 VPC · Multus · CoreDNS Split-Horizon · Traefik · Tailscale | O(1) eBPF kernel service routing, Default-Deny microsegmentation, isolated Geneve L2 VM VPCs with embedded IPAM/DHCP, and two-tier IP + SSO ingress |
| **Hybrid Identity (Active Directory / Entra ID)** | Windows Server 2025 Active Directory · Microsoft Entra Connect Sync (PHS + Seamless SSO) · AD CS PKI · Native K8s OIDC RBAC · GPO (BitLocker vTPM + LAPS) | Hybrid cloud/on-prem SSO & directory sync, instant token-expiry RBAC revocation, and automated GPO endpoint hardening |
| **Virtualization & Storage** | KubeVirt (`v1.10`) · OVMF Secure Boot + vTPM 2.0 · TerraMaster SAN iSCSI · Longhorn CSI · NFSv4 | Side-by-side Windows/OPNsense VMs & containers sharing unified Kubernetes scheduling & retention guarantees |
| **Security Information & Event Management (SIEM) & EDR** | ECK Operator (`9.x`) · Elasticsearch · Kibana · Logstash · Elastic Fleet & Defend EDR · AutoOps Cloud | Multi-tier correlation across firewall flows, recursive DNS, AD security logs, kernel EDR, and container metrics |

---

## 🌐 End-to-End Architecture

```mermaid
graph TD
    User["Platform Engineer / Remote Client"] -->|HTTPS over Tailscale WireGuard| CF["Cloudflare Edge DNS<br/>(*.lambertlab.us)"]
    CF --> Traefik["Traefik Edge Ingress<br/>Wildcard TLS + IP Allowlists + ForwardAuth"]

    subgraph EdgeGate["Zero-Trust Auth & Bastion"]
        Traefik --> Entra["Microsoft Entra ID<br/>(OIDC SSO + MFA)"]
        Traefik --> Guac["Apache Guacamole<br/>(HTML5 RDP/SSH Bastion)"]
        Traefik --> Argo["ArgoCD HA<br/>(10-Wave GitOps)"]
        Traefik --> Vault["HashiCorp Vault + ESO<br/>(Dynamic Secrets)"]
    end

    subgraph K8s["Kubernetes HA Cluster (kubeadm v1.37 / Cilium eBPF)"]
        ControlPlane["3-Node Stacked etcd Quorum<br/>(optiplex, opti74, opti76 + kube-vip VIP)"]
        CoreDNS["CoreDNS Forwarder & Split-Horizon<br/>(Dual-Homed Multus AD Lookup)"]
        Workstation["Heavy Compute Worker (workstation)<br/>Dual Xeon 16c/32t · 128 GB ECC · RTX A4500"]
    end

    subgraph SDN["Kube-OVN Geneve L2 VPC (ovn-ad-vpc · 10.10.0.0/24)"]
        OPNsense["OPNsense Virtual Firewall<br/>Gateway + Unbound DNS"]
        DC01["Windows Server 2025 (DC01)<br/>AD DS · LDAPS :636 · AD CS · Entra Sync"]
        Win11["Windows 11 / Power BI / SQL Server<br/>Unattended Sysprep · BitLocker · LAPS · EDR"]
        Guac -.->|Multus Geneve Overlay| Win11
        CoreDNS -.->|Active Health-Checked DNS| DC01
    end

    subgraph SIEM["Centralized SIEM & Storage Fabric"]
        ECK["ECK Elastic Stack 9.x (Workstation NVMe)<br/>Elasticsearch · Kibana · Logstash · Fleet + AutoOps"]
        Storage["TerraMaster SAN iSCSI LUNs + Longhorn CSI + NFSv4"]
    end

    OPNsense -->|RFC 5424 Syslog via Cilium VIP| ECK
    DC01 -->|Security Logs + LDAPS Entities| ECK
    Win11 -->|Elastic Defend Kernel EDR| ECK
    K8s -->|Host, Audit & Container Metrics| ECK
    Workstation --> Storage
```

---

## 🧭 Architecture & Portfolio Guide

=== "Architecture Deep-Dives"

    Explore visual diagrams, system boundaries, and architectural trade-offs across each infrastructure layer:

    <div class="grid cards" markdown>

    -   :material-server-network:{ .lg .middle } **Hardware & Quorum Topology**

        ---

        Heterogeneous 4-node physical fleet, 2/3 stacked `etcd` HA, and dual-socket GPU workload isolation.

        [:octicons-arrow-right-24: Explore Hardware](architecture/hardware.md)

    -   :material-source-branch:{ .lg .middle } **GitOps & Infrastructure as Code**

        ---

        ArgoCD 10-wave orchestration, Terraform and Ansible automation, and CI validation for manifests and [Helm override documentation](architecture/gitops.md#helm-override-documentation).

        [:octicons-arrow-right-24: Explore GitOps](architecture/gitops.md)

    -   :material-shield-lock-outline:{ .lg .middle } **Networking & Zero-Trust Ingress**

        ---

        Cilium eBPF, Kube-OVN Geneve L2 VPC, Split-Horizon DNS, and two-tier Traefik ingress filtering.

        [:octicons-arrow-right-24: Explore Networking](architecture/networking.md)

    -   :material-nas:{ .lg .middle } **Tiered Storage & SAN**

        ---

        Matching iSCSI SAN LUNs, replicated Longhorn CSI, NFSv4 pools, and node-pinned NVMe to workload I/O profiles.

        [:octicons-arrow-right-24: Explore Storage](architecture/storage.md)

    -   :material-account-key-outline:{ .lg .middle } **Hybrid Identity & Endpoints**

        ---

        Windows Server 2025 AD + Entra Connect Sync (Seamless SSO), native Kubernetes Entra RBAC, LAPS, and vTPM BitLocker.

        [:octicons-arrow-right-24: Explore Identity](architecture/identity.md)

    -   :material-desktop-classic:{ .lg .middle } **KubeVirt Virtualization**

        ---

        Secure Boot + vTPM 2.0 Windows VMs, automated Sysprep pipelines, line-rate SAN flashing, and Kube-OVN Layer-2 SDN.

        [:octicons-arrow-right-24: Explore Virtualization](architecture/virtualization.md)

    -   :material-remote-desktop:{ .lg .middle } **Clientless RDP/SSH Bastion (Guacamole)**

        ---

        Multi-provider OIDC/LDAPS auth chaining, dynamic JVM PKI injection, and direct VPC access.

        [:octicons-arrow-right-24: Explore Guacamole](architecture/guacamole.md)

    -   :material-shield-search:{ .lg .middle } **Elastic SIEM, EDR & Telemetry**

        ---

        4-tier ECK telemetry pipelines (OPNsense, AD, EDR, K8s), AutoOps diagnostics, and single-node ILM stability.

        [:octicons-arrow-right-24: Explore SIEM & Logging](architecture/logging.md)

    </div>

=== "Platform Catalog & Case Studies"

    Inspect every deployed application and how the platform evolved to solve real infrastructure engineering constraints:

    <div class="grid cards" markdown>

    -   :material-view-grid-outline:{ .lg .middle } **Platform Service Catalog**

        ---

        Unified Sync Wave `0–9` deployment matrix across infrastructure, virtualization, security, and media workloads.

        [:octicons-arrow-right-24: Open Service Catalog](catalog/index.md)

    -   :material-backup-restore:{ .lg .middle } **Disaster Recovery & Resilience**

        ---

        Staged cold-boot recovery chain, quorum preservation rules, and dual-identity break-glass safeguards.

        [:octicons-arrow-right-24: View DR Runbook](reliability/disaster-recovery.md)

    -   :material-swap-horizontal:{ .lg .middle } **Platform Evolution & Migrations**

        ---

        Architectural case studies covering `K3s → kubeadm HA`, `Docker → ECK Operator + AutoOps`, and `VXLAN → Kube-OVN SDN`.

        [:octicons-arrow-right-24: Read Case Studies](reliability/platform-migrations.md)

    </div>

---

## 📂 Repository Map

| Directory | Contents | Source |
| :--- | :--- | :--- |
| **`kubernetes/`** | ArgoCD Wave `0–9` apps, Cilium, Kube-OVN, ECK SIEM, Vault, KubeVirt VMs & workloads | [`kubernetes/`](https://github.com/ChrisLambert03/homelab/tree/main/kubernetes) |
| **`terraform/`** | Cloudflare DNS, Active Directory OUs/groups/accounts, Tailscale & Docker stacks | [`terraform/`](https://github.com/ChrisLambert03/homelab/tree/main/terraform) |
| **`ansible/`** | Physical host preparation, iSCSI timeouts, multipath safety & NIC offload tuning | [`ansible/`](https://github.com/ChrisLambert03/homelab/tree/main/ansible) |
| **`.github/workflows/`** | Continuous validation (`yamllint`, `ansible-lint`, `kubeconform`, `terraform`, `mkdocs`) | [`.github/workflows/`](https://github.com/ChrisLambert03/homelab/tree/main/.github/workflows) |
