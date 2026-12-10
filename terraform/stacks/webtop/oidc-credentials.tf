variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-webtop"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "webtop-client-id" = { type = "STRING", value = local.webtop_oidc_client_id }
        "webtop-client-secret" = { type = "CONCEALED", value = coalesce(try(local.webtop_oidc_client_secret, null), lookup(var.oidc_client_secrets, "webtop-client-secret", "")) }
      }
    }
  }
}
