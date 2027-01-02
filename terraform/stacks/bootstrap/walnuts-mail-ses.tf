variable "walnuts_mail_aws_ca_certificate" {
  type        = string
  description = "PEM-encoded public CA certificate for walnuts-mail SES IAM Roles Anywhere"
}

resource "aws_rolesanywhere_trust_anchor" "walnuts_mail_ses" {
  name    = "infra-walnuts-mail-ses"
  enabled = true

  source {
    source_type = "CERTIFICATE_BUNDLE"
    source_data {
      x509_certificate_data = var.walnuts_mail_aws_ca_certificate
    }
  }

  notification_settings {
    channel = "ALL"
    enabled = false
    event   = "END_ENTITY_CERTIFICATE_EXPIRY"
  }

  notification_settings {
    channel   = "ALL"
    enabled   = true
    event     = "CA_CERTIFICATE_EXPIRY"
    threshold = 45
  }
}

resource "aws_iam_role" "walnuts_mail_ses" {
  name = "infra-walnuts-mail-ses"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "rolesanywhere.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:SetSourceIdentity", "sts:TagSession"]
      Condition = {
        ArnEquals = {
          "aws:SourceArn" = aws_rolesanywhere_trust_anchor.walnuts_mail_ses.arn
        }
        StringEquals = {
          "aws:PrincipalTag/x509Subject/CN" = "walnuts-mail-ses"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "walnuts_mail_ses" {
  name = "ses-send"
  role = aws_iam_role.walnuts_mail_ses.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ses:SendEmail", "ses:SendRawEmail"]
      Resource = "*"
      Condition = {
        StringLike = {
          "ses:FromAddress" = "*@walnuts.dev"
        }
      }
    }]
  })
}

resource "aws_rolesanywhere_profile" "walnuts_mail_ses" {
  name             = "infra-walnuts-mail-ses"
  enabled          = true
  duration_seconds = 3600
  role_arns        = [aws_iam_role.walnuts_mail_ses.arn]
}

resource "onepassword_item" "walnuts_mail_ses_identity" {
  vault    = "minkdglb4cfiuu6e3aixrukhba"
  title    = "walnuts-mail-ses-aws-identity"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "trust-anchor-arn" = { type = "STRING", value = aws_rolesanywhere_trust_anchor.walnuts_mail_ses.arn }
        "profile-arn"      = { type = "STRING", value = aws_rolesanywhere_profile.walnuts_mail_ses.arn }
        "role-arn"         = { type = "STRING", value = aws_iam_role.walnuts_mail_ses.arn }
      }
    }
  }
}
