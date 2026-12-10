resource "zitadel_project" "horse" {
  org_id                 = local.zitadel_org_id
  name                   = "Horse"
  project_role_assertion = false
}

resource "zitadel_application_oidc" "horse" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.horse.id
  name       = "Horse"

  redirect_uris               = ["https://horse.walnuts.dev/auth/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://horse.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = false
  id_token_role_assertion     = false
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {
      base_uri = "https://auth.walnuts.dev/ui/v2/login"
    }
  }
}

output "horse_oidc_client_id" {
  value = local.horse_oidc_client_id
}

output "horse_oidc_client_secret" {
  value = local.horse_oidc_client_secret
  sensitive = true
}

locals {
  horse_oidc_client_id     = nonsensitive(zitadel_application_oidc.horse.client_id)
  horse_oidc_client_secret = zitadel_application_oidc.horse.client_secret
}
