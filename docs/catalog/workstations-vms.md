# Service Catalog: Virtual Machines & Identity

This section documents the virtual machines, edge routing firewalls, and remote access gateways operating under **KubeVirt** and Kubernetes.

---

## 🖥️ Workload Directory

### 1. DC01: Active Directory Domain Controller
* **Namespace:** `vms` (KubeVirt `VirtualMachine`)
* **Operating System:** Windows Server 2025 Standard
* **Sync Wave:** `Wave 8`
* **Internal IP:** `10.10.0.10` (Static on `ovn-ad-vpc` via Kube-OVN IPAM)
* **FQDN:** `dc01.ad.lambertlab.us`
* **Hardware Profile:** 4 vCPU, 8 GiB RAM, host-passthrough CPU topology.
* **Storage Backend:** Dedicated 80 GB raw iSCSI block LUN (`iqn.2026-09.us.lambertlab:dc01-disk`) on TerraMaster SAN.
* **Architectural Role:** Primary Domain Controller providing Active Directory Domain Services (AD DS), DNS, Kerberos authentication, and LDAPS (Port 636).
* **Key Configuration:**
  * Red Hat VirtIO paravirtualized SCSI storage (`viostor`) and network (`NetKVM`) drivers.
  * VirtIO USB tablet device for pixel-perfect VNC mouse coordination.
  * Hosts **Microsoft Entra Connect Sync** (`2.6.92.0`) with a least-privilege AD connector service account (`AdSyncConfig.psm1`), **Password Hash Synchronization (PHS)**, and **Seamless Single Sign-On** (`AZUREADSSOACC`) to Entra ID.
  * Internal Enterprise CA (`lambertlab-DC01-CA`) providing certificates for domain-joined services.

---

### 2. Windows 11 Enterprise Workstation (`win11`)
* **Namespace:** `vms` (KubeVirt `VirtualMachine`)
* **Operating System:** Windows 11 Enterprise LTSC
* **Sync Wave:** `Wave 8`
* **Internal IP:** Dynamic DHCP via Kube-OVN IPAM (e.g. active lease `10.10.0.11`)
* **FQDN:** `win11.ad.lambertlab.us`
* **Hardware Profile:** 4 vCPU, 8 GiB RAM, host-passthrough CPU topology.
* **Storage Backend:** Dedicated 64 GB raw iSCSI block LUN (`iqn.2026-09.us.lambertlab:win11-boot`) on TerraMaster SAN.
* **Architectural Role:** Domain-joined administrative workstation for centralized infrastructure management, Active Directory administration, and remote engineering.
* **Key Configuration:**
  * Hardware-enforced OVMF UEFI Secure Boot and persistent virtual TPM 2.0 (`swtpm`) backed by Longhorn storage.
  * Full KVM Hyper-V enlightened hypercall suite (`tlbflush`, `ipi`, `synictimer`, `frequencies`, `relaxed`, `vapic`, `spinlocks`).
  * Automated Sysprep specialization via declarative `unattend.xml` answer file mounted via Kubernetes Secret (`win11-unattend-secret`).
  * Dynamic machine naming (`WIN-*`) and automated domain join via a least-privilege delegated directory join account.

---

### 3. OPNsense Firewall & Routing Gateway
* **Namespace:** `vms` (KubeVirt `VirtualMachine`)
* **Operating System:** FreeBSD 14 / OPNsense
* **Sync Wave:** `Wave 8`
* **Ingress Endpoint:** `https://opnsense.lambertlab.us`
* **Hardware Profile:** 4 vCPU, 4 GiB RAM.
* **Storage Backend:** Dedicated 40 GB raw iSCSI block LUN (`iqn.2026-09.us.lambertlab:opnsense-boot`) on TerraMaster SAN; NFS installer mount (`/Volume4/isos-store/opnsense`).
* **Architectural Role:** Virtualized edge perimeter router, NAT gateway, and security firewall.
* **Key Configuration:**
  * Multi-NIC topology: primary Cilium interface for pod masquerade and secondary Multus interface on `ovn-ad-vpc` (`10.10.0.1`) serving as the default gateway.
  * Internal hairpin routing directing `100.64.0.0/10` LAN queries to the Traefik Ingress Service ClusterIP (port 443).
  * Traefik Ingress with custom backend HTTPS serverstransport.

---

