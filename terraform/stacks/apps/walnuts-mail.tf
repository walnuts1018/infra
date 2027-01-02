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

removed {
  from = onepassword_item.walnuts_mail_database

  lifecycle {
    destroy = false
  }
}
