variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-beast"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "beast-client-id" = { type = "STRING", value = local.beast_oidc_client_id }
        "beast-client-secret" = { type = "CONCEALED", value = coalesce(try(local.beast_oidc_client_secret, null), lookup(var.oidc_client_secrets, "beast-client-secret", "")) }
      }
    }
  }
}
