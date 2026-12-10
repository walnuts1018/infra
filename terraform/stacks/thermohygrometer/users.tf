resource "zitadel_machine_user" "thermohygrometer_exporter" {
  org_id            = local.zitadel_org_id
  user_name         = "thermohygrometer-exporter"
  name              = "thermohygrometer-exporter"
  access_token_type = "ACCESS_TOKEN_TYPE_JWT"
}

resource "zitadel_machine_key" "thermohygrometer_exporter" {
  org_id          = local.zitadel_org_id
  user_id         = zitadel_machine_user.thermohygrometer_exporter.id
  key_type        = "KEY_TYPE_JSON"
  expiration_date = "9999-12-31T23:59:59Z"
}
