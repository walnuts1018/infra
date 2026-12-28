ephemeral "onepassword_item" "walnuts_mail_database_legacy" {
  vault = var.onepassword_vault
  uuid  = "oppx4c6n2afrq2mqbpoh3kgxza"
}

resource "random_password" "walnuts_mail_web_session" {
  length  = 32
  special = false
}

resource "onepassword_item" "walnuts_mail" {
  vault    = var.onepassword_vault
  title    = "terraform-walnuts-mail-runtime"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "web-session-secret" = { type = "CONCEALED", value = random_password.walnuts_mail_web_session.result }
      }
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

locals {
  walnuts_mail_legacy_fields = {
    for field in flatten([
      for section in ephemeral.onepassword_item.walnuts_mail_database_legacy.section : section.field
    ]) : field.label => field.value
  }
}

resource "onepassword_item" "walnuts_mail_database" {
  vault               = var.onepassword_vault
  title               = "terraform-walnuts-mail-database"
  category            = "password"
  password_wo         = local.walnuts_mail_legacy_fields["db-password"]
  password_wo_version = 1

  lifecycle {
    prevent_destroy = true
  }
}
