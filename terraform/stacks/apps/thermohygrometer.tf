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

resource "zitadel_project" "thermohygrometer" {
  org_id                 = local.zitadel_org_id
  name                   = "thermohygrometer"
  project_role_assertion = false
}

resource "zitadel_project_role" "thermohygrometer_read" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.thermohygrometer.id
  role_key     = "thermohygrometer.read"
  display_name = "Thermohygrometer Read"
}

resource "zitadel_user_grant" "thermohygrometer_exporter_grant" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.thermohygrometer.id
  user_id    = zitadel_machine_user.thermohygrometer_exporter.id
  role_keys  = [zitadel_project_role.thermohygrometer_read.role_key]
}
