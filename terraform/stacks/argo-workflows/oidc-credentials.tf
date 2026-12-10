variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-argo-workflows"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "argo-workflows-client-id" = { type = "STRING", value = local.argo_workflows_oidc_client_id }
        "argo-workflows-client-secret" = { type = "CONCEALED", value = coalesce(try(local.argo_workflows_oidc_client_secret, null), lookup(var.oidc_client_secrets, "argo-workflows-client-secret", "")) }
      }
    }
  }
}
