module "ipu" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                   = "oauth2-proxy"
    project_name           = "IPU OAuth2-Proxy"
    redirect_uris          = ["https://ipu.walnuts.dev/auth/callback"]
    logout_redirect_uris   = []
    secret_name            = "ipu"
    project_role_assertion = true
    role = {
      key          = "viewer"
      display_name = "Viewer"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "ipu-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "ipu-client-secret", null),
  ]
}

output "ipu_oauth2_proxy_client_id" {
  value = module.ipu.client_id
}
