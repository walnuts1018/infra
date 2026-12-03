resource "random_id" "picca_album_capability_key" {
  byte_length = 32
}

resource "random_id" "picca_dev_album_capability_key" {
  byte_length = 32
}

// imgproxyのIMGPROXY_KEY/IMGPROXY_SALTはhexエンコードされた値である必要があるためrandom_idを使う
resource "random_id" "picca_imgproxy_key" {
  byte_length = 32
}

resource "random_id" "picca_imgproxy_salt" {
  byte_length = 32
}

resource "random_password" "picca_redis_password" {
  length  = 32
  special = false
}

resource "random_password" "picca_rabbitmq_password" {
  length  = 32
  special = false
}

resource "random_id" "picca_dev_imgproxy_key" {
  byte_length = 32
}

resource "random_id" "picca_dev_imgproxy_salt" {
  byte_length = 32
}

resource "random_password" "picca_dev_redis_password" {
  length  = 32
  special = false
}

resource "random_password" "picca_dev_rabbitmq_password" {
  length  = 32
  special = false
}

resource "random_password" "visual_regression_tracker_jwt_secret" {
  length  = 32
  special = false
}

resource "random_password" "visual_regression_tracker_admin_password" {
  length  = 24
  special = false
}

resource "random_password" "visual_regression_tracker_admin_api_key" {
  length  = 32
  special = false
}

resource "random_password" "radar_auth_secret" {
  length  = 64
  special = false
}

resource "random_password" "dependency_track_admin_password" {
  length  = 48
  special = false
}

resource "random_password" "dependency_track_database_password" {
  length  = 48
  special = false
}

resource "random_id" "dependency_track_kek" {
  byte_length = 32
}

resource "random_password" "coder_database_password" {
  length  = 32
  special = false
}

resource "random_password" "kellnr_admin_password" {
  length  = 48
  special = false
}

resource "random_password" "kellnr_admin_token" {
  length  = 48
  special = false
}

resource "random_password" "kandev_admin_password" {
  length  = 48
  special = false
}

resource "random_password" "beast_database_password" {
  length  = 32
  special = false
}

resource "random_password" "beast_rabbitmq_password" {
  length  = 32
  special = false
}

resource "random_id" "beast_staging_encryption_key" {
  byte_length = 32
}

resource "random_id" "beast_media_encryption_key" {
  byte_length = 32
}

resource "random_password" "penpot_database_password" {
  length  = 32
  special = false
}

resource "random_password" "penpot_redis_password" {
  length  = 32
  special = false
}

resource "random_id" "penpot_api_secret_key" {
  byte_length = 64
}

resource "random_password" "horse_database_password" {
  length  = 48
  special = false
}

resource "random_password" "horse_rabbitmq_password" {
  length  = 48
  special = false
}

resource "random_password" "horse_s3_access_key" {
  length  = 20
  special = false
}

resource "random_password" "horse_s3_secret_key" {
  length  = 40
  special = false
}

resource "random_password" "mcl_playground_database_password" {
  length  = 48
  special = false
}

resource "random_password" "agr_database_password" {
  length  = 48
  special = false
}

resource "random_password" "agr_redis_password" {
  length  = 48
  special = false
}

resource "random_password" "agr_gateway_token" {
  length  = 64
  special = false
}

resource "random_password" "agr_learning_admin_gateway_token" {
  length  = 64
  special = false
}

resource "random_password" "argo_workflows_database_password" {
  length  = 48
  special = false
}

resource "random_id" "mcl_playground_rate_limit_secret" {
  byte_length = 32
}

resource "random_id" "horse_email_body_encryption_key" {
  byte_length = 32
}

