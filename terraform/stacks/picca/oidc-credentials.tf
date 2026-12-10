variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-picca"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "picca-client-id" = { type = "STRING", value = local.picca_oidc_client_id }
        "picca-client-secret" = { type = "CONCEALED", value = coalesce(try(local.picca_oidc_client_secret, null), lookup(var.oidc_client_secrets, "picca-client-secret", "")) }
        "picca-dev-client-id" = { type = "STRING", value = local.picca_dev_oidc_client_id }
        "picca-dev-client-secret" = { type = "CONCEALED", value = coalesce(try(local.picca_dev_oidc_client_secret, null), lookup(var.oidc_client_secrets, "picca-dev-client-secret", "")) }
      }
    }
  }
}
