module "argo_workflows" {
  source = "../../modules/zitadel-oidc-app"
  org_id = local.zitadel_org_id
  vault  = var.onepassword_vault
  app = {
    name                 = "argo-workflows"
    project_name         = "Argo Workflows"
    redirect_uris        = ["https://argoworkflows.walnuts.dev/oauth2/callback"]
    logout_redirect_uris = ["https://argoworkflows.walnuts.dev/"]
    secret_name          = "argo-workflows"
    project_role_check   = true
    role = {
      key          = "argo-workflows-admin"
      display_name = "Argo Workflows Admin"
      user_id      = local.zitadel_human_user_ids.walnuts
    }
  }
  legacy_secrets = [
    lookup(var.oidc_client_secrets, "argo-workflows-client-secret", null),
    lookup(local.existing_oidc_client_secrets, "argo-workflows-client-secret", null),
  ]
}

output "argo_workflows_oidc_client_id" {
  value       = module.argo_workflows.client_id
  description = "Client ID for Argo Workflows' SSO login"
}
