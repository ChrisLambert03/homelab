# Service Catalog: Virtual Machines & Identity

This section documents the virtual machines, edge routing firewalls, and remote access gateways operating under **KubeVirt** and Kubernetes.

---

## 📊 Quick Reference Matrix

| Service | Runtime / Namespace | Sync Wave | Endpoint / IP | Storage |
| :--- | :--- | :--- | :--- | :--- |
| **DC01 (AD DS / DNS / CA)** | `vms` (`VirtualMachine`) | `Wave 8` | `dc01.ad.lambertlab.us` (`10.10.0.10`) | <span class="pill pill-iscsi">iSCSI LUN (80 GB)</span> |
| **Windows 11 (`win11`)** | `vms` (`VirtualMachine`) | `Wave 8` | `win11-01.ad.lambertlab.us` (`ovn-ad-vpc` DHCP) | <span class="pill pill-iscsi">iSCSI LUN (64 GB)</span> |
| **OPNsense Firewall** | `vms` (`VirtualMachine`) | `Wave 8` | `https://opnsense.lambertlab.us` (`10.10.0.1`) | <span class="pill pill-iscsi">iSCSI LUN (40 GB)</span> |
| **Apache Guacamole** | `guacamole` | `Wave 7` | `https://guacamole.lambertlab.us` | <span class="pill pill-longhorn">Longhorn 6 GiB (PostgreSQL)</span> |
| **SQL Server 2022 (`sql01`)** | `vms` (`StatefulSet`) | `Wave 8` | `sql01.ad.lambertlab.us` (`10.10.0.19`) | <span class="pill pill-iscsi">iSCSI LUN (50 GB)</span> |
| **Power BI Report Server (`pbirs01`)** | `vms` (`VirtualMachine`) | `Wave 8` | `https://pbirs01.ad.lambertlab.us/Reports` (`10.10.0.20`) | <span class="pill pill-iscsi">iSCSI LUN (80 GB)</span> |

---

## 🖥️ Workload Directory

### 1. DC01: Active Directory Domain Controller
**Namespace:** `vms` (`VirtualMachine`) · **OS:** Windows Server 2025 Standard · **Wave:** `Wave 8` · **IP:** `10.10.0.10` (`dc01.ad.lambertlab.us`) · <span class="pill pill-iscsi">iSCSI LUN (80 GB)</span>

Primary Domain Controller providing Active Directory Domain Services (AD DS), DNS, Kerberos authentication, and LDAPS (`:636`).

??? note "Hardware, Storage & Identity Configuration"
    * **Hardware Profile:** 4 vCPU, 8 GiB RAM, host-passthrough CPU topology, **OVMF UEFI Secure Boot** with persistent EFI NVRAM (`longhorn`) and SMM enabled (`q35`).
    * **Storage Backend:** Dedicated 80 GB raw iSCSI block LUN (`iqn.2026-09.us.lambertlab:dc01-disk`) on TerraMaster SAN.
    * Red Hat VirtIO paravirtualized SCSI storage (`viostor`) and network (`NetKVM`) drivers.
    * VirtIO USB tablet device for pixel-perfect VNC mouse coordination.
    * Hosts **Microsoft Entra Connect Sync** with a least-privilege AD connector account, **Password Hash Synchronization (PHS)**, and **Seamless Single Sign-On** to Entra ID.
    * Internal Enterprise CA (`lambertlab-DC01-CA`) providing certificates for domain-joined services.

---

### 2. Windows 11 Enterprise Workstation (`win11`)
**Namespace:** `vms` (`VirtualMachine`) · **OS:** Windows 11 Enterprise LTSC · **Wave:** `Wave 8` · **FQDN:** `win11-01.ad.lambertlab.us` (DHCP on `ovn-ad-vpc`) · <span class="pill pill-iscsi">iSCSI LUN (64 GB)</span>

