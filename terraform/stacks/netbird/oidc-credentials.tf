variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-netbird"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "netbird-client-id" = { type = "STRING", value = local.netbird_oidc_client_id }
        "netbird-client-secret" = { type = "CONCEALED", value = coalesce(try(local.netbird_oidc_client_secret, null), lookup(var.oidc_client_secrets, "netbird-client-secret", "")) }
      }
    }
  }
}
