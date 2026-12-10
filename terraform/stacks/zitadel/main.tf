module "zitadel" {
  source                   = "../../modules/zitadel"
  jwt_profile_json         = var.zitadel_jwt_profile_json
  google_idp_client_secret = var.zitadel_google_idp_client_secret
  # github_idp_client_secret = var.zitadel_github_idp_client_secret
}

import {
  to = module.zitadel.zitadel_instance_features.default
  id = "instance"
}

output "netbird_oidc_client_id" {
  value       = module.zitadel.netbird_oidc_client_id
  description = "Client ID for NetBird's ZITADEL identity-provider connector"
}

output "netbird_oidc_client_secret" {
  value       = module.zitadel.netbird_oidc_client_secret
  sensitive   = true
  description = "Client secret for NetBird's ZITADEL identity-provider connector"
}

output "stalwart_oidc_client_id" {
  value       = nonsensitive(module.zitadel.stalwart_oidc_client_id) // client_idは公開しても問題ない
  description = "Client ID for Stalwart's ZITADEL OpenID Connect directory"
}

output "shumoku_oidc_client_id" {
  value       = nonsensitive(module.zitadel.shumoku_oidc_client_id)
  description = "Client ID for Shumoku's Envoy Gateway OIDC policy"
}

output "shumoku_oidc_client_secret" {
  value       = module.zitadel.shumoku_oidc_client_secret
  sensitive   = true
  description = "Store this in 1Password item shumoku as client_secret"
}

output "radar_oidc_client_id" {
  value       = nonsensitive(module.zitadel.radar_oidc_client_id)
  description = "Client ID for Radar's ZITADEL OIDC login"
}

output "radar_oidc_client_secret" {
  value       = module.zitadel.radar_oidc_client_secret
  sensitive   = true
  description = "OIDC client secret for Radar"
}

output "coder_oidc_client_id" {
  value       = module.zitadel.coder_oidc_client_id
  description = "OIDC client ID for Coder"
}

output "coder_oidc_client_secret" {
  value       = module.zitadel.coder_oidc_client_secret
  sensitive   = true
  description = "OIDC client secret for Coder"
}

output "kubernetes_oidc_project_id" {
  value       = module.zitadel.kubernetes_oidc_project_id
  description = "ZITADEL project ID used as the OIDC audience by kube-oidc-proxy"
}

output "kubernetes_oidc_cli_client_id" {
  value       = module.zitadel.kubernetes_oidc_cli_client_id
  description = "Public OIDC client ID for Kubernetes CLI device authorization"
}

output "penpot_oidc_client_id" {
  value       = module.zitadel.penpot_oidc_client_id
  description = "Client ID for Penpot's ZITADEL OIDC application"
}

output "penpot_oidc_client_secret" {
  value       = module.zitadel.penpot_oidc_client_secret
  sensitive   = true
  description = "Client secret for Penpot's ZITADEL OIDC application"
}

output "penpot_project_id" {
  value       = module.zitadel.penpot_project_id
  description = "ZITADEL project ID used by Penpot role restriction"
}

output "agr_oidc_client_id" {
  value       = module.zitadel.agr_oidc_client_id
  description = "Client ID for agr's Envoy Gateway OIDC policy"
}

output "agr_oidc_client_secret" {
  value       = module.zitadel.agr_oidc_client_secret
  sensitive   = true
  description = "OIDC client secret for agr"
}

variable "zitadel_jwt_profile_json" {
  type = string
  sensitive = true
  ephemeral = true
}

variable "zitadel_google_idp_client_secret" {
  type = string
  sensitive = true
}