Domain-joined administrative workstation for centralized infrastructure management, Active Directory administration, and remote engineering (reachable via Guacamole or directly over Tailscale Split DNS RDP on `:3389`).

??? note "Hardware, Attestation & Sysprep Configuration"
    * **Hardware Profile:** 4 vCPU, 8 GiB RAM, host-passthrough CPU topology.
    * **Storage Backend:** Dedicated 64 GB raw iSCSI block LUN (`iqn.2026-09.us.lambertlab:win11-boot`) on TerraMaster SAN.
    * Hardware-enforced OVMF UEFI Secure Boot and persistent virtual TPM 2.0 (`swtpm`) backed by Longhorn storage.
    * Full KVM Hyper-V enlightened hypercall suite (`tlbflush`, `ipi`, `synictimer`, `frequencies`, `relaxed`, `vapic`, `spinlocks`).
    * Automated Sysprep specialization via declarative `unattend.xml` answer file mounted via Kubernetes Secret (`win11-unattend-secret`).
    * Dynamic machine naming (`WIN-*`) and automated domain join via a least-privilege delegated directory join account.

---

### 3. OPNsense Firewall & Routing Gateway
**Namespace:** `vms` (`VirtualMachine`) · **OS:** FreeBSD 14 / OPNsense · **Wave:** `Wave 8` · **Endpoint:** `https://opnsense.lambertlab.us` · <span class="pill pill-iscsi">iSCSI LUN (40 GB)</span>

Virtualized edge perimeter router, NAT gateway, and security firewall for `ovn-ad-vpc`.

??? note "Hardware, Storage & Routing Configuration"
    * **Hardware Profile:** 4 vCPU, 4 GiB RAM.
    * **Storage Backend:** Dedicated 40 GB raw iSCSI block LUN (`iqn.2026-09.us.lambertlab:opnsense-boot`) on TerraMaster SAN; NFS installer mount (`/Volume4/isos-store/opnsense`).
    * Multi-NIC topology: primary Cilium interface for pod masquerade and secondary Multus interface on `ovn-ad-vpc` (`10.10.0.1`) serving as the default gateway.
    * Internal hairpin routing directing `100.64.0.0/10` LAN queries to the Traefik Ingress Service ClusterIP (port 443).
    * Traefik Ingress with custom backend HTTPS `ServersTransport`.

---

### 4. Apache Guacamole Gateway
**Namespace:** `guacamole` · **Wave:** `Wave 7` · **Endpoint:** `https://guacamole.lambertlab.us` · <span class="pill pill-longhorn">Longhorn 6 GiB (PostgreSQL)</span>

Clientless HTML5 remote desktop gateway providing browser-based RDP and SSH access.

??? note "SDN, PKI & Auth Chaining Configuration"
    * Multus CNI secondary interface `net1` attached to `vms/ovn-ad-vpc` via dynamic DHCP allocation for direct wire-speed VM access.
    * `initContainer` automated injection of internal Active Directory Root CA (`lambertlab-DC01-CA`) into Java truststore (`cacerts`) to enable strict LDAPS (`:636`) group lookup and TLS hostname verification.
    * Dual authentication chaining via `EXTENSION_PRIORITY: "*,openid"`, supporting Microsoft Entra ID OIDC SSO while preserving local `guacadmin` emergency recovery.
    * Backend PostgreSQL database running on Longhorn distributed storage with `longhorn-retain` policy.

---

### 5. SQL Server 2022 Database Engine (`sql01`)
**Namespace:** `vms` (`StatefulSet`) · **Image:** `mcr.microsoft.com/mssql/server:2022-latest` · **Wave:** `Wave 8` · **IP:** `10.10.0.19` (`sql01.ad.lambertlab.us`) · <span class="pill pill-iscsi">iSCSI LUN (50 GB)</span>

On-premises SQL Server database engine on Linux hosting the Power BI Report Server catalog (`ReportServer`, `ReportServerTempDB`) and lab reporting datasets.

