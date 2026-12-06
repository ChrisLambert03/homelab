# LambertLab Hybrid Cloud & Platform Infrastructure

<div align="center">

[![Documentation](https://img.shields.io/badge/Documentation-Live-526CFE?style=for-the-badge&logo=materialformkdocs&logoColor=white)](https://docs.lambertlab.us/)
[![Secret Scan (TruffleHog)](https://img.shields.io/github/actions/workflow/status/ChrisLambert03/homelab/trufflehog.yaml?branch=main&label=Secret%20Scan&style=for-the-badge&logo=githubactions&logoColor=white)](https://github.com/ChrisLambert03/homelab/actions/workflows/trufflehog.yaml)
[![Kubernetes CI](https://img.shields.io/github/actions/workflow/status/ChrisLambert03/homelab/kubernetes.yaml?branch=main&label=Kubernetes%20CI&style=for-the-badge&logo=githubactions&logoColor=white)](https://github.com/ChrisLambert03/homelab/actions/workflows/kubernetes.yaml)
[![Terraform CI](https://img.shields.io/github/actions/workflow/status/ChrisLambert03/homelab/terraform.yaml?branch=main&label=Terraform%20CI&style=for-the-badge&logo=githubactions&logoColor=white)](https://github.com/ChrisLambert03/homelab/actions/workflows/terraform.yaml)
[![Ansible CI](https://img.shields.io/github/actions/workflow/status/ChrisLambert03/homelab/ansible.yaml?branch=main&label=Ansible%20CI&style=for-the-badge&logo=githubactions&logoColor=white)](https://github.com/ChrisLambert03/homelab/actions/workflows/ansible.yaml)
[![Deploy Docs](https://img.shields.io/github/actions/workflow/status/ChrisLambert03/homelab/docs.yml?branch=main&label=Docs%20Build&style=for-the-badge&logo=githubactions&logoColor=white)](https://github.com/ChrisLambert03/homelab/actions/workflows/docs.yml)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-kubeadm_v1.37-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)](https://kubernetes.io)
[![ArgoCD](https://img.shields.io/badge/ArgoCD-GitOps_HA-EF6036?style=for-the-badge&logo=argo&logoColor=white)](https://argoproj.github.io)
[![Cilium](https://img.shields.io/badge/CNI-Cilium_eBPF-F8C517?style=for-the-badge&logo=cilium&logoColor=black)](https://cilium.io)
[![KubeVirt](https://img.shields.io/badge/KubeVirt-v1.10-purple?style=for-the-badge&logo=redhatopenshift&logoColor=white)](https://kubevirt.io)
[![Elastic Stack](https://img.shields.io/badge/Elastic_ECK-9.x_SIEM_%26_EDR-005571?style=for-the-badge&logo=elastic&logoColor=white)](https://www.elastic.co)
[![Active Directory](https://img.shields.io/badge/Hybrid_Identity-AD_%2B_Entra_ID-0078D4?style=for-the-badge&logo=microsoftazure&logoColor=white)](https://learn.microsoft.com/en-us/entra/identity/)
[![Terraform](https://img.shields.io/badge/Terraform-v1.x-blueviolet?style=for-the-badge&logo=terraform&logoColor=white)](https://www.terraform.io)
[![Vault](https://img.shields.io/badge/Vault-Secured-000000?style=for-the-badge&logo=vault&logoColor=white)](https://www.vaultproject.io)

</div>

---

## ⚡ Overview

**LambertLab** is a bare-metal production cloud and zero-trust hybrid infrastructure platform orchestrated declaratively with **10-Wave GitOps (ArgoCD HA)**, **Terraform**, and **Ansible**. It runs upstream **Kubernetes (`kubeadm v1.37`)**, virtualized **Windows Server 2025 / Windows 11 / OPNsense (`KubeVirt`)**, **Hybrid Identity (Active Directory + Microsoft Entra ID)**, and an **Elastic ECK Security Information & Event Management (SIEM) + EDR** pipeline on dedicated compute and SAN storage.

Full architecture diagrams, design rationales, case studies, and service catalogs live on **[docs.lambertlab.us](https://docs.lambertlab.us/)**.

---

## 🛠️ Key Technical Highlights

* **High-Availability Control Plane & GPU Compute**: Upstream `kubeadm` 3-node stacked `etcd` HA quorum (`kube-vip` failover) paired with a dual-socket ECC compute node (`workstation`, RTX A4500 GPU) for VMs, SIEM indexing, and hardware transcoding.
* **10-Wave GitOps & Full-Stack IaC**: ArgoCD HA reconciles 40+ workloads across deterministic Sync Waves (`0–9`), backed by HashiCorp Vault + External Secrets Operator, Terraform (Cloudflare DNS, AD DS, Docker), Ansible, and automated PR CI gates (`kubeconform`, `yamllint`, `ansible-lint`, `terraform`, `mkdocs --strict`).
* **Cilium eBPF & Kube-OVN SDN**: `kube-proxy`-less Cilium eBPF primary CNI with native L2 LoadBalancer VIPs and Default-Deny `NetworkPolicies`, layered with Kube-OVN Geneve L2 VPCs over Multus and CoreDNS split-horizon / conditional AD DNS forwarding.
* **Hybrid Identity & Endpoint Governance**: Bidirectional federation between on-premises Windows Server 2025 Active Directory (`dc01`) and Microsoft Entra ID via Entra Connect Sync (Password Hash Sync + Seamless SSO), native Kubernetes API Entra RBAC, GPO-enforced BitLocker vTPM encryption, Windows LAPS, AD CS auto-enrollment, and clientless HTML5 access via Apache Guacamole (OIDC + LDAPS).
* **KubeVirt Virtualization & Tiered Storage**: Declarative VMs (`dc01`, `opnsense`, `win11`, `pbirs01`) paired with automated Sysprep provisioning, backed by raw TerraMaster SAN iSCSI LUNs, distributed Longhorn CSI (`Retain` policies), bulk NFSv4 pools, and node-pinned NVMe.
* **Centralized SIEM & Endpoint Detection (Elastic ECK 9.x)**: Kubernetes-orchestrated Elasticsearch, Kibana, Logstash, Elastic Fleet, Elastic Defend kernel EDR, and AutoOps Cloud Connect—correlating OPNsense firewall/DNS logs, AD security telemetry, container logs, and host metrics.

---

## 🖥️ Cluster Architecture at a Glance

A **3-node HA control plane** (`optiplex`, `opti74`, `opti76`) runs stacked `etcd` and API services behind a floating `kube-vip` endpoint, scheduling heavy SIEM, GPU, and **KubeVirt** workloads onto a 128 GB ECC **`workstation`** node. Virtual machines connect to an isolated **`ovn-ad-vpc`** (`10.10.0.0/24`) Geneve L2 overlay routed by a virtualized **OPNsense** firewall (`10.10.0.1`), with **Active Directory (`dc01`)** providing identity, DNS, and internal AD CS certificates across domain-joined Windows workloads and Kubernetes pods. Remote access terminates cleanly over **Tailscale WireGuard** and **Cloudflare DNS** into **Traefik** edge ingress with two-tier IP allowlists and wildcard TLS.

---

## 📂 Repository Structure

```text
.
├── kubernetes/                  # GitOps Manifests, Kustomizations & Helm Values (Waves 0–9)
│   ├── apps/                    # ArgoCD Root App, AppProjects & App-of-Apps Waves 0–9
│   ├── config/                  # Cluster Configs (Traefik Middlewares, CoreDNS, Vault/ESO)
│   ├── gaming/                  # Dedicated Game Servers (Palworld)
│   ├── infrastructure/          # Cilium, Kube-OVN, Multus, Longhorn, KubeVirt, Guacamole, Traefik
│   ├── media/                   # Media Pipeline (Jellyfin NVENC, Sonarr, Radarr, Prowlarr)
│   ├── network-policies/        # Centralized Default-Deny Cilium NetworkPolicies
│   ├── observability/           # ECK Elastic Stack (ES, Kibana, Logstash, Fleet, AutoOps), Homarr, Ntfy
│   ├── security/                # HashiCorp Vault & OAuth2-Proxy ForwardAuth
│   └── vms/                     # KubeVirt Guests (DC01, OPNsense, Win11, PBIRS01) & SQL Server
├── terraform/                   # Declarative IaC (Active Directory, Cloudflare DNS, Docker, Vault)
├── ansible/                     # Bare-Metal Host Prep, iSCSI Timers, Multipath & NIC Offload Tuning
├── docker/                      # Standalone Docker Stacks on Dedicated Hosts
├── schemas/                     # Version-Pinned Cluster CRD Schemas for kubeconform CI
├── .github/workflows/           # CI Verification & GitHub Pages Deployment Pipelines
└── docs/                        # Portfolio Docs Portal (docs.lambertlab.us)
```

---

## 🎯 Platform Status & Engineering Roadmap

- [x] **Centralized SIEM, EDR & Elastic Fleet Telemetry:** ECK 9.x stack on NVMe with single-node ILM (`GREEN`), OPNsense firewall/Unbound DNS ingestion, AD Entity Analytics (`dc01`), Elastic Defend kernel EDR (`win11`), and Elastic AutoOps Cloud Connect.
- [x] **Zero-Trust Ingress, Hybrid Identity & CVE Scanning:** Traefik two-tier IP ACLs, OAuth2-Proxy (`ForwardAuth`), Entra ID OIDC RBAC for Kubernetes, Trivy Operator continuous CVE scanning, Windows LAPS, AD CS auto-enrollment, and vTPM BitLocker.
- [x] **High-Availability Control Plane & SDN Evolution:** Migrated cleanly from K3s/VXLAN/Docker-ELK to upstream `kubeadm v1.37` HA, Cilium `kube-proxy`-less eBPF, and Kube-OVN Geneve VPCs.
- [ ] **Kernel eBPF Runtime Threat Detection:** Deploy Cilium Tetragon DaemonSet to stream syscall & process-escape telemetry into Elastic SIEM.
- [ ] **Automated Cluster DR Orchestration:** Add Velero + S3-compatible object storage for scheduled manifest/CSI backup drills and HA OPNsense (`CARP` + `pfsync`).
- [ ] **Policy Guardrails & GPU Telemetry:** Introduce Kyverno admission policies and NVIDIA DCGM exporter metrics.
