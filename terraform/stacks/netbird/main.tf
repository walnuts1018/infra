module "netbird" {
  source                = "../../modules/netbird"
  management_token      = var.netbird_management_token
  zitadel_client_id     = var.netbird_oidc_client_id
  zitadel_client_secret = var.netbird_oidc_client_secret
}

output "netbird_vyos_router_setup_key" {
  value     = module.netbird.vyos_router_setup_key
  sensitive = true
}

variable "netbird_management_token" {
  type = string
  sensitive = true
  ephemeral = true
}

variable "netbird_oidc_client_id" {
  type = string
}

variable "netbird_oidc_client_secret" {
  type = string
  sensitive = true
}
