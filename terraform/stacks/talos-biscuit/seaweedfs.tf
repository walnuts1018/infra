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
    "scylla-backup",
    "velero-backup",
  ])

  s3_config = {
    identities = [for name in local.backup_buckets : {
      name = name
      credentials = [{
        accessKey = random_id.access_key[name].hex
        secretKey = random_password.secret_key[name].result
      }]
      actions = [for action in ["List", "Read", "Write", "Tagging"] : "${action}:${name}"]
    }]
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
  ip_addresses    = ["192.168.16.10"]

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
