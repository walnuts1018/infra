resource "onepassword_item" "penpot_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-penpot"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "penpot-client-id"          = { type = "STRING", value = local.penpot_oidc_client_id }
        "penpot-client-secret"      = { type = "CONCEALED", value = coalesce(try(local.penpot_oidc_client_secret, null), lookup(var.oidc_client_secrets, "penpot-client-secret", null), lookup(local.existing_oidc_client_secrets, "penpot-client-secret", null)) }
        "penpot-oidc-required-role" = { type = "STRING", value = "${local.penpot_project_id}:penpot-user" }
      }
    }
  }
}

resource "zitadel_project" "penpot" {
  org_id                 = local.zitadel_org_id
  name                   = "Penpot"
  project_role_assertion = true
}

resource "zitadel_project_role" "penpot_user" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.penpot.id
  role_key     = "penpot-user"
  display_name = "Penpot User"
}

resource "zitadel_application_oidc" "penpot" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.penpot.id
  name       = "penpot"

  redirect_uris               = ["https://penpot.walnuts.dev/api/auth/oidc/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://penpot.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_penpot" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.penpot.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.penpot_user.role_key]
}

resource "zitadel_user_grant" "k1h_penpot" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.penpot.id
  user_id    = local.zitadel_human_user_ids.k1h
  role_keys  = [zitadel_project_role.penpot_user.role_key]
}

resource "zitadel_user_grant" "akitoshi_penpot" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.penpot.id
  user_id    = local.zitadel_human_user_ids.akitoshi
  role_keys  = [zitadel_project_role.penpot_user.role_key]
}

resource "zitadel_user_grant" "n4mlz_penpot" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.penpot.id
  user_id    = local.zitadel_human_user_ids.n4mlz
  role_keys  = [zitadel_project_role.penpot_user.role_key]
}

output "penpot_oidc_client_id" {
  value = local.penpot_oidc_client_id
}

output "penpot_project_id" {
  value = local.penpot_project_id
}

locals {
  penpot_oidc_client_id     = nonsensitive(zitadel_application_oidc.penpot.client_id)
  penpot_oidc_client_secret = zitadel_application_oidc.penpot.client_secret
  penpot_project_id         = zitadel_project.penpot.id
}
