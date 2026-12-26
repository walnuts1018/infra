resource "random_password" "health_connect_db" {
  length  = 32
  special = false
}

resource "random_password" "health_connect_runtime_db" {
  length  = 32
  special = false
}

resource "random_password" "health_connect_grafana_db" {
  length  = 32
  special = false
}

resource "random_password" "health_connect_token_key" {
  length  = 32
  special = false
}

resource "zitadel_project" "health_connect" {
  org_id                 = local.zitadel_org_id
  name                   = "Health Connect"
  project_role_check     = true
  project_role_assertion = true
}

resource "zitadel_project_role" "health_connect_owner" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.health_connect.id
  role_key     = "health-connect-owner"
  display_name = "Health Connect Owner"
}

resource "zitadel_application_oidc" "health_connect" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.health_connect.id
  name       = "health-connect"

  redirect_uris               = ["https://health-connect.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://health-connect.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_health_connect" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.health_connect.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.health_connect_owner.role_key]
}

resource "onepassword_item" "health_connect" {
  vault    = var.onepassword_vault
  title    = "terraform-health-connect"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "client-id"                = { type = "STRING", value = nonsensitive(zitadel_application_oidc.health_connect.client_id) }
        "client-secret"            = { type = "CONCEALED", value = zitadel_application_oidc.health_connect.client_secret }
        "db-password"              = { type = "CONCEALED", value = random_password.health_connect_db.result }
        "runtime-db-password"      = { type = "CONCEALED", value = random_password.health_connect_runtime_db.result }
        "grafana-db-password"      = { type = "CONCEALED", value = random_password.health_connect_grafana_db.result }
        "google-token-key"         = { type = "CONCEALED", value = base64encode(random_password.health_connect_token_key.result) }
      }
    }
  }
}

output "health_connect_oidc_client_id" {
  value = nonsensitive(zitadel_application_oidc.health_connect.client_id)
}
