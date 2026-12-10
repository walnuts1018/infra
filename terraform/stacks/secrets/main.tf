terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.3.1"
    }
  }
}

variable "onepassword_vault" {
  type = string
}

variable "onepassword_service_account_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

provider "onepassword" {
  service_account_token = var.onepassword_service_account_token
}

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

resource "onepassword_item" "runtime" {
  vault    = var.onepassword_vault
  title    = "terraform-runtime"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "agr-database-password" = { type = "CONCEALED", value = random_password.agr_database_password.result }
        "agr-gateway-token" = { type = "CONCEALED", value = random_password.agr_gateway_token.result }
        "agr-redis-password" = { type = "CONCEALED", value = random_password.agr_redis_password.result }
        "agr-learning-admin-gateway-token" = { type = "CONCEALED", value = random_password.agr_learning_admin_gateway_token.result }
        "argo-workflows-database-password" = { type = "CONCEALED", value = random_password.argo_workflows_database_password.result }
        "beast-database-password" = { type = "CONCEALED", value = random_password.beast_database_password.result }
        "beast-media-encryption-key" = { type = "CONCEALED", value = random_id.beast_media_encryption_key.hex }
        "beast-rabbitmq-password" = { type = "CONCEALED", value = random_password.beast_rabbitmq_password.result }
        "beast-staging-encryption-key" = { type = "CONCEALED", value = random_id.beast_staging_encryption_key.hex }
        "coder-database-password" = { type = "CONCEALED", value = random_password.coder_database_password.result }
        "dependency-track-admin-password" = { type = "CONCEALED", value = random_password.dependency_track_admin_password.result }
        "dependency-track-database-password" = { type = "CONCEALED", value = random_password.dependency_track_database_password.result }
        "dependency-track-kek" = { type = "CONCEALED", value = random_id.dependency_track_kek.b64_std }
        "horse-database-password" = { type = "CONCEALED", value = random_password.horse_database_password.result }
        "horse-email-body-encryption-keys" = { type = "CONCEALED", value = "v1:${random_id.horse_email_body_encryption_key.b64_std}" }
        "horse-rabbitmq-password" = { type = "CONCEALED", value = random_password.horse_rabbitmq_password.result }
        "horse-s3-access-key" = { type = "CONCEALED", value = random_password.horse_s3_access_key.result }
        "horse-s3-secret-key" = { type = "CONCEALED", value = random_password.horse_s3_secret_key.result }
        "mcl-playground-database-password" = { type = "CONCEALED", value = random_password.mcl_playground_database_password.result }
        "mcl-playground-rate-limit-secret" = { type = "CONCEALED", value = random_id.mcl_playground_rate_limit_secret.hex }
        "picca-album-capability-keys" = { type = "CONCEALED", value = "v1=${random_id.picca_album_capability_key.b64_url}" }
        "picca-album-capability-active-key-id" = { type = "STRING", value = "v1" }
        "picca-imgproxy-key" = { type = "CONCEALED", value = random_id.picca_imgproxy_key.hex }
        "picca-imgproxy-salt" = { type = "CONCEALED", value = random_id.picca_imgproxy_salt.hex }
        "picca-redis-password" = { type = "CONCEALED", value = random_password.picca_redis_password.result }
        "picca-rabbitmq-password" = { type = "CONCEALED", value = random_password.picca_rabbitmq_password.result }
        "picca-dev-album-capability-keys" = { type = "CONCEALED", value = "v1=${random_id.picca_dev_album_capability_key.b64_url}" }
        "picca-dev-album-capability-active-key-id" = { type = "STRING", value = "v1" }
        "picca-dev-imgproxy-key" = { type = "CONCEALED", value = random_id.picca_dev_imgproxy_key.hex }
        "picca-dev-imgproxy-salt" = { type = "CONCEALED", value = random_id.picca_dev_imgproxy_salt.hex }
        "picca-dev-redis-password" = { type = "CONCEALED", value = random_password.picca_dev_redis_password.result }
        "picca-dev-rabbitmq-password" = { type = "CONCEALED", value = random_password.picca_dev_rabbitmq_password.result }
        "penpot-api-secret-key" = { type = "CONCEALED", value = random_id.penpot_api_secret_key.hex }
        "penpot-database-password" = { type = "CONCEALED", value = random_password.penpot_database_password.result }
        "penpot-redis-password" = { type = "CONCEALED", value = random_password.penpot_redis_password.result }
        "radar-auth-secret" = { type = "CONCEALED", value = random_password.radar_auth_secret.result }
        "visual-regression-tracker-jwt-secret" = { type = "CONCEALED", value = random_password.visual_regression_tracker_jwt_secret.result }
        "visual-regression-tracker-admin-password" = { type = "CONCEALED", value = random_password.visual_regression_tracker_admin_password.result }
        "visual-regression-tracker-admin-api-key" = { type = "CONCEALED", value = random_password.visual_regression_tracker_admin_api_key.result }
      }
    }
  }
}