### 4. KubeVirt Manager Web UI
* **Namespace:** `kubevirt-manager`
* **Sync Wave:** `Wave 7`
* **Ingress Endpoint:** `https://kubevirt-manager.lambertlab.us`
* **Architectural Role:** Intuitive, web-based management graphical interface for KubeVirt virtual machines, disks, and network attachments.
* **Key Configuration:**
  * Traefik zero-buffering middleware (`traefik.ingress.kubernetes.io/buffering: maxrequestbodybytes: 0`) enabling low-latency WebSocket streaming for NoVNC and serial VM consoles.
  * Kubernetes `FlowSchema` configuration prioritizing API server requests from KubeVirt Manager to eliminate console throttling during heavy cluster load.

---

### 5. Apache Guacamole Gateway
* **Namespace:** `guacamole`
* **Sync Wave:** `Wave 7`
* **Ingress Endpoint:** `https://guacamole.lambertlab.us`
* **Architectural Role:** Clientless HTML5 remote desktop gateway providing browser-based RDP and SSH access.
* **Key Configuration:**
  * Multus CNI secondary interface `net1` attached to `vms/ovn-ad-vpc` via dynamic DHCP allocation for direct wire-speed VM access.
  * InitContainer automated injection of internal Active Directory Root CA into Java truststore (`cacerts`).
  * Dual authentication chaining via `EXTENSION_PRIORITY: "*,openid"`, supporting Microsoft Entra ID OIDC SSO while preserving local `guacadmin` emergency recovery.
  * Backend PostgreSQL database running on Longhorn distributed storage with `longhorn-retain` policy.
  * `guacd` resource limit (`cpu: 2000m`) preventing thread pool exhaustion on 32-thread Xeon compute nodes.

---

### 6. SQL Server 2022 Database Engine (`sql01`)
* **Namespace:** `vms` (Kubernetes `StatefulSet`)
* **Container Image:** `mcr.microsoft.com/mssql/server:2022-latest` (Developer Edition)
* **Sync Wave:** `Wave 8`
* **Internal IP:** `10.10.0.19` (Static on `ovn-ad-vpc` via Multus `net1`)
* **FQDN:** `sql01.ad.lambertlab.us` (Static A + PTR record on `DC01` in `ad.lambertlab.us` and `0.10.10.in-addr.arpa`)
* **Resource Profile:** `500m`–`2` CPU, `2 GiB`–`4 GiB` RAM (`MSSQL_MEMORY_LIMIT_MB=3072`).
* **Storage Backend:** Dedicated 50 GB iSCSI block LUN (`iqn.2026-11.us.lambertlab:sql01-data`) on TerraMaster SAN (`ext4`, `fsGroup: 10001`).
* **Architectural Role:** On-premises SQL Server database engine on Linux hosting the Power BI Report Server catalog (`ReportServer`, `ReportServerTempDB`) and lab reporting datasets.
* **Key Configuration:**
  * SQL Server Agent (`MSSQL_AGENT_ENABLED=true`) enabled for scheduled report refreshes and subscriptions.
  * `sa` credentials synced from HashiCorp Vault (`secret/data/homelab`) via External Secrets Operator (`sql01-auth`).

---

### 7. Power BI Report Server (`pbirs01`)
* **Namespace:** `vms` (KubeVirt `VirtualMachine`)
* **Operating System:** Windows Server 2025 Standard
* **Sync Wave:** `Wave 8`
* **Internal IP:** `10.10.0.20` (Static on `ovn-ad-vpc` via Kube-OVN IPAM)
* **FQDN:** `pbirs01.ad.lambertlab.us`
* **Hardware Profile:** 4 vCPU, 8 GiB RAM, host-passthrough CPU topology (`timezone: America/New_York`).
* **Storage Backend:** Dedicated 80 GB iSCSI block LUN (`iqn.2026-11.us.lambertlab:pbirs01-boot`) on TerraMaster SAN; zero-touch `sysprep-disk` (`win2025-unattend-secret`) and `nas-isos-virtio-pvc`.
* **Architectural Role:** Domain-joined on-premises reporting portal (`OU=Servers`) hosting interactive Power BI (`.pbix`) dashboards and paginated SSRS (`.rdl`) reports backed by `sql01`. Baseline generalized image captured to `/Volume4/isos-store/win2025-golden.qcow2`.
