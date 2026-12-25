resource "zitadel_project" "pomerium" {
  org_id                 = zitadel_org.ZITADEL.id
  name                   = "Pomerium"
  project_role_check     = true
  project_role_assertion = true
}

resource "zitadel_project_role" "pomerium_user" {
  org_id       = zitadel_org.ZITADEL.id
  project_id   = zitadel_project.pomerium.id
  role_key     = "pomerium-user"
  display_name = "Pomerium User"
}

resource "zitadel_user_grant" "walnuts_pomerium_user" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.pomerium.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys = [
    zitadel_project_role.pomerium_user.role_key,
  ]
}

resource "zitadel_user_grant" "tawara_ryota_pomerium_user" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.pomerium.id
  user_id    = local.zitadel_human_user_ids.tawara_ryota
  role_keys = [
    zitadel_project_role.pomerium_user.role_key,
  ]
}

resource "zitadel_user_grant" "junya_pomerium_user" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.pomerium.id
  user_id    = local.zitadel_human_user_ids.junya
  role_keys = [
    zitadel_project_role.pomerium_user.role_key,
  ]
}

resource "zitadel_application_oidc" "pomerium" {
  org_id     = zitadel_org.ZITADEL.id
  project_id = zitadel_project.pomerium.id
  name       = "Pomerium"

  redirect_uris               = ["https://mcp-auth.walnuts.dev/oauth2/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {
      base_uri = "https://auth.walnuts.dev/ui/v2/login"
    }
  }
}

resource "onepassword_item" "pomerium_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-pomerium"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "client-id"     = { type = "STRING", value = zitadel_application_oidc.pomerium.client_id }
        "client-secret" = { type = "CONCEALED", value = zitadel_application_oidc.pomerium.client_secret }
      }
    }
  }
}

resource "zitadel_action" "pomerium_subject" {
  org_id          = zitadel_org.ZITADEL.id
  name            = "pomeriumSubject"
  allowed_to_fail = true
  timeout         = "10s"
  script          = <<-EOT
function pomeriumSubject(ctx, api) {
  if (ctx.v1.application.getClientId() !== ${jsonencode(zitadel_application_oidc.pomerium.client_id)}) {
    return;
  }
  const subject = ctx.v1.getUser().id;
  if (typeof subject === "string" && subject.length > 0) {
    api.v1.claims.setClaim("horse_zitadel_subject", subject);
  }
}
  EOT
}
