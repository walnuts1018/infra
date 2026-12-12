variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-horse"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "horse-client-id" = { type = "STRING", value = local.horse_oidc_client_id }
        "horse-client-secret" = { type = "CONCEALED", value = coalesce(try(local.horse_oidc_client_secret, null), lookup(var.oidc_client_secrets, "horse-client-secret", "")) }
      }
    }
  }
}
