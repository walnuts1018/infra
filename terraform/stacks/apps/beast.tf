module "beast" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name         = "beast"
    project_name = "Beast"
    redirect_uris = [
      "https://beast.walnuts.dev/api/auth/callback",
      "https://beast.walnuts.dev/oauth2/callback",
    ]
    logout_redirect_uris        = ["https://beast.walnuts.dev/"]
    secret_name                 = "beast"
    project_role_assertion      = true
    project_role_check          = true
    access_token_role_assertion = true
    id_token_role_assertion     = true
    id_token_userinfo_assertion = true
    role = {
      key          = "beast-user"
      display_name = "Beast User"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "beast-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "beast-client-secret", null),
  ]
}

output "beast_oidc_client_id" {
  value = module.beast.client_id
}
