variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-agr"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "agr-client-id" = { type = "STRING", value = local.agr_oidc_client_id }
        "agr-client-secret" = { type = "CONCEALED", value = coalesce(try(local.agr_oidc_client_secret, null), lookup(var.oidc_client_secrets, "agr-client-secret", "")) }
        "agr-learning-admin-identities" = { type = "STRING", value = local.agr_learning_admin_identity }
      }
    }
  }
}
