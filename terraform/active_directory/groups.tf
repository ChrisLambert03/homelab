# ==============================================================================
# SECURITY GROUPS
# ==============================================================================

# Core directory administrative groups (Domain Admins) are managed natively
# within Active Directory to protect built-in administrative accounts.

resource "ad_group" "opnsense_admins" {
  name             = "OPNsense-Admins"
  sam_account_name = "OPNsense-Admins"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "OPNsense Firewall Administrators"
}

resource "ad_group_membership" "opnsense_admins" {
  group_id = ad_group.opnsense_admins.id
  group_members = [
    ad_user.chris.id
  ]
}

resource "ad_group" "guacamole_admins" {
  name             = "Guacamole-Admins"
  sam_account_name = "Guacamole-Admins"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Apache Guacamole Gateway Administrators"
}

resource "ad_group_membership" "guacamole_admins" {
  group_id = ad_group.guacamole_admins.id
  group_members = [
    ad_user.chris.id
  ]
}

resource "ad_group" "gpo_remote_desktop_users" {
  name             = "GPO-Remote-Desktop-Users"
  sam_account_name = "GPO-Remote-Desktop-Users"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for Workstation Remote Desktop access via Group Policy"
}

resource "ad_group_membership" "gpo_remote_desktop_users" {
  group_id = ad_group.gpo_remote_desktop_users.id
  group_members = [
    ad_user.chris.id
  ]
}

resource "ad_group" "gpo_pbirs_servers" {
  name             = "GPO-PBIRS-Servers"
  sam_account_name = "GPO-PBIRS-Servers"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for Power BI Report Server HTTP/HTTPS firewall GPO targeting"
}

resource "ad_group" "gpo_uems_servers" {
  name             = "GPO-UEMS-Servers"
  sam_account_name = "GPO-UEMS-Servers"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for ManageEngine Endpoint Central firewall GPO targeting"
}

resource "ad_group" "gpo_bitlocker_workstations" {
  name             = "GPO-BitLocker-Workstations"
  sam_account_name = "GPO-BitLocker-Workstations"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for BitLocker AD backup GPO targeting on workstations"
}

resource "ad_group" "gpo_elastic_agent_workstations" {
  name             = "GPO-Elastic-Agent-Workstations"
  sam_account_name = "GPO-Elastic-Agent-Workstations"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for Elastic Agent enrollment and hardening GPO targeting on workstations"
}

resource "ad_group" "gpo_uems_agent_workstations" {
  name             = "GPO-UEMS-Agent-Workstations"
  sam_account_name = "GPO-UEMS-Agent-Workstations"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for ManageEngine Endpoint Central agent enrollment GPO targeting on workstations"
}

resource "ad_group" "gpo_workstation_security_policy" {
  name             = "GPO-Workstation-Security-Policy"
  sam_account_name = "GPO-Workstation-Security-Policy"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for workstation account, UAC, logon, and protocol security GPO targeting"
}

resource "ad_group" "gpo_workstation_audit_logging" {
  name             = "GPO-Workstation-Audit-Logging"
  sam_account_name = "GPO-Workstation-Audit-Logging"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Security group for workstation PowerShell script block and security audit logging GPO targeting"
}

resource "ad_group" "jellyfin_admins" {
  name             = "Jellyfin-Admins"
  sam_account_name = "Jellyfin-Admins"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Jellyfin Media Server Administrators"
}

resource "ad_group_membership" "jellyfin_admins" {
  group_id = ad_group.jellyfin_admins.id
  group_members = [
    ad_user.chris.id
  ]
}

resource "ad_group" "jellyfin_users" {
  name             = "Jellyfin-Users"
  sam_account_name = "Jellyfin-Users"
  scope            = "global"
  category         = "security"
  container        = ad_ou.groups.dn
  description      = "Jellyfin Media Server Standard Users"
}

resource "ad_group_membership" "jellyfin_users" {
  group_id = ad_group.jellyfin_users.id
  group_members = [
    ad_user.chais.id
  ]
}


