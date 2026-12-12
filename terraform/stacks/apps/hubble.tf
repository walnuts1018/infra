module "hubble" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                        = "hubble"
    project_name                = "Hubble"
    redirect_uris               = ["https://hubble.walnuts.dev/oauth2/callback"]
    logout_redirect_uris        = ["https://hubble.walnuts.dev/oauth2/logout"]
    secret_name                 = "hubble"
    project_role_assertion      = true
    access_token_role_assertion = true
    id_token_role_assertion     = true
    id_token_userinfo_assertion = true
    role = {
      key          = "hubble-user"
      display_name = "Hubble User"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "hubble-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "hubble-client-secret", null),
  ]
}

output "hubble_oidc_client_id" {
  value = module.hubble.client_id
}
