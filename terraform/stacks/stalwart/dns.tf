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

resource "cloudflare_dns_record" "stalwart_autoconfig" {
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "autoconfig.walnuts.dev"
  content = "mx.walnuts.dev"
  type    = "CNAME"
  ttl     = 600
  proxied = false
}

resource "cloudflare_dns_record" "stalwart_autodiscover" {
  zone_id = data.cloudflare_zone.walnuts_dev.id
  name    = "autodiscover.walnuts.dev"
  content = "mx.walnuts.dev"
  type    = "CNAME"
  ttl     = 600
  proxied = false
}

resource "cloudflare_dns_record" "srv_imap" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "_imap._tcp.walnuts.dev"
  type     = "SRV"
  ttl      = 600
  priority = 10
  proxied  = false
  data = {
    priority = 10
    weight   = 10
    port     = 143
    target   = "mx.walnuts.dev"
  }
}

resource "cloudflare_dns_record" "srv_imaps" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "_imaps._tcp.walnuts.dev"
  type     = "SRV"
  ttl      = 600
  priority = 10
  proxied  = false
  data = {
    priority = 10
    weight   = 10
    port     = 993
    target   = "mx.walnuts.dev"
  }
}

resource "cloudflare_dns_record" "srv_submission" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "_submission._tcp.walnuts.dev"
  type     = "SRV"
  ttl      = 600
  priority = 10
  proxied  = false
  data = {
    priority = 10
    weight   = 10
    port     = 587
    target   = "mx.walnuts.dev"
  }
}

resource "cloudflare_dns_record" "srv_submissions" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "_submissions._tcp.walnuts.dev"
  type     = "SRV"
  ttl      = 600
  priority = 10
  proxied  = false
  data = {
    priority = 10
    weight   = 10
    port     = 465
    target   = "mx.walnuts.dev"
  }
}

resource "cloudflare_dns_record" "srv_smtps" {
  zone_id  = data.cloudflare_zone.walnuts_dev.id
  name     = "_smtps._tcp.walnuts.dev"
  type     = "SRV"
  ttl      = 600
  priority = 10
  proxied  = false
  data = {
    priority = 10
    weight   = 10
    port     = 465
    target   = "mx.walnuts.dev"
  }
}
