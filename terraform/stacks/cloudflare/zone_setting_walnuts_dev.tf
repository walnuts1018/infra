resource "cloudflare_zone_setting" "always_online" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "always_online"
  value      = "on"
}

resource "cloudflare_zone_setting" "always_use_https_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "always_use_https"
  value      = "on"
}

resource "cloudflare_zone_setting" "automatic_https_rewrites_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "automatic_https_rewrites"
  value      = "on"
}

resource "cloudflare_zone_setting" "browser_cache_ttl_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "browser_cache_ttl"
  value      = 1382400
}

resource "cloudflare_zone_setting" "cache_level_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "cache_level"
  value      = "aggressive"
}

resource "cloudflare_zone_setting" "http3_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "http3"
  value      = "on"
}

resource "cloudflare_zone_setting" "ipv6_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "ipv6"
  value      = "on"
}

resource "cloudflare_zone_setting" "minify_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "minify"
  value = {
    css  = "off"
    html = "off"
    js   = "off"
  }
}

resource "cloudflare_zone_setting" "pseudo_ipv4_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "pseudo_ipv4"
  value      = "off"
}

resource "cloudflare_zone_setting" "rocket_loader_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "rocket_loader"
  value      = "off"
}

resource "cloudflare_zone_setting" "security_level_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "security_level"
  value      = "essentially_off"
}

resource "cloudflare_zone_setting" "ssl_walnuts_dev" {
  zone_id    = cloudflare_zone.walnuts_dev.id
  setting_id = "ssl"
  value      = "strict"
}

resource "cloudflare_zone_setting" "always_use_https_waln_uk" {
  zone_id    = cloudflare_zone.waln_uk.id
  setting_id = "always_use_https"
  value      = "on"
}

resource "cloudflare_zone_setting" "ipv6_waln_uk" {
  zone_id    = cloudflare_zone.waln_uk.id
  setting_id = "ipv6"
  value      = "on"
}

resource "cloudflare_zone_setting" "rocket_loader_waln_uk" {
  zone_id    = cloudflare_zone.waln_uk.id
  setting_id = "rocket_loader"
  value      = "on"
}
