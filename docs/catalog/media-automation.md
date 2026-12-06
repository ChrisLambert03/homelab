# Service Catalog: Media & Automation

This section documents the automated media indexing, hardware-accelerated transcoding pipelines, streaming platforms, and dedicated game servers operating within the **LambertLab** ecosystem.

---

## 📊 Quick Reference Matrix

| Service | Namespace / Host | Sync Wave | Endpoint | Storage |
| :--- | :--- | :--- | :--- | :--- |
| **Jellyfin** | `media` | `Wave 8` | `https://jellyfin.lambertlab.us` | <span class="pill pill-nvme">Host NVMe (15Gi)</span> <span class="pill pill-nfs">Bulk NFS</span> |
| **Sonarr** | `media` | `Wave 8` | `https://sonarr.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (20 GB)</span> <span class="pill pill-nfs">Bulk NFS</span> |
| **Radarr** | `media` | `Wave 8` | `https://radarr.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (20 GB)</span> <span class="pill pill-nfs">Bulk NFS</span> |
| **Prowlarr** | `media` | `Wave 8` | `https://prowlarr.lambertlab.us` | <span class="pill pill-iscsi">iSCSI LUN (2 GB)</span> |
| **Tdarr** | `workstation` (Docker) | Standalone | `https://tdarr.lambertlab.us` | <span class="pill pill-nfs">14TB TerraMaster NFS</span> |
| **Palworld Server** | `gaming` (`opti74`) | `Wave 8` | `10.0.0.205:8211` | <span class="pill pill-longhorn">Longhorn 1-Replica (25Gi)</span> |

---

## 🎬 Workload Directory

### 1. Jellyfin Media Server
**Namespace:** `media` · **Sync Wave:** `Wave 8` · **Endpoint:** `https://jellyfin.lambertlab.us` · <span class="pill pill-nvme">Host NVMe (15Gi)</span> <span class="pill pill-nfs">Bulk NFS</span>

Privacy-focused, open-source media streaming server with GPU-accelerated 4K HDR transcoding.

??? note "Storage, Hardware & Configuration"
    * **Storage Backend:** Persistent config and transcode cache on host NVMe (`/home/chris/services/k3s-jellyfin/config` on `workstation`, 15Gi `hostPath`); media libraries mounted via `ReadWriteMany` (RWX) NFS from the TerraMaster NAS 14TB pool (`/Volume1/data`).
    * **Hardware Acceleration:**
      * Scheduled with node affinity targeting `workstation`.
      * Passes through the **NVIDIA RTX A4500 (20 GB VRAM)** via `nvidia.com/gpu: 1` resource requests.
      * Enables zero-overhead NVENC (hardware encoding) and NVDEC (hardware decoding) across 4K HDR HEVC/H.265 streams with tone-mapping.

---

### 2. Sonarr
**Namespace:** `media` · **Sync Wave:** `Wave 8` · **Endpoint:** `https://sonarr.lambertlab.us` · <span class="pill pill-iscsi">iSCSI LUN (20 GB)</span> <span class="pill pill-nfs">Bulk NFS</span>

Automated TV series collection manager and download scheduler.

??? note "Storage & Configuration"
    * **Storage Backend:** Dedicated 20 GB raw iSCSI block LUN (`iqn.2026-06.us.lambertlab:sonarr-config` on TerraMaster SAN) for application database and settings; `ReadWriteMany` NFS mount (`/Volume1/data`) for media library organization.
    * **Key Configuration:**
      * Reconciles television series monitoring, season upgrades, and file renaming.
      * Integrates with Prowlarr for upstream indexer coordination.

---

### 3. Radarr
**Namespace:** `media` · **Sync Wave:** `Wave 8` · **Endpoint:** `https://radarr.lambertlab.us` · <span class="pill pill-iscsi">iSCSI LUN (20 GB)</span> <span class="pill pill-nfs">Bulk NFS</span>

Automated movie collection manager and quality profile scheduler.

??? note "Storage & Configuration"
    * **Storage Backend:** Dedicated 20 GB raw iSCSI block LUN (`iqn.2026-06.us.lambertlab:radarr-config` on TerraMaster SAN) for movie database and configurations; `ReadWriteMany` NFS mount (`/Volume1/data`) for media library management.
    * **Key Configuration:**
      * Tracks release dates, monitors wanted films, and orchestrates automatic quality upgrades.
      * Configured with custom quality definitions and format scoring for optimal video/audio codec matching.
      * Shared NFS volume claims with Sonarr and Jellyfin for unified library management.

---

### 4. Prowlarr
**Namespace:** `media` · **Sync Wave:** `Wave 8` · **Endpoint:** `https://prowlarr.lambertlab.us` · <span class="pill pill-iscsi">iSCSI LUN (2 GB)</span>

Centralized indexer proxy integrating Usenet and BitTorrent feeds.

??? note "Storage & Configuration"
    * **Storage Backend:** Dedicated 2 GB raw iSCSI block LUN (`iqn.2026-06.us.lambertlab:prowlarr-config` on TerraMaster SAN) for indexer SQLite database and configurations.
    * **Key Configuration:**
      * Manages and tests upstream tracker connections and rate limits.
      * Synchronizes indexers automatically across both Sonarr and Radarr via in-cluster API endpoints, eliminating redundant manual configuration.

---

### 5. Tdarr Transcoding Node
**Host:** `workstation` (Docker via Terraform `docker/workstation/app-tdarr.tf`) · **Sync Wave:** Standalone · **Endpoint:** `https://tdarr.lambertlab.us` · <span class="pill pill-nfs">14TB TerraMaster NFS</span>

Distributed, automated media library transcoder and audio/video standardization pipeline.

??? note "Hardware & Configuration"
    * Mounts the host NVIDIA GPU device (`/dev/dri` and NVIDIA runtime) for batch transcoding video libraries to space-efficient AV1 or HEVC formats.
    * Directly accesses the high-throughput 14TB TerraMaster NFS pool for line-rate read/write processing.
    * Runs as a containerized worker communicating with the central Tdarr server coordinator.

---

### 6. Palworld Dedicated Game Server
**Namespace:** `gaming` (`AppProject: gaming`) · **Sync Wave:** `Wave 8` · **LoadBalancer VIP:** `10.0.0.205` (`opti74`) · <span class="pill pill-longhorn">Longhorn 1-Replica (25Gi)</span>

Dedicated multi-player game server pinned to `opti74` with Cilium L2 VIP exposure (`8211/UDP`, `25575/TCP`, `8212/TCP`).

??? note "Scheduling, Storage & Network Isolation"
    * Pod pinned to `opti74` via `nodeSelector: kubernetes.io/hostname: opti74` to isolate gaming memory consumption from core manager workloads.
    * Backed by a single-replica retained Longhorn PVC (`palworld-pvc` via `longhorn-1-replica`) so player progression survives cluster sync waves without multi-node replica storage overhead.
    * Configured with memory limits (`limits.memory: 10Gi`) and auto-restart policies to manage game server memory leaks.
    * **Network Isolation:** Secured under `gaming-default-deny` NetworkPolicy, explicitly permitting `8211/UDP`, `25575/TCP`, and `8212/TCP` from `0.0.0.0/0` directly to the LoadBalancer VIP while keeping pod-to-pod ingress strictly bounded.
