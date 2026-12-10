variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-hubble"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "hubble-client-id" = { type = "STRING", value = local.hubble_oidc_client_id }
        "hubble-client-secret" = { type = "CONCEALED", value = coalesce(try(local.hubble_oidc_client_secret, null), lookup(var.oidc_client_secrets, "hubble-client-secret", "")) }
      }
    }
  }
}
