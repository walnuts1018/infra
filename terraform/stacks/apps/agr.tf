resource "onepassword_item" "agr_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-agr"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "agr-client-id"                 = { type = "STRING", value = local.agr_oidc_client_id }
        "agr-client-secret"             = { type = "CONCEALED", value = coalesce(try(local.agr_oidc_client_secret, null), lookup(var.oidc_client_secrets, "agr-client-secret", null), lookup(local.existing_oidc_client_secrets, "agr-client-secret", null)) }
        "agr-learning-admin-identities" = { type = "STRING", value = local.agr_learning_admin_identity }
      }
    }
  }
}

resource "zitadel_project" "agr" {
  org_id                 = local.zitadel_org_id
  name                   = "Agr"
  project_role_check     = true
  project_role_assertion = true
}

resource "zitadel_project_role" "agr_user" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.agr.id
  role_key     = "agr-user"
  display_name = "Agr User"
}

resource "zitadel_application_oidc" "agr" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.agr.id
  name       = "agr"

  redirect_uris               = ["https://agr.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://agr.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_agr_user" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.agr.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.agr_user.role_key]
}

output "agr_oidc_client_id" {
  value = local.agr_oidc_client_id
}

output "agr_learning_admin_identity" {
  value = local.agr_learning_admin_identity
}

locals {
  agr_oidc_client_id          = nonsensitive(zitadel_application_oidc.agr.client_id)
  agr_oidc_client_secret      = zitadel_application_oidc.agr.client_secret
  agr_learning_admin_identity = local.zitadel_human_user_ids.walnuts
}
