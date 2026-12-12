variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

ephemeral "onepassword_item" "existing_oidc_secrets" {
  vault = var.onepassword_vault
  title = "terraform-external-secrets"
}

locals {
  existing_oidc_client_secrets = {
    for field in flatten([
      for section in ephemeral.onepassword_item.existing_oidc_secrets.section : section.field
    ]) : field.label => field.value
  }
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-horse"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "horse-client-id" = { type = "STRING", value = local.horse_oidc_client_id }
        "horse-client-secret" = { type = "CONCEALED", value = coalesce(try(local.horse_oidc_client_secret, null), lookup(var.oidc_client_secrets, "horse-client-secret", null), lookup(local.existing_oidc_client_secrets, "horse-client-secret", null)) }
      }
    }
  }
}
