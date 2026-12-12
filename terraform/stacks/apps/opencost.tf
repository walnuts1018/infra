module "opencost" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                 = "opencost"
    project_name         = "OpenCost"
    redirect_uris        = ["https://opencost.walnuts.dev/oauth2/callback"]
    logout_redirect_uris = ["https://opencost.walnuts.dev/"]
    secret_name          = "opencost"
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "opencost-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "opencost-client-secret", null),
  ]
}

output "opencost_oidc_client_id" {
  value = module.opencost.client_id
}
