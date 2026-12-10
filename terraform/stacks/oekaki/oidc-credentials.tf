variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-oekaki"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "oekaki-client-id" = { type = "STRING", value = local.oekaki_oidc_client_id }
        "oekaki-client-secret" = { type = "CONCEALED", value = coalesce(try(local.oekaki_oidc_client_secret, null), lookup(var.oidc_client_secrets, "oekaki-client-secret", "")) }
      }
    }
  }
}
