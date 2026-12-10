variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-ipu"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "ipu-client-id" = { type = "STRING", value = local.ipu_oauth2_proxy_client_id }
        "ipu-client-secret" = { type = "CONCEALED", value = coalesce(try(local.ipu_oauth2_proxy_client_secret, null), lookup(var.oidc_client_secrets, "ipu-client-secret", "")) }
      }
    }
  }
}
