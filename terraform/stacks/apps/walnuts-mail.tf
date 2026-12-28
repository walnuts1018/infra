resource "random_password" "walnuts_mail_database" {
  length  = 32
  special = false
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
        "db-password"        = { type = "CONCEALED", value = random_password.walnuts_mail_database.result }
        "web-session-secret" = { type = "CONCEALED", value = random_password.walnuts_mail_web_session.result }
      }
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
