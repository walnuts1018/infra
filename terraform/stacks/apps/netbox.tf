module "netbox" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name         = "netbox"
    project_name = "netbox"
    redirect_uris = [
      "https://netbox.walnuts.dev/oauth/complete/oidc/",
      "https://netbox.walnuts.dev/oauth2/callback",
    ]
    logout_redirect_uris        = ["https://netbox.walnuts.dev/"]
    secret_name                 = "netbox"
    field_prefix                = "netbox-oidc"
    project_role_assertion      = true
    project_role_check          = true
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
  description = "OIDC client ID used by k8s/apps/netbox/securitypolicy.mcl"
}

output "netbox_project_id" {
  value       = module.netbox.project_id
  description = "ZITADEL project ID used by k8s/apps/netbox/securitypolicy.mcl"
}
