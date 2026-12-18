locals {
  runtime_secrets = toset([
    "mcp-authplane-session-secret",
    "mcp-authplane-admin-api-key",
    "mcp-authplane-master-key",
    "mcp-authplane-database-password",
    "agent-router-session-seed",
    "agent-router-file-id-seed",
  ])
}

ephemeral "random_bytes" "runtime" {
  for_each = local.runtime_secrets
  length   = 32
}

resource "onepassword_item" "runtime" {
  for_each            = local.runtime_secrets
  vault               = var.onepassword_vault
  title               = "terraform-runtime-${each.key}"
  category            = "password"
  password_wo         = ephemeral.random_bytes.runtime[each.key].hex
  password_wo_version = 1

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project" "mcp_authorization" {
  org_id                 = local.zitadel_org_id
  name                   = "MCP Authorization"
  project_role_check     = true
  project_role_assertion = false
}

resource "zitadel_project_role" "mcp_user" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.mcp_authorization.id
  role_key     = "mcp-user"
  display_name = "MCP User"
}

resource "zitadel_user_grant" "walnuts_mcp_user" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.mcp_authorization.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.mcp_user.role_key]
}

resource "zitadel_application_oidc" "authplane" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.mcp_authorization.id
  name       = "MCP Authorization"

  redirect_uris               = ["https://mcp-auth.walnuts.dev/oidc/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {
      base_uri = "https://auth.walnuts.dev/ui/v2/login"
    }
  }
}

resource "onepassword_item" "authplane_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-mcp-authplane"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "client-id"     = { type = "STRING", value = zitadel_application_oidc.authplane.client_id }
        "client-secret" = { type = "CONCEALED", value = zitadel_application_oidc.authplane.client_secret }
      }
    }
  }
}
