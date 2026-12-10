terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.3.1"
    }
  }
}

variable "onepassword_vault" {
  type = string
}

variable "onepassword_service_account_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

provider "onepassword" {
  service_account_token = var.onepassword_service_account_token
}

resource "onepassword_item" "ses" {
  vault    = var.onepassword_vault
  title    = "terraform-ses"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "verification-token" = { type = "STRING", value = aws_ses_domain_identity.walnuts_dev.verification_token }
        "dkim-tokens" = { type = "STRING", value = jsonencode(aws_ses_domain_dkim.walnuts_dev.dkim_tokens) }
        "smtp-username" = { type = "STRING", value = aws_iam_access_key.stalwart_ses_smtp.id }
        "smtp-password" = { type = "CONCEALED", value = aws_iam_access_key.stalwart_ses_smtp.ses_smtp_password_v4 }
      }
    }
  }
}
