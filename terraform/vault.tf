# Fetch all homelab secrets from Vault KV v2
data "vault_kv_secret_v2" "homelab_secrets" {
  mount = "secret"
  name  = "homelab"
}

# Convert Vault secret data to usable locals
locals {
  # Network IPs
  workstation_ip        = tostring(data.vault_kv_secret_v2.homelab_secrets.data["workstation_ip"])
  optiplex9020_ip       = tostring(data.vault_kv_secret_v2.homelab_secrets.data["optiplex9020_ip"])
  lenovo_thinkcentre_ip = tostring(data.vault_kv_secret_v2.homelab_secrets.data["lenovo_thinkcentre_ip"])
  jellyfin_macvlan_ip   = tostring(data.vault_kv_secret_v2.homelab_secrets.data["jellyfin_macvlan_ip"])

  # Authentication
  ssh_user = tostring(data.vault_kv_secret_v2.homelab_secrets.data["ssh_user"])

  # Encryption & Secret Keys

  # homarr_secret_key = tostring(data.vault_kv_secret_v2.homelab_secrets.data["homarr_secret_key"]) Migrated to Kubernetes
  # Migrated to Kubernetes ECK Operator:
  # kibana_secret_key          = tostring(data.vault_kv_secret_v2.homelab_secrets.data["kibana_secret_key"])
  # kibana_system_password     = tostring(data.vault_kv_secret_v2.homelab_secrets.data["kibana_system_password"])
  # elastic_password           = tostring(data.vault_kv_secret_v2.homelab_secrets.data["elastic_password"])
  # fleet_server_service_token = tostring(data.vault_kv_secret_v2.homelab_secrets.data["fleet_server_service_token"])
  ad_svc_terraform_password       = tostring(data.vault_kv_secret_v2.homelab_secrets.data["ad_svc_terraform_password"])
  ad_svc_guacamole_password       = tostring(data.vault_kv_secret_v2.homelab_secrets.data["ad_svc_guacamole_password"])
  ad_svc_domainjoin_password      = tostring(data.vault_kv_secret_v2.homelab_secrets.data["ad_svc_domainjoin_password"])
  ad_svc_elastic_password         = tostring(data.vault_kv_secret_v2.homelab_secrets.data["ad_svc_elastic_password"])
  ad_svc_endpointcentral_password = tostring(data.vault_kv_secret_v2.homelab_secrets.data["ad_svc_endpointcentral_password"])
  ad_user_chais_password          = tostring(data.vault_kv_secret_v2.homelab_secrets.data["ad_user_chais_password"])

  # Configuration
  homlab_domain = tostring(data.vault_kv_secret_v2.homelab_secrets.data["homlab_domain"])

  # Beszel
  beszel_key               = tostring(data.vault_kv_secret_v2.homelab_secrets.data["beszel_key"])
  beszel_token_lenovo      = tostring(data.vault_kv_secret_v2.homelab_secrets.data["beszel_token_lenovo"])
  beszel_token_workstation = tostring(data.vault_kv_secret_v2.homelab_secrets.data["beszel_token_workstation"])
  beszel_token_optiplex    = tostring(data.vault_kv_secret_v2.homelab_secrets.data["beszel_token_optiplex"])

  # Tdarr
  tdarr_auth_key = tostring(data.vault_kv_secret_v2.homelab_secrets.data["tdarr_auth_key"])

  # Cloudflare & Tailscale
  cloudflare_api_token = tostring(data.vault_kv_secret_v2.homelab_secrets.data["tf_cloudflare_api_key"])
  tailscale_api_key    = tostring(data.vault_kv_secret_v2.homelab_secrets.data["tailscale_api_key"])

  # Paths
  jellyfin_config_path = tostring(data.vault_kv_secret_v2.homelab_secrets.data["jellyfin_config_path"])
  jellyfin_cache_path  = tostring(data.vault_kv_secret_v2.homelab_secrets.data["jellyfin_cache_path"])
  blue_drive_path      = tostring(data.vault_kv_secret_v2.homelab_secrets.data["blue_drive_path"])
  black_drive_path     = tostring(data.vault_kv_secret_v2.homelab_secrets.data["black_drive_path"])

}
