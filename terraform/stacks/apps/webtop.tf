resource "onepassword_item" "webtop_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-webtop"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "webtop-client-id"     = { type = "STRING", value = local.webtop_oidc_client_id }
        "webtop-client-secret" = { type = "CONCEALED", value = coalesce(try(local.webtop_oidc_client_secret, null), lookup(var.oidc_client_secrets, "webtop-client-secret", null), lookup(local.existing_oidc_client_secrets, "webtop-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "webtop" {
  org_id                 = local.zitadel_org_id
  name                   = "Webtop"
  project_role_check     = true
  project_role_assertion = true
}

resource "zitadel_project_role" "webtop_user" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.webtop.id
  role_key     = "webtop-user"
  display_name = "Webtop User"
}

resource "zitadel_application_oidc" "webtop" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.webtop.id
  name       = "webtop"

  redirect_uris               = ["https://desktop.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://desktop.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_webtop_user" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.webtop.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.webtop_user.role_key]
}

output "webtop_oidc_client_id" {
  value = local.webtop_oidc_client_id
}

locals {
  webtop_oidc_client_id     = nonsensitive(zitadel_application_oidc.webtop.client_id)
  webtop_oidc_client_secret = zitadel_application_oidc.webtop.client_secret
}