??? note "Resources, Storage & Credentials"
    * **Resource Profile:** `500m`–`2` CPU, `2 GiB`–`4 GiB` RAM (`MSSQL_MEMORY_LIMIT_MB=3072`).
    * **Storage Backend:** Dedicated 50 GB iSCSI block LUN (`iqn.2026-11.us.lambertlab:sql01-data`) on TerraMaster SAN (`ext4`, `fsGroup: 10001`).
    * **DNS:** Static A + PTR record on `DC01` in `ad.lambertlab.us` and `0.10.10.in-addr.arpa`.
    * SQL Server Agent (`MSSQL_AGENT_ENABLED=true`) enabled for scheduled report refreshes and subscriptions.
    * `sa` credentials synced from HashiCorp Vault (`secret/data/homelab`) via External Secrets Operator (`sql01-auth`).

---

### 6. Power BI Report Server (`pbirs01`)
**Namespace:** `vms` (`VirtualMachine`) · **OS:** Windows Server 2025 Standard · **Wave:** `Wave 8` · **Endpoint:** `https://pbirs01.ad.lambertlab.us/Reports` (`10.10.0.20`) · <span class="pill pill-iscsi">iSCSI LUN (80 GB)</span>

Domain-joined on-premises reporting portal (`OU=Servers`) hosting interactive Power BI (`.pbix`) dashboards and paginated SSRS (`.rdl`) reports backed by `sql01` (accessible over Tailscale Split DNS at `/Reports` and `/ReportServer`).

??? note "Hardware, Storage & Golden Image"
    * **Hardware Profile:** 4 vCPU, 8 GiB RAM, host-passthrough CPU topology (`timezone: America/New_York`).
    * **Storage Backend:** Dedicated 80 GB iSCSI block LUN (`iqn.2026-11.us.lambertlab:pbirs01-boot`) on TerraMaster SAN; unattended `sysprep-disk` (`win2025-unattend-secret`) and `nas-isos-virtio-pvc`.
    * **Published Dashboards:** `Homelab Nodes Overview` (`metrics-system.*`) and `AD Identity and Group Explorer` (`logs-entityanalytics_ad.*`, scoped to custom OUs with searchable group/user slicers and EST timestamps), both sourced from Elasticsearch ES\|QL `/_query?format=json` via a scoped read-only API key stored in Vault with hourly scheduled refresh.
    * Baseline generalized image available at `/Volume4/images/win2025-golden.qcow2`.

---

### 7. ManageEngine Endpoint Central VM (`uems01`)

**Namespace:** `vms` (`VirtualMachine`) · **OS:** Windows Server 2025 · **Wave:** `Wave 8` · **Static IP:** `10.10.0.16` · <span class="pill pill-iscsi">iSCSI LUN (80 GiB)</span>

Dedicated VM for the standard on-premises Endpoint Central installation with bundled PostgreSQL. The planned console is `https://uems01.ad.lambertlab.us:8383` once Windows specialization, AD DNS registration, and Endpoint Central setup are complete.

??? note "Hardware, Storage & First Boot"
    * **Hardware Profile:** 4 vCPU, 8 GiB RAM, and host-passthrough CPU on `workstation` (`America/New_York`).
    * **Network:** KubeVirt `managedTap` on `ovn-ad-vpc`, with MAC `52:54:00:12:34:58`, default gateway `10.10.0.1`, and AD DNS `10.10.0.10`.
    * **Storage Backend:** Dedicated TerraMaster target `iqn.2026-11.us.lambertlab:uems01-boot`, LUN `0`, with a retained PV. The boot disk uses the Windows Server 2025 golden image at `/Volume4/images/win2025-golden.qcow2`.
    * **First Boot:** Uses `win2025-unattend-secret` for Windows specialization and domain join, plus `nas-isos-virtio-pvc` for drivers. Rename the guest to `UEMS01` after specialization and verify the server OU and DNS record before configuring the console.
