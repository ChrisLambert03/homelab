# Cloud-Native Virtualization Architecture (KubeVirt)

**LambertLab** runs full-featured enterprise operating systems—including **Windows Server 2025**, **Windows 11 Enterprise**, **FreeBSD/OPNsense**, and **SQL Server / Power BI**—side-by-side with containers on one declarative Kubernetes control plane using **KubeVirt (`v1.10.0`)** and **CDI (`v1.66.1`)**.

---

## 🏛️ VM Provisioning & Storage Lifecycle

```mermaid
graph TD
    subgraph MasterTemplate["1. Immutable Golden Template"]
        RefVM["Reference Windows Image"] -->|"Sysprep Generalized Seal"| SealedDisk["Compressed QCOW2 Master"]
    end

    subgraph DirectFlashing["2. Direct Line-Rate Flashing"]
        SealedDisk -->|"Direct Block Stream (libiscsi)"| SANLUN[("Target iSCSI SAN LUN<br/>san.lambertlab.us")]
    end

    subgraph KubernetesKubeVirt["3. Declarative KubeVirt Execution"]
        Secret["Unattended Answer Secret<br/>(unattend.xml)"] -->|"Virtual CD-ROM"| KVM["QEMU / KVM Pod Engine"]
        SANLUN -->|"VirtIO SCSI Bus"| KVM
        TPMVol[("Persistent Longhorn Volume")] -->|"vTPM 2.0 & UEFI NVRAM"| KVM
        Multus["Kube-OVN SDN (managedTap)"] -->|"VirtIO Network"| KVM
        KVM --> WinOS["Domain-Joined Guest VM<br/>Automated BitLocker + EDR"]
    end
```

---

## 📦 Virtual Machine Portfolio

| Virtual Machine | Operating System | Sizing | Storage Backend | Primary Engineering Role |
| :--- | :--- | :--- | :--- | :--- |
| **`dc01`** | Windows Server 2025 | 4 vCPU / 8 GiB | 80 GB SAN iSCSI | Primary AD Domain Controller, DNS, AD CS Internal PKI & Entra Connect Sync |
| **`opnsense`** | FreeBSD 14 / OPNsense | 4 vCPU / 4 GiB | 40 GB SAN iSCSI | Virtual Edge Firewall, Unbound Recursive DNS & VLAN Gateway |
| **`win11`** | Windows 11 Enterprise | 4 vCPU / 8 GiB | 64 GB SAN iSCSI | Zero-Touch Domain-Joined Workstation (BitLocker, LAPS, Elastic Defend) |
| **`pbirs01`** | Windows Server 2025 | 4 vCPU / 8 GiB | 80 GB SAN iSCSI | Power BI Report Server (`ad.lambertlab.us`) paired with Multus-attached `sql01` (`StatefulSet`) |
| **`uems01`** | Windows Server 2025 | 4 vCPU / 8 GiB | 80 GiB SAN iSCSI | Dedicated VM for the on-premises ManageEngine Endpoint Central and MDM pilot |

---

## 🔬 Key Hypervisor & SDN Design Decisions

### 1. Windows 11 Hardware Attestation (OVMF Secure Boot & vTPM 2.0)
KubeVirt emulates modern enterprise hardware security requirements natively in Kubernetes:

* **UEFI Secure Boot & NVRAM Persistence:** Boots guests via OVMF firmware with persistent EFI state across restarts.
* **Persistent vTPM 2.0:** Emulates a hardware TPM chip backed by Longhorn distributed storage so **BitLocker encryption keys and Secure Boot measurements survive pod rescheduling and upgrades**.

### 2. Paravirtualized Performance & Clock Stability
Windows workloads run with full **KVM synthetic Hyper-V enlightenments** (`vpindex`, `ipi`, `tlbflush`, `frequencies`, `spinlocks`, `synictimer` direct mode) and local-timezone invariant clocks—preventing multi-vCPU context-switch contention, timer drift, and watchdog timeouts under heavy cluster load, while `terminationGracePeriodSeconds: 300` ensures clean AD (`NTDS.dit`) and database flushes on shutdown.

* **VirtIO Input Lifecycle (`usb` → `virtio`):** Fresh Windows ISO installations require `bus: usb` tablet input because Windows Setup only includes inbox USB HID drivers. Once `virtio-win-guest-tools.exe` (`vioinput.inf`) is installed—or when deploying clones from a sealed Golden Image—switching `inputs` to `bus: virtio` eliminates QEMU's continuous virtual USB controller polling overhead during idle operation.

### 3. Zero-Touch Sysprep Specialization
Golden templates are sealed with Microsoft Sysprep and specialized automatically on first boot from a Kubernetes Secret delivering dynamic hostname assignment and delegated domain join to `ad.lambertlab.us`, without embedding static machine state into git.

### 4. Partition-Resilient Scheduling & SDN Attachment
* **Extended Node Tolerations & Controlled Restarts:** Because SAN-backed VMs use `ReadWriteOnce` block storage, guests declare indefinite `NoExecute` tolerations for `unreachable`/`not-ready` node taints (no `tolerationSeconds` cap) and `RerunOnFailure` lifecycle strategies—preventing evictions during transient network partitions while respecting graceful guest shutdowns.
* **`managedTap` Kube-OVN Integration:** Uses KubeVirt's `managedTap` binding instead of standard pod bridges so Kube-OVN's OVN controller delivers native DHCP leases, gateway routes (`10.10.0.1`), and Active Directory DNS (`10.10.0.10`) directly over Geneve tunnels.
  * *Why `tap`?* Unlike **`tun`** interfaces (which carry Layer-3 IP packets for VPNs like WireGuard), a Linux **`tap`** device emulates a Layer-2 Ethernet cable—passing raw MAC frames, ARP, and DHCP broadcasts directly to the VM's `virtio-net` NIC. `managedTap` lets Kube-OVN create and wire that `tap` device directly into Open vSwitch without an intermediate pod bridge intercepting DHCP.
