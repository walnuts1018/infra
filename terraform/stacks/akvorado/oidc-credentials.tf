variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-akvorado"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "akvorado-client-id" = { type = "STRING", value = local.akvorado_oidc_client_id }
        "akvorado-client-secret" = { type = "CONCEALED", value = coalesce(try(local.akvorado_oidc_client_secret, null), lookup(var.oidc_client_secrets, "akvorado-client-secret", "")) }
      }
    }
  }
}
