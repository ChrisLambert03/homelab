# Homelab Ansible

This directory contains the Ansible playbooks, roles, and inventory configurations used to bootstrap, harden, and maintain the physical nodes and infrastructure base of the homelab.

## 🏗️ Architecture & Inventory

- **Inventory (`homelab-nodes`)**: Defines the physical nodes in the cluster. Nodes are logically grouped by role (e.g., `control_planes`, `workers`, `gpu_nodes`) to target playbooks accurately.
- **`ansible.cfg`**: Configures default execution behaviors, roles path, host key checking, and inventory source.

## 🔒 Vault & Secrets Integration

Playbooks that access certificates or API tokens require an authenticated local environment or the applicable Vault decryption passwords.

When `ansible-vault` is used, the environment references a `.vault_pass` file stored in a secure location.

## 🚀 Playbooks & Bootstrapping Order

Bare-metal provisioning generally follows the order below to satisfy playbook dependencies.

### 1. Base Node Configuration
- **`tools.yml`**: Installs essential system utilities (curl, vim, htop, etc.).
- **`fix-node-networking.yml` / `fix-e1000e-driver.yml`**: Handles specific host network card quirks or driver bugs (e.g., Intel NIC dropouts).

### 2. Storage & Virtualization Prerequisites
- **`longhorn-reqs.yml`**: Prepares nodes for Longhorn CSI (configures `multipathd` to ignore Longhorn virtual devices).
- **`configure-iscsi.yml`**: Sets up iSCSI initiators (`iscsid`) with custom timeouts to connect safely to the TerraMaster NAS block targets. 

### 3. Container Runtimes & PKI
- **`generate-certs.yml` / `deploy-certs.yml`**: Automates PKI generation and distribution for node-level TLS services.
- **`configure-docker.yml` / `configure-docker-tls-gelf.yml`**: Configures Docker daemons across nodes, opens TCP 2376 with TLS, and enforces centralized GELF logging to Logstash.
- **`restart-docker.yml`**: Safely restarts daemons after configuration changes.

### 4. Routine Maintenance
- **`harden-k8s-nodes.yml`**: Baseline host/node-level file hardening (`0600 root:root`) across all cluster nodes (`all:!lenovo`), aligned with Center for Internet Security (CIS) Kubernetes Benchmark and Trivy Aqua Vulnerability Database (AVD) checks for PKI files, kubelet `config.yaml`, `10-kubeadm.conf`, kubeconfigs, static pod manifests, and CNI configs.
- **`update.yml`**: Triggers `apt update && apt upgrade` across the fleet.
- **`prune-crictl-images.yml`**: Prunes unused `containerd` images via `crictl rmi --prune` across all Kubernetes cluster nodes (`all:!lenovo`) and reports before/after root disk usage.

## 🛠️ Execution Conventions

### Prerequisites
The playbooks require the Ansible Galaxy collections listed in `requirements.yml`.

```bash
ansible-galaxy collection install -r requirements.yml
```

### Running Playbooks
The playbook examples run from the `ansible/` directory.

```bash
# Run updates across the entire inventory
ansible-playbook -i homelab-nodes update.yml

# Target a specific playbook against a specific node (e.g., workstation)
ansible-playbook -i homelab-nodes configure-docker.yml --limit workstation
```

### Linting
The pre-commit check validates YAML syntax and Ansible structure.

```bash
ansible-lint .
```
