resource "onepassword_item" "argo_workflows_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-argo-workflows"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "argo-workflows-client-id"     = { type = "STRING", value = local.argo_workflows_oidc_client_id }
        "argo-workflows-client-secret" = { type = "CONCEALED", value = coalesce(try(local.argo_workflows_oidc_client_secret, null), lookup(var.oidc_client_secrets, "argo-workflows-client-secret", null), lookup(local.existing_oidc_client_secrets, "argo-workflows-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "argo_workflows" {
  org_id                 = local.zitadel_org_id
  name                   = "Argo Workflows"
  project_role_assertion = false
}

resource "zitadel_application_oidc" "argo_workflows" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.argo_workflows.id
  name       = "argo-workflows"

  redirect_uris               = ["https://argoworkflows.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://argoworkflows.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = false
  id_token_role_assertion     = false
  id_token_userinfo_assertion = false
}

output "argo_workflows_oidc_client_id" {
  value       = local.argo_workflows_oidc_client_id
  description = "Client ID for Argo Workflows' SSO login"
}

locals {
  argo_workflows_oidc_client_id     = nonsensitive(zitadel_application_oidc.argo_workflows.client_id)
  argo_workflows_oidc_client_secret = zitadel_application_oidc.argo_workflows.client_secret
}
