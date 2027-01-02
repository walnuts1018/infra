removed {
  from = random_password.walnuts_mail_web_session

  lifecycle {
    destroy = true
  }
}

removed {
  from = onepassword_item.walnuts_mail

  lifecycle {
    destroy = false
  }
}

removed {
  from = onepassword_item.walnuts_mail_database

  lifecycle {
    destroy = false
  }
}
