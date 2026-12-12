module "oekaki" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                        = "oekaki"
    project_name                = "Oekaki Dengon Game"
    redirect_uris               = ["https://oekaki.walnuts.dev/oauth2/callback"]
    logout_redirect_uris        = ["https://oekaki.walnuts.dev/oauth2/logout"]
    secret_name                 = "oekaki"
    project_role_assertion      = true
    access_token_role_assertion = true
    id_token_role_assertion     = true
    id_token_userinfo_assertion = true
    role = {
      key          = "oekaki-admin"
      display_name = "Oekaki Admin"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "oekaki-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "oekaki-client-secret", null),
  ]
}

output "oekaki_oidc_client_id" {
  value = module.oekaki.client_id
}
