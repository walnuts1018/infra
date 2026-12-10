variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-coder"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "coder-client-id" = { type = "STRING", value = local.coder_oidc_client_id }
        "coder-client-secret" = { type = "CONCEALED", value = coalesce(try(local.coder_oidc_client_secret, null), lookup(var.oidc_client_secrets, "coder-client-secret", "")) }
      }
    }
  }
}
