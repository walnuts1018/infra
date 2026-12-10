variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-kubernetes"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "radar-client-id" = { type = "STRING", value = local.radar_oidc_client_id }
        "radar-client-secret" = { type = "CONCEALED", value = coalesce(try(local.radar_oidc_client_secret, null), lookup(var.oidc_client_secrets, "radar-client-secret", "")) }
      }
    }
  }
}
