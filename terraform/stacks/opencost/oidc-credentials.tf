variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-opencost"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "opencost-client-id" = { type = "STRING", value = local.opencost_oidc_client_id }
        "opencost-client-secret" = { type = "CONCEALED", value = coalesce(try(local.opencost_oidc_client_secret, null), lookup(var.oidc_client_secrets, "opencost-client-secret", "")) }
      }
    }
  }
}