resource "onepassword_item" "external_secret" {
  vault    = var.vault
  title    = "terraform-external-secrets"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "akvorado-client-id"                       = { type = "STRING", value = var.akvorado_client_id }
        "akvorado-client-secret"                   = { type = "CONCEALED", value = var.akvorado_client_secret }
        "agr-client-id"                            = { type = "STRING", value = var.agr_client_id }
        "agr-client-secret"                        = { type = "CONCEALED", value = var.agr_client_secret }
        "agr-database-password"                    = { type = "CONCEALED", value = random_password.agr_database_password.result }
        "agr-gateway-token"                        = { type = "CONCEALED", value = random_password.agr_gateway_token.result }
        "agr-redis-password"                       = { type = "CONCEALED", value = random_password.agr_redis_password.result }
        "agr-learning-admin-identities"            = { type = "STRING", value = var.agr_learning_admin_identities }
        "agr-learning-admin-gateway-token"         = { type = "CONCEALED", value = random_password.agr_learning_admin_gateway_token.result }
        "argocd-cli-client-id"                     = { type = "STRING", value = var.argocd_cli_client_id }
        "argo-workflows-client-id"                 = { type = "STRING", value = var.argo_workflows_client_id }
        "argo-workflows-client-secret"             = { type = "CONCEALED", value = var.argo_workflows_client_secret }
        "argo-workflows-database-password"         = { type = "CONCEALED", value = random_password.argo_workflows_database_password.result }
        "b2-application-key"                       = { type = "CONCEALED", value = var.b2_application_key }
        "beast-client-id"                          = { type = "STRING", value = var.beast_client_id }
        "beast-client-secret"                      = { type = "CONCEALED", value = var.beast_client_secret }
        "beast-database-password"                  = { type = "CONCEALED", value = random_password.beast_database_password.result }
        "beast-media-encryption-key"               = { type = "CONCEALED", value = random_id.beast_media_encryption_key.hex }
        "beast-rabbitmq-password"                  = { type = "CONCEALED", value = random_password.beast_rabbitmq_password.result }
        "beast-staging-encryption-key"             = { type = "CONCEALED", value = random_id.beast_staging_encryption_key.hex }
        "coder-client-id"                          = { type = "STRING", value = var.coder_client_id }
        "coder-client-secret"                      = { type = "CONCEALED", value = var.coder_client_secret }
        "coder-database-password"                  = { type = "CONCEALED", value = random_password.coder_database_password.result }
        "dependency-track-client-id"               = { type = "STRING", value = var.dependency_track_client_id }
        "dependency-track-admin-password"          = { type = "CONCEALED", value = random_password.dependency_track_admin_password.result }
        "dependency-track-oidc-group"              = { type = "STRING", value = var.dependency_track_oidc_group }
        "dependency-track-database-password"       = { type = "CONCEALED", value = random_password.dependency_track_database_password.result }
        "dependency-track-kek"                     = { type = "CONCEALED", value = random_id.dependency_track_kek.b64_std }
        "hubble-client-id"                         = { type = "STRING", value = var.hubble_client_id }
        "hubble-client-secret"                     = { type = "CONCEALED", value = var.hubble_client_secret }
        "horse-client-id"                          = { type = "STRING", value = var.horse_client_id }
        "horse-client-secret"                      = { type = "CONCEALED", value = var.horse_client_secret }
        "horse-database-password"                  = { type = "CONCEALED", value = random_password.horse_database_password.result }
        "horse-email-body-encryption-keys"         = { type = "CONCEALED", value = "v1:${random_id.horse_email_body_encryption_key.b64_std}" }
        "horse-rabbitmq-password"                  = { type = "CONCEALED", value = random_password.horse_rabbitmq_password.result }
        "horse-s3-access-key"                      = { type = "CONCEALED", value = random_password.horse_s3_access_key.result }
        "horse-s3-secret-key"                      = { type = "CONCEALED", value = random_password.horse_s3_secret_key.result }
        "ipu-client-id"                            = { type = "STRING", value = var.ipu_client_id }
        "ipu-client-secret"                        = { type = "CONCEALED", value = var.ipu_client_secret }
        "longhorn-client-id"                       = { type = "STRING", value = var.longhorn_client_id }
        "longhorn-client-secret"                   = { type = "CONCEALED", value = var.longhorn_client_secret }
        "mcl-playground-database-password"         = { type = "CONCEALED", value = random_password.mcl_playground_database_password.result }
        "mcl-playground-rate-limit-secret"         = { type = "CONCEALED", value = random_id.mcl_playground_rate_limit_secret.hex }
        "webtop-client-id"                         = { type = "STRING", value = var.webtop_client_id }
        "webtop-client-secret"                     = { type = "CONCEALED", value = var.webtop_client_secret }
        "kandev-client-id"                         = { type = "STRING", value = var.kandev_client_id }
        "kandev-client-secret"                     = { type = "CONCEALED", value = var.kandev_client_secret }
        "kandev-admin-email"                       = { type = "STRING", value = "admin@kandev.local" }
        "kandev-admin-password"                    = { type = "CONCEALED", value = random_password.kandev_admin_password.result }
        "kellnr-admin-password"                    = { type = "CONCEALED", value = random_password.kellnr_admin_password.result }
        "kellnr-admin-token"                       = { type = "CONCEALED", value = random_password.kellnr_admin_token.result }
        "netbox-oidc-client-id"                    = { type = "STRING", value = var.netbox_client_id }
        "netbox-oidc-client-secret"                = { type = "CONCEALED", value = var.netbox_client_secret }
        "oekaki-client-id"                         = { type = "STRING", value = var.oekaki_client_id }
        "oekaki-client-secret"                     = { type = "CONCEALED", value = var.oekaki_client_secret }
        "opencost-client-id"                       = { type = "STRING", value = var.opencost_client_id }
        "opencost-client-secret"                   = { type = "CONCEALED", value = var.opencost_client_secret }
        "picca-client-id"                          = { type = "STRING", value = var.picca_client_id }
        "picca-client-secret"                      = { type = "CONCEALED", value = var.picca_client_secret }
        "picca-album-capability-keys"              = { type = "CONCEALED", value = "v1=${random_id.picca_album_capability_key.b64_url}" }
        "picca-album-capability-active-key-id"     = { type = "STRING", value = "v1" }
        "picca-imgproxy-key"                       = { type = "CONCEALED", value = random_id.picca_imgproxy_key.hex }
        "picca-imgproxy-salt"                      = { type = "CONCEALED", value = random_id.picca_imgproxy_salt.hex }
        "picca-redis-password"                     = { type = "CONCEALED", value = random_password.picca_redis_password.result }
        "picca-rabbitmq-password"                  = { type = "CONCEALED", value = random_password.picca_rabbitmq_password.result }
        "picca-dev-client-id"                      = { type = "STRING", value = var.picca_dev_client_id }
        "picca-dev-client-secret"                  = { type = "CONCEALED", value = var.picca_dev_client_secret }
        "picca-dev-album-capability-keys"          = { type = "CONCEALED", value = "v1=${random_id.picca_dev_album_capability_key.b64_url}" }
        "picca-dev-album-capability-active-key-id" = { type = "STRING", value = "v1" }
        "picca-dev-imgproxy-key"                   = { type = "CONCEALED", value = random_id.picca_dev_imgproxy_key.hex }
        "picca-dev-imgproxy-salt"                  = { type = "CONCEALED", value = random_id.picca_dev_imgproxy_salt.hex }
        "picca-dev-redis-password"                 = { type = "CONCEALED", value = random_password.picca_dev_redis_password.result }
        "picca-dev-rabbitmq-password"              = { type = "CONCEALED", value = random_password.picca_dev_rabbitmq_password.result }
        "penpot-client-id"                         = { type = "STRING", value = var.penpot_client_id }
        "penpot-client-secret"                     = { type = "CONCEALED", value = var.penpot_client_secret }
        "penpot-oidc-required-role"                = { type = "STRING", value = "${var.penpot_project_id}:penpot-user" }
        "penpot-api-secret-key"                    = { type = "CONCEALED", value = random_id.penpot_api_secret_key.hex }
        "penpot-database-password"                 = { type = "CONCEALED", value = random_password.penpot_database_password.result }
        "penpot-redis-password"                    = { type = "CONCEALED", value = random_password.penpot_redis_password.result }
        "radar-auth-secret"                        = { type = "CONCEALED", value = random_password.radar_auth_secret.result }
        "radar-client-id"                          = { type = "STRING", value = var.radar_client_id }
        "radar-client-secret"                      = { type = "CONCEALED", value = var.radar_client_secret }
        "shumoku-client-id"                        = { type = "STRING", value = var.shumoku_client_id }
        "shumoku-client-secret"                    = { type = "CONCEALED", value = var.shumoku_client_secret }

        "visual-regression-tracker-jwt-secret"     = { type = "CONCEALED", value = random_password.visual_regression_tracker_jwt_secret.result }
        "visual-regression-tracker-admin-password" = { type = "CONCEALED", value = random_password.visual_regression_tracker_admin_password.result }
        "visual-regression-tracker-admin-api-key"  = { type = "CONCEALED", value = random_password.visual_regression_tracker_admin_api_key.result }
      }
    }
  }
}
