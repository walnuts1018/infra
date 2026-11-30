resource "zitadel_project" "kandev" {
  org_id                 = zitadel_org.ZITADEL.id
  name                   = "Kandev"
  project_role_check     = true
  project_role_assertion = false
}

resource "zitadel_project_role" "kandev_user" {
  org_id       = zitadel_org.ZITADEL.id
  project_id   = zitadel_project.kandev.id
  role_key     = "kandev-user"
  display_name = "Kandev User"
}

resource "zitadel_application_oidc" "kandev" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.kandev.id
  name       = "kandev"

  redirect_uris               = ["https://kandev.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://kandev.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = false
  id_token_role_assertion     = false
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_kandev_user" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.kandev.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.kandev_user.role_key]
}

output "kandev_oidc_client_id" {
  value = nonsensitive(zitadel_application_oidc.kandev.client_id)
}

output "kandev_oidc_client_secret" {
  value     = zitadel_application_oidc.kandev.client_secret
  sensitive = true
}
