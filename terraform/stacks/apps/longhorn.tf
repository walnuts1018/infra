module "longhorn" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                        = "longhorn"
    project_name                = "longhorn"
    redirect_uris               = ["https://longhorn.walnuts.dev/oauth2/callback"]
    logout_redirect_uris        = ["https://longhorn.walnuts.dev/"]
    secret_name                 = "longhorn"
    project_role_assertion      = true
    access_token_role_assertion = true
    id_token_role_assertion     = true
    id_token_userinfo_assertion = true
    role = {
      key          = "longhorn-admin"
      display_name = "Longhorn Admin"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "longhorn-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "longhorn-client-secret", null),
  ]
}

output "longhorn_oidc_client_id" {
  value = module.longhorn.client_id
}
