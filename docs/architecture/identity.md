# Hybrid Identity & Zero-Trust Endpoint Architecture

**LambertLab** implements an enterprise hybrid identity model unifying on-premises **Windows Server 2025 Active Directory (AD DS)** with **Microsoft Entra ID** for cloud SSO, native Kubernetes API RBAC, and automated endpoint security posture.

---

## 🆔 Hybrid Identity Topology

```mermaid
graph TD
    subgraph Cloud["Microsoft Entra ID (Cloud Identity Provider)"]
        EntraUsers["Synced & Cloud Users"]
        EntraGroups["Synced Security Groups"]
        OIDCApps["OIDC SSO Applications<br/>Guacamole / ArgoCD / Vault"]
        BreakGlass["Break-Glass Global Admin<br/>Emergency Cloud Account"]
    end

    subgraph DC01VM["Windows Server 2025 Domain Controller (dc01)"]
        ADDS["Active Directory Domain Services<br/>ad.lambertlab.us"]
        ConnectSync["Microsoft Entra Connect Sync<br/>Least-Privilege AD Connector + Seamless SSO"]
        LDAPS["LDAPS :636 & AD CS Internal PKI"]
        DNS["Active Directory DDNS :53"]
    end

    subgraph IaC["Declarative Identity as Code (Terraform)"]
        TFModule["Terraform AD Module<br/>OUs, Groups, Vault-Backed Service Accounts"]
    end

    TFModule -->|"WinRM Management"| ADDS
    ADDS -->|"Password Hash Sync + Kerberos SSO (TLS)"| ConnectSync
    ConnectSync -->|"Scoped OU Sync"| EntraUsers
    ConnectSync -->|"Scoped RBAC Groups"| EntraGroups
    OIDCApps -->|"Entra ID OIDC SSO + MFA"| EntraUsers
    LDAPS -.->|"In-Cluster LDAPS Auth & Entity Sync"| OIDCApps
```

---

## 🏛️ Directory Design & Architectural Decisions

| Design Element | Implementation | Architectural Rationale |
| :--- | :--- | :--- |
| **Directory Topology** | Separate `ad.lambertlab.us` forest with `lambertlab.us` UPN suffix | Isolates internal AD DNS zones from public apex records while enabling consistent `user@lambertlab.us` cloud/on-prem sign-ins. |
| **Sync Engine Architecture** | **Microsoft Entra Connect Sync** with **Seamless Single Sign-On** | Enables on-premises Kerberos-backed Seamless SSO alongside Password Hash Sync using a dedicated least-privilege AD connector account. |
| **Credential Synchronization** | Salted HMAC-SHA256 Password Hash Sync over TLS 1.3 | Delivers automated cloud password hash synchronization without ever exposing cleartext credentials or requiring exposed on-prem federation endpoints. |
| **Least-Privilege OU Scoping** | Explicit Entra Connect Sync scoping & least-privilege connector permissions | Restricts sync scope to human users and RBAC security groups while granting the AD connector account only minimal directory read and Password Hash Sync permissions. |
| **Identity as Code** | Declarative Terraform (`active_directory` module) + HashiCorp Vault | Version-controls OUs, security groups, users, and integration bind accounts with credentials sourced securely from Vault rather than plaintext HCL. |

---

## 🛡️ Dual-Identity Resilience (Break-Glass Pattern)

To eliminate single points of administrative failure across hybrid cloud and on-premises infrastructure:

1. **Cloud Break-Glass Administrator:** A dedicated, MFA-enforced cloud-only Global Administrator in Microsoft Entra ID preserves full cloud tenant recovery even if the on-premises hypervisor or domain controller is offline.
2. **Unified Hybrid Operator Identity:** Daily engineering workflows synchronize automatically from AD DS to Entra ID, providing one auditable identity across Windows administration, OpenID Connect SSO applications, and the Kubernetes control plane.

---

## 🔐 Native Kubernetes API Entra ID RBAC

Rather than distributing long-lived, static `kubeconfig` client certificates, Kubernetes control-plane authorization binds directly to **Microsoft Entra ID security groups** via OIDC claims:

```mermaid
graph LR
    User["Platform Engineer"] -->|"Member Of"| EntraGroup["Entra ID Security Group<br/>(Cluster Admins)"]
    EntraGroup -->|"OIDC Token Claims"| APIServer["Kubernetes API Server"]
    APIServer -->|"ClusterRoleBinding"| ClusterAdmin["ClusterRole: cluster-admin"]
    ClusterAdmin -->|"Auditable RBAC"| ClusterResources["Cluster Resources & Namespaces"]
```

* **Instant Access Revocation:** Disabling a user or removing group membership in Entra ID immediately revokes API access upon short-lived token expiration.
* **Unified Governance:** Group membership governs on-premises AD privileges, GitOps deployments (ArgoCD), remote gateways (Guacamole), and Kubernetes `cluster-admin` authorization (`kubectl` via `kubelogin` and Headlamp native OIDC) from one source of truth.

---

## 🛡️ Active Directory Group Policy & Endpoint Governance

Rather than modifying `Default Domain Policy`, **LambertLab** follows enterprise GPO hygiene—linking modular Group Policy Objects across separated `Servers` and `Desktops` Organizational Units and scoping policies dynamically through **Terraform-managed AD security groups**:

| Policy Domain | Target Scope | Architectural Outcome |
| :--- | :--- | :--- |
| **Internal PKI Auto-Enrollment (AD CS)** | All Domain-Joined Nodes (`Servers` & `Desktops`) | Automatically issues, renews, and trusts enterprise x509 certificates for internal services (e.g., Power BI Report Server HTTPS) with zero manual cert handling. |
| **Windows LAPS Rotation** | Workstations (`Desktops` OU) | Automatically rotates unique local administrator credentials across endpoints with encrypted directory escrow inside Active Directory. |
| **vTPM-Backed BitLocker Encryption** | Security-Group Targeted Workstations | Enforces full-disk OS encryption bound to persistent KubeVirt vTPM 2.0 chips for unattended boot, paired with automatic AD recovery key escrow. |
| **Zero-Touch EDR & Agent Hardening** | Security-Group Targeted Workstations | Idempotently installs and enrolls endpoints into **Elastic Defend (EDR)** at startup while hardening agent service and filesystem ACLs against local tampering. |
| **Intranet Zone & Entra Seamless SSO** | Workstations (`Desktops` OU) | Maps internal domain suffixes and Microsoft Entra's autologon endpoint to the Local Intranet Zone with automatic Kerberos logon, enabling passwordless browser SSO to internal portals and Entra-gated OIDC apps. |
| **Delegated RDP & Firewall Rules** | Role-Based Server & Admin Groups | Enforces least-privilege Remote Desktop entitlements and scopes host firewall exceptions strictly to designated workloads (e.g., internal BI web portals). |
