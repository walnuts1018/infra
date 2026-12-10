variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-netbox"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "netbox-oidc-client-id" = { type = "STRING", value = local.netbox_oidc_client_id }
        "netbox-oidc-client-secret" = { type = "CONCEALED", value = coalesce(try(local.netbox_oidc_client_secret, null), lookup(var.oidc_client_secrets, "netbox-oidc-client-secret", "")) }
      }
    }
  }
}
