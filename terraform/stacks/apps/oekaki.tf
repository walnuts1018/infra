resource "onepassword_item" "oekaki_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-oekaki"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "oekaki-client-id"     = { type = "STRING", value = local.oekaki_oidc_client_id }
        "oekaki-client-secret" = { type = "CONCEALED", value = coalesce(try(local.oekaki_oidc_client_secret, null), lookup(var.oidc_client_secrets, "oekaki-client-secret", null), lookup(local.existing_oidc_client_secrets, "oekaki-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "oekaki" {
  org_id                 = local.zitadel_org_id
  name                   = "Oekaki Dengon Game"
  project_role_assertion = true
}

resource "zitadel_project_role" "oekaki_admin" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.oekaki.id
  role_key     = "oekaki-admin"
  display_name = "Oekaki Admin"
}

resource "zitadel_application_oidc" "oekaki" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.oekaki.id
  name       = "oekaki"

  redirect_uris               = ["https://oekaki.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://oekaki.walnuts.dev/oauth2/logout"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_oekaki" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.oekaki.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.oekaki_admin.role_key]
}

output "oekaki_oidc_client_id" {
  value = local.oekaki_oidc_client_id
}

locals {
  oekaki_oidc_client_id     = nonsensitive(zitadel_application_oidc.oekaki.client_id)
  oekaki_oidc_client_secret = zitadel_application_oidc.oekaki.client_secret
}
