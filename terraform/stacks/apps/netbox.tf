resource "onepassword_item" "netbox_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-netbox"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "netbox-oidc-client-id"     = { type = "STRING", value = local.netbox_oidc_client_id }
        "netbox-oidc-client-secret" = { type = "CONCEALED", value = coalesce(try(local.netbox_oidc_client_secret, null), lookup(var.oidc_client_secrets, "netbox-oidc-client-secret", null), lookup(local.existing_oidc_client_secrets, "netbox-oidc-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "netbox" {
  org_id                 = local.zitadel_org_id
  name                   = "netbox"
  project_role_check     = false
  project_role_assertion = true
}

resource "zitadel_project_role" "netbox_admin" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.netbox.id
  role_key     = "netbox-admin"
  display_name = "NetBox Admin"
}

resource "zitadel_application_oidc" "netbox" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.netbox.id
  name       = "netbox"

  redirect_uris               = ["https://netbox.walnuts.dev/oauth/complete/oidc/"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://netbox.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_user_grant" "walnuts_netbox" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.netbox.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.netbox_admin.role_key]
}

output "netbox_oidc_client_id" {
  value       = local.netbox_oidc_client_id
  description = "Set this as clientID in k8s/apps/netbox/securitypolicy.jsonnet"
}

output "netbox_project_id" {
  value       = zitadel_project.netbox.id
  description = "Set this as <project-id> in k8s/apps/netbox/securitypolicy.jsonnet"
}

locals {
  netbox_oidc_client_id     = nonsensitive(zitadel_application_oidc.netbox.client_id)
  netbox_oidc_client_secret = zitadel_application_oidc.netbox.client_secret
}
