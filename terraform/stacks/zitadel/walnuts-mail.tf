resource "zitadel_project" "walnuts_mail" {
  org_id                 = zitadel_org.ZITADEL.id
  name                   = "walnuts-mail"
  project_role_assertion = true
  project_role_check     = true
}

resource "zitadel_project_role" "mail_user" {
  org_id       = zitadel_org.ZITADEL.id
  project_id   = zitadel_project.walnuts_mail.id
  role_key     = "mail_user"
  display_name = "Mail User"
}

resource "zitadel_project_role" "mail_system_sender" {
  org_id       = zitadel_org.ZITADEL.id
  project_id   = zitadel_project.walnuts_mail.id
  role_key     = "mail_system_sender"
  display_name = "Mail System Sender"
}

resource "zitadel_project_role" "mail_admin" {
  org_id       = zitadel_org.ZITADEL.id
  project_id   = zitadel_project.walnuts_mail.id
  role_key     = "mail_admin"
  display_name = "Mail Admin"
}

resource "zitadel_application_oidc" "walnuts_mail_web" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.walnuts_mail.id
  name       = "walnuts-mail-web"

  redirect_uris               = ["https://mail.walnuts.dev/auth/callback"]
  post_logout_redirect_uris   = ["https://mail.walnuts.dev/"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  dev_mode                    = false
}

resource "zitadel_application_oidc" "walnuts_mail_native" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.walnuts_mail.id
  name       = "walnuts-mail-native"

  redirect_uris               = ["http://127.0.0.1/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
  app_type                    = "OIDC_APP_TYPE_NATIVE"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_NONE"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  dev_mode                    = true
}

resource "zitadel_application_api" "walnuts_mail_introspect" {
  org_id           = zitadel_org.ZITADEL.id
  project_id       = zitadel_project.walnuts_mail.id
  name             = "walnuts-mail-introspect"
  auth_method_type = "API_AUTH_METHOD_TYPE_BASIC"
}

resource "zitadel_machine_user" "walnuts_mail_metadata_reader" {
  org_id            = zitadel_org.ZITADEL.id
  user_name         = "walnuts-mail-metadata-reader"
  name              = "Walnuts Mail Metadata Reader"
  access_token_type = "ACCESS_TOKEN_TYPE_JWT"
}

resource "zitadel_org_member" "walnuts_mail_metadata_reader" {
  org_id  = zitadel_org.ZITADEL.id
  user_id = zitadel_machine_user.walnuts_mail_metadata_reader.id
  roles   = ["ORG_OWNER_VIEWER"]
}

resource "zitadel_personal_access_token" "walnuts_mail_metadata_reader" {
  org_id          = zitadel_org.ZITADEL.id
  user_id         = zitadel_machine_user.walnuts_mail_metadata_reader.id
  expiration_date = "9999-12-31T23:59:59Z" # 未指定だとAPI既定値との差分でapplyごとに強制再作成されるため明示する。
}

resource "zitadel_machine_user" "mail_grafana" {
  org_id            = zitadel_org.ZITADEL.id
  user_name         = "mail-sender-grafana"
  name              = "Grafana Mail Sender"
  access_token_type = "ACCESS_TOKEN_TYPE_JWT"
}

resource "zitadel_user_grant" "mail_grafana" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.walnuts_mail.id
  user_id    = zitadel_machine_user.mail_grafana.id
  role_keys  = [zitadel_project_role.mail_system_sender.role_key]
}

resource "zitadel_user_metadata" "mail_grafana_from" {
  org_id  = zitadel_org.ZITADEL.id
  user_id = zitadel_machine_user.mail_grafana.id
  key     = "mail_allowed_from"
  value   = "grafana@walnuts.dev"
}

resource "zitadel_personal_access_token" "mail_grafana" {
  org_id          = zitadel_org.ZITADEL.id
  user_id         = zitadel_machine_user.mail_grafana.id
  expiration_date = "9999-12-31T23:59:59Z" # 未指定だとAPI既定値との差分でapplyごとに強制再作成されるため明示する。
}

resource "zitadel_machine_user" "mail_zitadel" {
  org_id            = zitadel_org.ZITADEL.id
  user_name         = "mail-sender-zitadel"
  name              = "ZITADEL Mail Sender"
  access_token_type = "ACCESS_TOKEN_TYPE_JWT"
}

resource "zitadel_user_grant" "mail_zitadel" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.walnuts_mail.id
  user_id    = zitadel_machine_user.mail_zitadel.id
  role_keys  = [zitadel_project_role.mail_system_sender.role_key]
}

resource "zitadel_user_metadata" "mail_zitadel_from" {
  org_id  = zitadel_org.ZITADEL.id
  user_id = zitadel_machine_user.mail_zitadel.id
  key     = "mail_allowed_from"
  value   = "zitadel@walnuts.dev"
}

resource "zitadel_personal_access_token" "mail_zitadel" {
  org_id          = zitadel_org.ZITADEL.id
  user_id         = zitadel_machine_user.mail_zitadel.id
  expiration_date = "9999-12-31T23:59:59Z" # 未指定だとAPI既定値との差分でapplyごとに強制再作成されるため明示する。
}

# ZITADEL自身の送信SMTP認証情報(`mail-zitadel-pat`)をGitOps管理し、PAT更新時に管理画面の手動更新漏れによるメール送信障害を防ぐ。
resource "zitadel_email_provider_smtp" "default" {
  host           = "mx.walnuts.dev:587"
  sender_address = "zitadel@walnuts.dev"
  sender_name    = "ZITADEL"
  tls            = true
  user           = "zitadel@walnuts.dev"
  password       = zitadel_personal_access_token.mail_zitadel.token
  description    = "walnuts-mail SMTP submission"
  set_active     = true
}

resource "zitadel_user_grant" "walnuts_mail_user" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.walnuts_mail.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys  = [zitadel_project_role.mail_user.role_key]
}

resource "onepassword_item" "walnuts_mail_zitadel" {
  vault    = var.onepassword_vault
  title    = "terraform-walnuts-mail-zitadel"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "zitadel-project-id"               = { type = "STRING", value = zitadel_project.walnuts_mail.id }
        "web-oidc-client-id"               = { type = "STRING", value = zitadel_application_oidc.walnuts_mail_web.client_id }
        "web-oidc-client-secret"           = { type = "CONCEALED", value = zitadel_application_oidc.walnuts_mail_web.client_secret }
        "zitadel-introspect-client-id"     = { type = "STRING", value = zitadel_application_api.walnuts_mail_introspect.client_id }
        "zitadel-introspect-client-secret" = { type = "CONCEALED", value = zitadel_application_api.walnuts_mail_introspect.client_secret }
        "mail-metadata-reader-pat"         = { type = "CONCEALED", value = zitadel_personal_access_token.walnuts_mail_metadata_reader.token }
        "mail-grafana-pat"                 = { type = "CONCEALED", value = zitadel_personal_access_token.mail_grafana.token }
        "mail-zitadel-pat"                 = { type = "CONCEALED", value = zitadel_personal_access_token.mail_zitadel.token }
      }
    }
  }
}
