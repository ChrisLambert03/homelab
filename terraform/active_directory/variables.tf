variable "ad_svc_terraform_password" {
  description = "Password for svc_terraform service account"
  type        = string
  sensitive   = true
}

variable "ad_svc_guacamole_password" {
  description = "Password for svc_guacamole service account"
  type        = string
  sensitive   = true
}

variable "ad_svc_domainjoin_password" {
  description = "Password for svc_domainjoin service account"
  type        = string
  sensitive   = true
}

variable "ad_svc_elastic_password" {
  description = "Password for svc_elastic service account"
  type        = string
  sensitive   = true
}

variable "ad_user_chais_password" {
  description = "Initial password for chais user account"
  type        = string
  sensitive   = true
}

variable "ad_svc_endpointcentral_password" {
  description = "Password for svc_endpointcentral service account"
  type        = string
  sensitive   = true
}
