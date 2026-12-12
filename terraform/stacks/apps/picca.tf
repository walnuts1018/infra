resource "onepassword_item" "picca_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-picca"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "picca-client-id"         = { type = "STRING", value = local.picca_oidc_client_id }
        "picca-client-secret"     = { type = "CONCEALED", value = coalesce(try(local.picca_oidc_client_secret, null), lookup(var.oidc_client_secrets, "picca-client-secret", null), lookup(local.existing_oidc_client_secrets, "picca-client-secret", null)) }
        "picca-dev-client-id"     = { type = "STRING", value = local.picca_dev_oidc_client_id }
        "picca-dev-client-secret" = { type = "CONCEALED", value = coalesce(try(local.picca_dev_oidc_client_secret, null), lookup(var.oidc_client_secrets, "picca-dev-client-secret", null), lookup(local.existing_oidc_client_secrets, "picca-dev-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "picca" {
  org_id                 = local.zitadel_org_id
  name                   = "Picca"
  project_role_assertion = true
}

resource "zitadel_project_role" "picca_admin" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.picca.id
  role_key     = "picca-admin"
  display_name = "Picca Admin"
}

resource "zitadel_application_oidc" "picca" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.picca.id
  name       = "picca"

  redirect_uris               = ["https://picca.walnuts.dev/auth/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://picca.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_picca" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.picca.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.picca_admin.role_key]
}

output "picca_oidc_client_id" {
  value = local.picca_oidc_client_id
}

resource "zitadel_application_oidc" "picca_dev" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.picca.id
  name       = "picca-dev"

  redirect_uris = [
    "https://picca-dev.walnuts.dev/auth/callback",
    "https://picca-dev.walnuts.dev/oauth2/callback",
  ]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://picca-dev.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

output "picca_dev_oidc_client_id" {
  value = local.picca_dev_oidc_client_id
}

locals {
  picca_oidc_client_id         = nonsensitive(zitadel_application_oidc.picca.client_id)
  picca_oidc_client_secret     = zitadel_application_oidc.picca.client_secret
  picca_dev_oidc_client_id     = nonsensitive(zitadel_application_oidc.picca_dev.client_id)
  picca_dev_oidc_client_secret = zitadel_application_oidc.picca_dev.client_secret
}
