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

output "application_key" {
  value = {
    application_key_id = b2_application_key.biscuit_backup_writer.application_key_id
    application_key    = b2_application_key.biscuit_backup_writer.application_key
    key_name           = b2_application_key.biscuit_backup_writer.key_name
    bucket_ids         = b2_application_key.biscuit_backup_writer.bucket_ids
    capabilities       = b2_application_key.biscuit_backup_writer.capabilities
  }
  sensitive = true
}
