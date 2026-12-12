resource "onepassword_item" "longhorn_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-longhorn"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "longhorn-client-id"     = { type = "STRING", value = local.longhorn_oidc_client_id }
        "longhorn-client-secret" = { type = "CONCEALED", value = coalesce(try(local.longhorn_oidc_client_secret, null), lookup(var.oidc_client_secrets, "longhorn-client-secret", null), lookup(local.existing_oidc_client_secrets, "longhorn-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "longhorn" {
  org_id                 = local.zitadel_org_id
  name                   = "longhorn"
  project_role_assertion = true
}

resource "zitadel_project_role" "longhorn_admin" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.longhorn.id
  role_key     = "longhorn-admin"
  display_name = "Longhorn Admin"
}

resource "zitadel_application_oidc" "longhorn" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.longhorn.id
  name       = "longhorn"

  redirect_uris               = ["https://longhorn.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://longhorn.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_longhorn" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.longhorn.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.longhorn_admin.role_key]
}

output "longhorn_oidc_client_id" {
  value = local.longhorn_oidc_client_id
}

locals {
  longhorn_oidc_client_id     = nonsensitive(zitadel_application_oidc.longhorn.client_id)
  longhorn_oidc_client_secret = zitadel_application_oidc.longhorn.client_secret
}
