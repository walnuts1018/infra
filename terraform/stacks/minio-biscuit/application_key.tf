resource "b2_application_key" "legacy_backup" {
  key_name   = "minio-biscuit-backup"
  bucket_ids = [b2_bucket.legacy_backup.id]
  capabilities = [
    "deleteFiles",
    "listBuckets",
    "listFiles",
    "readFiles",
    "writeFiles",
  ]
}

resource "b2_application_key" "biscuit_backup" {
  key_name   = "biscuit-seaweedfs-backup"
  bucket_ids = [b2_bucket.biscuit_backup.id]
  capabilities = [
    "deleteFiles",
    "listBuckets",
    "listFiles",
    "readFiles",
    "writeFiles",
  ]
}

resource "b2_application_key" "biscuit_backup_recovery" {
  key_name   = "biscuit-seaweedfs-backup-recovery"
  bucket_ids = [b2_bucket.biscuit_backup.id]
  capabilities = [
    "bypassGovernance",
    "deleteFiles",
    "listBuckets",
    "listFiles",
    "readBucketRetentions",
    "readFileRetentions",
    "readFiles",
    "writeFiles",
  ]
}

resource "b2_application_key" "biscuit_backup_writer" {
  key_name   = "biscuit-seaweedfs-backup-writer"
  bucket_ids = [b2_bucket.biscuit_backup.id]
  capabilities = [
    "listBuckets",
    "listFiles",
    "readFiles",
    "writeFiles",
  ]
}

moved {
  from = b2_application_key.minio_biscuit_backup
  to   = b2_application_key.legacy_backup
}

output "application_key" {
  value = {
    application_key_id = b2_application_key.biscuit_backup.application_key_id
    application_key    = b2_application_key.biscuit_backup.application_key
    key_name           = b2_application_key.biscuit_backup.key_name
    bucket_ids         = b2_application_key.biscuit_backup.bucket_ids
    capabilities       = b2_application_key.biscuit_backup.capabilities
  }
  sensitive = true
}
