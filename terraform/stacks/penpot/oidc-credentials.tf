variable "oidc_client_secrets" {
  type      = map(string)
  sensitive = true
  default   = {}
}

resource "onepassword_item" "oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-penpot"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "penpot-client-id" = { type = "STRING", value = local.penpot_oidc_client_id }
        "penpot-client-secret" = { type = "CONCEALED", value = coalesce(try(local.penpot_oidc_client_secret, null), lookup(var.oidc_client_secrets, "penpot-client-secret", "")) }
        "penpot-oidc-required-role" = { type = "STRING", value = "${local.penpot_project_id}:penpot-user" }
      }
    }
  }
}
