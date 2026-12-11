# Homelab Terraform

This directory contains the declarative Terraform configurations used to provision and manage the infrastructure and security layers of the LambertLab ecosystem.

## 🏗️ Architecture & State Backend

- **State Backend**: Terraform state is managed remotely via HashiCorp Cloud Platform (HCP). Refer to `backend.tf` and `terraform.tf` for HCP workspace configurations.
- **Provider Architectures (`providers.tf`)**:
  - **Cloudflare**: Manages DNS records (`cloudflare.tf`) and domain verification for `lambertlab.us`.
  - **Tailscale**: Manages Tailnet ACLs, subnet routing, and exit node configurations (`tailscale.tf`).
  - **HashiCorp Vault**: Configures secrets engines, access policies, and AppRoles (`vault.tf`) for Kubernetes consumption.
  - **Active Directory**: Declaratively manages on-prem Active Directory users, groups, and OUs via WinRM (`active_directory/`).
  - **Docker**: Manages containerized host workloads on standalone nodes (`docker/`).

## 🔒 Variables and Secrets Management

Sensitive variables are strictly excluded from version control. 

- **`variables.tf`**: Declares variables used throughout the configurations.
- **`terraform.tfvars`**: Provides local overrides and is excluded from version control by `.gitignore`.

**Required Environment Variables**

Terraform operations require the following shell environment variables.

```bash
export TF_API_TOKEN="<your-hcp-token>"
export VAULT_TOKEN="<your-vault-root-token>"
export TAILSCALE_TAILNET="lambertlab.us"
```

## 🛠️ Execution Conventions

Local Terraform commands run from the `terraform/` directory.

### Prerequisites
- HCP authentication via `terraform login`.
- Required CLI tools are `terraform` and `tflint`.

### Workflow
```bash
# 1. Initialize the backend and download providers
terraform init

# 2. Validate syntax and structural configuration
terraform validate

# 3. Plan changes to review state drift
terraform plan

# 4. Apply changes (Terraform prompts for 'yes')
terraform apply
```

### Pre-Commit Checks
Terraform changes require formatting and lint checks before commit.

```bash
terraform fmt -check -recursive
tflint --recursive
```
