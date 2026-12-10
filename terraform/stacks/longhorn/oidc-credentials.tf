variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-longhorn"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "longhorn-client-id" = { type = "STRING", value = local.longhorn_oidc_client_id }
        "longhorn-client-secret" = { type = "CONCEALED", value = coalesce(try(local.longhorn_oidc_client_secret, null), lookup(var.oidc_client_secrets, "longhorn-client-secret", "")) }
      }
    }
  }
}
