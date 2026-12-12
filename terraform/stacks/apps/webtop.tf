module "webtop" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                        = "webtop"
    project_name                = "Webtop"
    redirect_uris               = ["https://desktop.walnuts.dev/oauth2/callback"]
    logout_redirect_uris        = ["https://desktop.walnuts.dev/"]
    secret_name                 = "webtop"
    project_role_assertion      = true
    project_role_check          = true
    access_token_role_assertion = true
    id_token_role_assertion     = true
    id_token_userinfo_assertion = true
    role = {
      key          = "webtop-user"
      display_name = "Webtop User"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "webtop-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "webtop-client-secret", null),
  ]
}

output "webtop_oidc_client_id" {
  value = module.webtop.client_id
}
