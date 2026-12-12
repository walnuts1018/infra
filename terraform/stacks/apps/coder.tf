resource "onepassword_item" "coder_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-coder"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "coder-client-id"     = { type = "STRING", value = local.coder_oidc_client_id }
        "coder-client-secret" = { type = "CONCEALED", value = coalesce(try(local.coder_oidc_client_secret, null), lookup(var.oidc_client_secrets, "coder-client-secret", null), lookup(local.existing_oidc_client_secrets, "coder-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "coder" {
  org_id                 = local.zitadel_org_id
  name                   = "Coder"
  project_role_assertion = false
  project_role_check     = true
}

resource "zitadel_application_oidc" "coder" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.coder.id
  name       = "coder"

  redirect_uris               = ["https://coder.walnuts.dev/api/v2/users/oidc/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://coder.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = false
  id_token_role_assertion     = false
  id_token_userinfo_assertion = true
}

output "coder_oidc_client_id" {
  value = local.coder_oidc_client_id
}

resource "zitadel_project_role" "coder_admin" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.coder.id
  role_key     = "coder-admin"
  display_name = "Coder Admin"
}


resource "zitadel_user_grant" "walnuts_coder" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.coder.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.coder_admin.role_key]
}

locals {
  coder_oidc_client_id     = nonsensitive(zitadel_application_oidc.coder.client_id)
  coder_oidc_client_secret = zitadel_application_oidc.coder.client_secret
}
