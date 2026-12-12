resource "onepassword_item" "hubble_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-hubble"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "hubble-client-id"     = { type = "STRING", value = local.hubble_oidc_client_id }
        "hubble-client-secret" = { type = "CONCEALED", value = coalesce(try(local.hubble_oidc_client_secret, null), lookup(var.oidc_client_secrets, "hubble-client-secret", null), lookup(local.existing_oidc_client_secrets, "hubble-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "hubble" {
  org_id                 = local.zitadel_org_id
  name                   = "Hubble"
  project_role_assertion = true
}

resource "zitadel_project_role" "hubble_user" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.hubble.id
  role_key     = "hubble-user"
  display_name = "Hubble User"
}

resource "zitadel_application_oidc" "hubble" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.hubble.id
  name       = "hubble"

  redirect_uris               = ["https://hubble.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://hubble.walnuts.dev/oauth2/logout"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_hubble" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.hubble.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.hubble_user.role_key]
}

output "hubble_oidc_client_id" {
  value = local.hubble_oidc_client_id
}

locals {
  hubble_oidc_client_id     = nonsensitive(zitadel_application_oidc.hubble.client_id)
  hubble_oidc_client_secret = zitadel_application_oidc.hubble.client_secret
}
