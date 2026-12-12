module "shumoku" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                 = "shumoku"
    project_name         = "Shumoku"
    redirect_uris        = ["https://shumoku.walnuts.dev/oauth2/callback"]
    logout_redirect_uris = ["https://shumoku.walnuts.dev/"]
    secret_name          = "shumoku"
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "shumoku-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "shumoku-client-secret", null),
  ]
}

output "shumoku_oidc_client_id" {
  value       = module.shumoku.client_id
  description = "Client ID for Shumoku's Envoy Gateway OIDC policy"
}
