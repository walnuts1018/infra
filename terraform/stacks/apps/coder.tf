module "coder" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                        = "coder"
    project_name                = "Coder"
    redirect_uris               = ["https://coder.walnuts.dev/api/v2/users/oidc/callback"]
    logout_redirect_uris        = ["https://coder.walnuts.dev/"]
    secret_name                 = "coder"
    project_role_check          = true
    id_token_userinfo_assertion = true
    role = {
      key          = "coder-admin"
      display_name = "Coder Admin"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "coder-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "coder-client-secret", null),
  ]
}

output "coder_oidc_client_id" {
  value = module.coder.client_id
}
