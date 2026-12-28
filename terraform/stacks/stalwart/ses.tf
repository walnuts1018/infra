resource "aws_ses_domain_identity" "walnuts_dev" {
  domain = "walnuts.dev"
}

output "amazonses_verification_token_walnuts_dev" {
  value = aws_ses_domain_identity.walnuts_dev.verification_token
}

resource "aws_ses_domain_dkim" "walnuts_dev" {
  domain = aws_ses_domain_identity.walnuts_dev.domain
}

output "ses_dkim_tokens_walnuts_dev" {
  value = aws_ses_domain_dkim.walnuts_dev.dkim_tokens
}

resource "aws_ses_domain_identity_verification" "verification_walnuts_dev" {
  domain = aws_ses_domain_identity.walnuts_dev.domain

  depends_on = [cloudflare_dns_record.amazonses_verification_record_walnuts_dev]
}

resource "aws_ses_domain_mail_from" "walnuts_dev" {
  domain           = aws_ses_domain_identity.walnuts_dev.domain
  mail_from_domain = "bounce.${aws_ses_domain_identity.walnuts_dev.domain}"

  depends_on = [cloudflare_dns_record.amazonses_mail_from_mx_walnuts_dev]

}

data "aws_iam_policy_document" "stalwart_ses_smtp" {
  statement {
    actions = ["ses:SendRawEmail"]

    resources = ["*"]

    condition {
      test     = "StringLike"
      variable = "ses:FromAddress"
      values   = ["*@${aws_ses_domain_identity.walnuts_dev.domain}"]
    }
  }
}

data "aws_caller_identity" "current" {}

resource "aws_iam_user" "stalwart_ses_smtp" {
  name                 = "stalwart-ses-smtp"
  permissions_boundary = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/infra-stalwart-ses-smtp-boundary"
}

resource "aws_iam_user_policy" "stalwart_ses_smtp" {
  name   = "ses-send-raw-email"
  user   = aws_iam_user.stalwart_ses_smtp.name
  policy = data.aws_iam_policy_document.stalwart_ses_smtp.json
}

resource "aws_iam_access_key" "stalwart_ses_smtp" {
  user = aws_iam_user.stalwart_ses_smtp.name
}
