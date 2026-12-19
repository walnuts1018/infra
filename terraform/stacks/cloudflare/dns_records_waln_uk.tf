resource "cloudflare_dns_record" "apex_waln_uk" {
  content = "111.100.165.117"
  name    = "waln.uk"
  proxied = true
  ttl     = 1
  type    = "A"
  zone_id = cloudflare_zone.waln_uk.id
}

resource "cloudflare_dns_record" "google_site_verification_waln_uk" {
  content = "\"google-site-verification=pbxxn6YM-L-b5KX6_iJOrVlVxQt-4QE99HX1lq6FwTg\""
  name    = "waln.uk"
  proxied = false
  ttl     = 3600
  type    = "TXT"
  zone_id = cloudflare_zone.waln_uk.id
}
