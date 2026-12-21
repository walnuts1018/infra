data "onepassword_vault" "management" {
  name = "k8s-management"
}

data "onepassword_vault" "kurumi" {
  name = "kurumi"
}

locals {
  backup_buckets = toset([
    "kurumi-archive",
    "longhorn-backup",
    "misskey-backup",
    "postgres-default-backup",
    "qdrant-backup",
    "scylla-backup",
    "seaweedfs-backup",
    "velero-backup",
  ])

  s3_config = {
    identities = concat([for name in local.backup_buckets : {
      name = name
      credentials = [{
        accessKey = random_id.access_key[name].hex
        secretKey = random_password.secret_key[name].result
      }]
      policyNames = [name]
      }], [{
      name = "biscuit-recovery"
      credentials = [{
        accessKey = random_id.recovery_access_key.hex
        secretKey = random_password.recovery_secret_key.result
      }]
      policyNames = ["biscuit-recovery"]
    }])
    policies = concat([for name in local.backup_buckets : {
      name = name
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Effect   = "Allow"
            Action   = ["s3:GetBucketLocation", "s3:ListBucket", "s3:ListBucketMultipartUploads", "s3:GetBucketVersioning"]
            Resource = ["arn:aws:s3:::${name}"]
          },
          {
            Effect = "Allow"
            Action = concat([
              "s3:GetObject", "s3:GetObjectAttributes", "s3:PutObject", "s3:DeleteObject",
              "s3:GetObjectTagging", "s3:PutObjectTagging", "s3:DeleteObjectTagging",
              "s3:CreateMultipartUpload", "s3:UploadPart", "s3:UploadPartCopy",
              "s3:CompleteMultipartUpload", "s3:AbortMultipartUpload", "s3:ListMultipartUploadParts",
            ], name == "scylla-backup" ? ["s3:PutObjectAcl"] : [])
            Resource = ["arn:aws:s3:::${name}/*"]
          }
        ]
      })
      }], [{
      name = "biscuit-recovery"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Effect = "Allow"
            Action = [
              "s3:GetBucketLocation", "s3:ListBucket", "s3:ListBucketVersions", "s3:ListBucketMultipartUploads",
              "s3:GetBucketVersioning", "s3:PutBucketVersioning",
              "s3:GetLifecycleConfiguration", "s3:PutLifecycleConfiguration",
              "s3:GetEncryptionConfiguration", "s3:PutEncryptionConfiguration",
            ]
            Resource = [for name in local.backup_buckets : "arn:aws:s3:::${name}"]
          },
          {
            Effect = "Allow"
            Action = [
              "s3:GetObject", "s3:GetObjectVersion", "s3:PutObject", "s3:DeleteObjectVersion",
              "s3:GetObjectTagging", "s3:PutObjectTagging",
              "s3:CreateMultipartUpload", "s3:UploadPart", "s3:UploadPartCopy",
              "s3:CompleteMultipartUpload", "s3:AbortMultipartUpload", "s3:ListMultipartUploadParts",
            ]
            Resource = [for name in local.backup_buckets : "arn:aws:s3:::${name}/*"]
          }
        ]
      })
    }])
  }
}

resource "random_id" "recovery_access_key" {
  byte_length = 10
}

resource "random_password" "recovery_secret_key" {
  length  = 40
  special = false
}

resource "onepassword_item" "recovery" {
  vault    = data.onepassword_vault.management.uuid
  title    = "biscuit-s3-recovery"
  category = "secure_note"

  section_map = {
    terraform = {
      field_map = {
        access_key = { type = "STRING", value = random_id.recovery_access_key.hex }
        secret_key = { type = "CONCEALED", value = random_password.recovery_secret_key.result }
        ca_cert    = { type = "STRING", value = tls_self_signed_cert.ca.cert_pem }
        buckets    = { type = "STRING", value = join(",", sort(tolist(local.backup_buckets))) }
        lifecycle = { type = "STRING", value = jsonencode({
          Rules = [
            {
              ID                             = "retain-previous-versions"
              Filter                         = { Prefix = "" }
              Status                         = "Enabled"
              NoncurrentVersionExpiration    = { NoncurrentDays = 1 }
              AbortIncompleteMultipartUpload = { DaysAfterInitiation = 7 }
            },
            {
              ID         = "clean-orphan-markers"
              Filter     = { Prefix = "" }
              Status     = "Enabled"
              Expiration = { ExpiredObjectDeleteMarker = true }
            }
          ]
        }) }
      }
    }
  }
}

resource "random_id" "access_key" {
  for_each    = local.backup_buckets
  byte_length = 10
}

resource "random_password" "secret_key" {
  for_each = local.backup_buckets
  length   = 40
  special  = false
}

resource "random_password" "velero_repository" {
  length  = 48
  special = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "onepassword_item" "client" {
  for_each = local.backup_buckets
  vault    = data.onepassword_vault.kurumi.uuid
  title    = "biscuit-${each.key}"
  category = "secure_note"

  section_map = {
    terraform = {
      field_map = merge({
        access_key = { type = "STRING", value = random_id.access_key[each.key].hex }
        secret_key = { type = "CONCEALED", value = random_password.secret_key[each.key].result }
        ca_cert    = { type = "STRING", value = tls_self_signed_cert.ca.cert_pem }
        }, each.key == "velero-backup" ? {
        repo_password = { type = "CONCEALED", value = random_password.velero_repository.result }
      } : {})
    }
  }
}

resource "tls_private_key" "ca" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"

  lifecycle {
    prevent_destroy = true
  }
}

resource "tls_self_signed_cert" "ca" {
  private_key_pem       = tls_private_key.ca.private_key_pem
  is_ca_certificate     = true
  validity_period_hours = 87600
  allowed_uses          = ["cert_signing", "crl_signing"]

  subject {
    common_name = "biscuit backup CA"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "tls_private_key" "server" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_cert_request" "server" {
  private_key_pem = tls_private_key.server.private_key_pem
  ip_addresses    = ["192.168.16.10", "fd7e:bc2d:5f4a:2300::10"]
  dns_names       = ["biscuit-s3.local.walnuts.dev"]

  subject {
    common_name = "biscuit S3"
  }
}

resource "tls_locally_signed_cert" "server" {
  cert_request_pem      = tls_cert_request.server.cert_request_pem
  ca_private_key_pem    = tls_private_key.ca.private_key_pem
  ca_cert_pem           = tls_self_signed_cert.ca.cert_pem
  validity_period_hours = 17520
  early_renewal_hours   = 4380
  allowed_uses          = ["digital_signature", "server_auth"]
}

resource "onepassword_item" "server" {
  vault    = data.onepassword_vault.management.uuid
  title    = "biscuit-seaweedfs"
  category = "secure_note"

  note_value = jsonencode({
    "config.json"    = base64encode(jsonencode(local.s3_config))
    "buckets"        = base64encode(join(",", sort(tolist(local.backup_buckets))))
    "tls.crt"        = base64encode(tls_locally_signed_cert.server.cert_pem)
    "tls.key"        = base64encode(tls_private_key.server.private_key_pem)
    "sse-kek"        = base64encode(random_bytes.sse["kek"].hex)
    "sse-passphrase" = base64encode(random_bytes.sse["passphrase"].hex)
  })
}

resource "random_bytes" "sse" {
  for_each = toset(["kek", "passphrase"])
  length   = 32

  lifecycle {
    prevent_destroy = true
  }
}
