resource "onepassword_item" "kubernetes_oidc" {
  vault    = var.onepassword_vault
  title    = "terraform-oidc-kubernetes"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "radar-client-id"     = { type = "STRING", value = local.radar_oidc_client_id }
        "radar-client-secret" = { type = "CONCEALED", value = coalesce(try(local.radar_oidc_client_secret, null), lookup(var.oidc_client_secrets, "radar-client-secret", null), lookup(local.existing_oidc_client_secrets, "radar-client-secret", null)) }
      }
    }
  }
}

resource "zitadel_project" "kubernetes" {
  org_id                 = local.zitadel_org_id
  name                   = "Kubernetes"
  project_role_assertion = true
}

resource "zitadel_project_role" "kubernetes_cluster_admin" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.kubernetes.id
  role_key     = "cluster-admin"
  display_name = "Kubernetes Cluster Administrator"
}

resource "zitadel_user_grant" "walnuts_kubernetes_cluster_admin" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.kubernetes.id
  user_id    = local.zitadel_human_user_ids.walnuts
  role_keys = [
    zitadel_project_role.kubernetes_cluster_admin.role_key,
    zitadel_project_role.kubernetes_radar_operator.role_key,
  ]
}

resource "zitadel_application_oidc" "kubernetes_cli" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.kubernetes.id
  name       = "Kubernetes CLI"

  redirect_uris               = ["http://localhost"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_DEVICE_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
  post_logout_redirect_uris   = []
  app_type                    = "OIDC_APP_TYPE_NATIVE"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_NONE"
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

resource "zitadel_project_role" "kubernetes_radar_operator" {
  org_id       = local.zitadel_org_id
  project_id   = zitadel_project.kubernetes.id
  role_key     = "radar-operator"
  display_name = "Radar dashboard operator (scoped, non-admin)"
}

output "kubernetes_oidc_project_id" {
  value       = nonsensitive(zitadel_project.kubernetes.id)
  description = "ZITADEL project ID used as the OIDC audience by kube-oidc-proxy"
}

output "kubernetes_oidc_cli_client_id" {
  value       = nonsensitive(zitadel_application_oidc.kubernetes_cli.client_id)
  description = "Public OIDC client ID for Kubernetes CLI device authorization"
}

moved {
  from = zitadel_application_oidc.headlamp
  to   = zitadel_application_oidc.radar
}

resource "zitadel_application_oidc" "radar" {
  org_id     = local.zitadel_org_id
  project_id = zitadel_project.kubernetes.id
  name       = "radar"

  redirect_uris               = ["https://k8s-dashboard.walnuts.dev/auth/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  post_logout_redirect_uris   = ["https://k8s-dashboard.walnuts.dev/"]
  version                     = "OIDC_VERSION_1_0"
  clock_skew                  = "0s"
  dev_mode                    = false
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = true
  id_token_userinfo_assertion = true
}

output "radar_oidc_client_id" {
  value       = local.radar_oidc_client_id
  description = "Client ID for Radar's OIDC login"
}

locals {
  radar_oidc_client_id     = nonsensitive(zitadel_application_oidc.radar.client_id)
  radar_oidc_client_secret = zitadel_application_oidc.radar.client_secret
}
