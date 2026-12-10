variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-shumoku"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "shumoku-client-id" = { type = "STRING", value = local.shumoku_oidc_client_id }
        "shumoku-client-secret" = { type = "CONCEALED", value = coalesce(try(local.shumoku_oidc_client_secret, null), lookup(var.oidc_client_secrets, "shumoku-client-secret", "")) }
      }
    }
  }
}
