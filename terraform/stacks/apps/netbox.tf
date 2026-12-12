module "netbox" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                        = "netbox"
    project_name                = "netbox"
    redirect_uris               = ["https://netbox.walnuts.dev/oauth/complete/oidc/"]
    logout_redirect_uris        = ["https://netbox.walnuts.dev/"]
    secret_name                 = "netbox"
    field_prefix                = "netbox-oidc"
    project_role_assertion      = true
    access_token_role_assertion = true
    id_token_role_assertion     = true
    id_token_userinfo_assertion = true
    role = {
      key          = "netbox-admin"
      display_name = "NetBox Admin"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "netbox-oidc-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "netbox-oidc-client-secret", null),
  ]
}

output "netbox_oidc_client_id" {
  value       = module.netbox.client_id
  description = "Set this as clientID in k8s/apps/netbox/securitypolicy.jsonnet"
}

output "netbox_project_id" {
  value       = module.netbox.project_id
  description = "Set this as <project-id> in k8s/apps/netbox/securitypolicy.jsonnet"
}
