resource "zitadel_project" "burrito" {
  org_id                 = local.zitadel_org_id
  name                   = "burrito"
  project_role_assertion = true
  project_role_check     = true
}

resource "zitadel_project_role" "burrito_admin" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.burrito.id
  role_key     = "burrito-admin"
  display_name = "Burrito Admin"
}

resource "zitadel_user_grant" "walnuts_burrito" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.burrito.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.burrito_admin.role_key]
}

resource "zitadel_application_oidc" "burrito" {
  for_each = {
    gateway = "https://burrito.walnuts.dev/oauth2/callback"
    server  = "https://burrito.walnuts.dev/auth/callback"
  }

  org_id                      = local.zitadel_org_id
  project_id                  = zitadel_project.burrito.id
  name                        = "burrito-${each.key}"
  redirect_uris               = [each.value]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = []
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  access_token_role_assertion = false
  id_token_role_assertion     = false
  id_token_userinfo_assertion = true
}

resource "onepassword_item" "burrito_oidc" {
  for_each = zitadel_application_oidc.burrito

  vault    = var.onepassword_vault
  title    = "terraform-oidc-burrito-${each.key}"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "client-id"     = { type = "STRING", value = each.value.client_id }
        "client-secret" = { type = "CONCEALED", value = each.value.client_secret }
      }
    }
  }
}
