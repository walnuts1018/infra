module "akvorado" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                        = "akvorado"
    project_name                = "akvorado"
    redirect_uris               = ["https://akvorado.walnuts.dev/oauth2/callback"]
    logout_redirect_uris        = ["https://akvorado.walnuts.dev/"]
    secret_name                 = "akvorado"
    project_role_assertion      = true
    access_token_role_assertion = true
    id_token_role_assertion     = true
    id_token_userinfo_assertion = true
    role = {
      key          = "akvorado-admin"
      display_name = "Akvorado Admin"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "akvorado-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "akvorado-client-secret", null),
  ]
}

output "akvorado_oidc_client_id" {
  value = module.akvorado.client_id
}

output "akvorado_project_id" {
  value = module.akvorado.project_id
}
