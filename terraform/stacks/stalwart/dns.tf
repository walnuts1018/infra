data "cloudflare_zone" "walnuts_dev" {
  filter = {
    name = "walnuts.dev"
  }
}

# ----------------------------------------------
# Domain authentication
# ----------------------------------------------

resource "cloudflare_dns_record" "spf_walnuts_dev" {
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "walnuts.dev"
  content = "v=spf1 include:amazonses.com -all"
  type    = "TXT"
  ttl     = 600
  proxied = false
}

resource "cloudflare_dns_record" "dmarc_walnuts_dev" {
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "_dmarc.walnuts.dev"
  content = "v=DMARC1; p=quarantine; adkim=s; aspf=s; rua=mailto:dmarcreports@walnuts.dev"
  type    = "TXT"
  ttl     = 600
  proxied = false
}

# ----------------------------------------------
# Amazon SES outbound delivery
# ----------------------------------------------

resource "cloudflare_dns_record" "amazonses_verification_record_walnuts_dev" {
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "_amazonses.walnuts.dev"
  content = aws_ses_domain_identity.walnuts_dev.verification_token
  type    = "TXT"
  ttl     = 600
  proxied = false
}

resource "cloudflare_dns_record" "amazonses_dkim_walnuts_dev" {
  count   = 3
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "${aws_ses_domain_dkim.walnuts_dev.dkim_tokens[count.index]}._domainkey.walnuts.dev"
  content = "${aws_ses_domain_dkim.walnuts_dev.dkim_tokens[count.index]}.dkim.amazonses.com"
  type    = "CNAME"
  ttl     = 600
  proxied = false
}

# `bounce.walnuts.dev` is reserved for SES's envelope sender so `mail.walnuts.dev` can serve the WebUI.
resource "cloudflare_dns_record" "amazonses_mail_from_mx_walnuts_dev" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "bounce.walnuts.dev"
  content  = "feedback-smtp.ap-northeast-1.amazonses.com"
  type     = "MX"
  priority = 10
  ttl      = 600
  proxied  = false
}

resource "cloudflare_dns_record" "spf_mail_walnuts_dev" {
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "bounce.walnuts.dev"
  content = "v=spf1 include:amazonses.com -all"
  type    = "TXT"
  ttl     = 600
  proxied = false
}

# ----------------------------------------------
# Stalwart inbound delivery and client discovery
# ----------------------------------------------

resource "cloudflare_dns_record" "stalwart_a" {
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "mx.walnuts.dev"
  content = "111.100.165.117"
  type    = "A"
  ttl     = 600
  proxied = false
}

resource "cloudflare_dns_record" "mx_walnuts_dev" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "walnuts.dev"
  content  = "mx.walnuts.dev"
  type     = "MX"
  priority = 10
  ttl      = 600
  proxied  = false
}

resource "cloudflare_dns_record" "srv_jmap" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "_jmap._tcp.walnuts.dev"
  type     = "SRV"
  ttl      = 600
  priority = 0
  proxied  = false
  data = {
    priority = 0
    weight   = 1
    port     = 443
    target   = "jmap.walnuts.dev"
  }
}
