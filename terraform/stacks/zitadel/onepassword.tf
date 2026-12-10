terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.3.1"
    }
  }
}

variable "onepassword_vault" {
  type = string
}

variable "onepassword_service_account_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

provider "onepassword" {
  service_account_token = var.onepassword_service_account_token
}

variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "akvorado-client-id" = { type = "STRING", value = module.zitadel.akvorado_oidc_client_id }
        "akvorado-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.akvorado_oidc_client_secret, null), lookup(var.oidc_client_secrets, "akvorado-client-secret", "")) }
        "agr-client-id" = { type = "STRING", value = module.zitadel.agr_oidc_client_id }
        "agr-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.agr_oidc_client_secret, null), lookup(var.oidc_client_secrets, "agr-client-secret", "")) }
        "agr-learning-admin-identities" = { type = "STRING", value = module.zitadel.agr_learning_admin_identity }
        "argocd-cli-client-id" = { type = "STRING", value = module.zitadel.argocd_cli_client_id }
        "argo-workflows-client-id" = { type = "STRING", value = module.zitadel.argo_workflows_oidc_client_id }
        "argo-workflows-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.argo_workflows_oidc_client_secret, null), lookup(var.oidc_client_secrets, "argo-workflows-client-secret", "")) }
        "beast-client-id" = { type = "STRING", value = module.zitadel.beast_oidc_client_id }
        "beast-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.beast_oidc_client_secret, null), lookup(var.oidc_client_secrets, "beast-client-secret", "")) }
        "coder-client-id" = { type = "STRING", value = module.zitadel.coder_oidc_client_id }
        "coder-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.coder_oidc_client_secret, null), lookup(var.oidc_client_secrets, "coder-client-secret", "")) }
        "dependency-track-client-id" = { type = "STRING", value = module.zitadel.dependency_track_oidc_client_id }
        "dependency-track-oidc-group" = { type = "STRING", value = module.zitadel.dependency_track_oidc_group }
        "hubble-client-id" = { type = "STRING", value = module.zitadel.hubble_oidc_client_id }
        "hubble-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.hubble_oidc_client_secret, null), lookup(var.oidc_client_secrets, "hubble-client-secret", "")) }
        "horse-client-id" = { type = "STRING", value = module.zitadel.horse_oidc_client_id }
        "horse-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.horse_oidc_client_secret, null), lookup(var.oidc_client_secrets, "horse-client-secret", "")) }
        "ipu-client-id" = { type = "STRING", value = module.zitadel.ipu_oauth2_proxy_client_id }
        "ipu-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.ipu_oauth2_proxy_client_secret, null), lookup(var.oidc_client_secrets, "ipu-client-secret", "")) }
        "longhorn-client-id" = { type = "STRING", value = module.zitadel.longhorn_oidc_client_id }
        "longhorn-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.longhorn_oidc_client_secret, null), lookup(var.oidc_client_secrets, "longhorn-client-secret", "")) }
        "webtop-client-id" = { type = "STRING", value = module.zitadel.webtop_oidc_client_id }
        "webtop-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.webtop_oidc_client_secret, null), lookup(var.oidc_client_secrets, "webtop-client-secret", "")) }
        "netbox-oidc-client-id" = { type = "STRING", value = module.zitadel.netbox_oidc_client_id }
        "netbox-oidc-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.netbox_oidc_client_secret, null), lookup(var.oidc_client_secrets, "netbox-oidc-client-secret", "")) }
        "oekaki-client-id" = { type = "STRING", value = module.zitadel.oekaki_oidc_client_id }
        "oekaki-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.oekaki_oidc_client_secret, null), lookup(var.oidc_client_secrets, "oekaki-client-secret", "")) }
        "opencost-client-id" = { type = "STRING", value = module.zitadel.opencost_oidc_client_id }
        "opencost-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.opencost_oidc_client_secret, null), lookup(var.oidc_client_secrets, "opencost-client-secret", "")) }
        "picca-client-id" = { type = "STRING", value = module.zitadel.picca_oidc_client_id }
        "picca-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.picca_oidc_client_secret, null), lookup(var.oidc_client_secrets, "picca-client-secret", "")) }
        "picca-dev-client-id" = { type = "STRING", value = module.zitadel.picca_dev_oidc_client_id }
        "picca-dev-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.picca_dev_oidc_client_secret, null), lookup(var.oidc_client_secrets, "picca-dev-client-secret", "")) }
        "penpot-client-id" = { type = "STRING", value = module.zitadel.penpot_oidc_client_id }
        "penpot-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.penpot_oidc_client_secret, null), lookup(var.oidc_client_secrets, "penpot-client-secret", "")) }
        "penpot-oidc-required-role" = { type = "STRING", value = "${module.zitadel.penpot_project_id}:penpot-user" }
        "radar-client-id" = { type = "STRING", value = module.zitadel.radar_oidc_client_id }
        "radar-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.radar_oidc_client_secret, null), lookup(var.oidc_client_secrets, "radar-client-secret", "")) }
        "shumoku-client-id" = { type = "STRING", value = module.zitadel.shumoku_oidc_client_id }
        "shumoku-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.shumoku_oidc_client_secret, null), lookup(var.oidc_client_secrets, "shumoku-client-secret", "")) }
        "netbird-client-id" = { type = "STRING", value = module.zitadel.netbird_oidc_client_id }
        "netbird-client-secret" = { type = "CONCEALED", value = coalesce(try(module.zitadel.netbird_oidc_client_secret, null), lookup(var.oidc_client_secrets, "netbird-client-secret", "")) }
      }
    }
  }
}
