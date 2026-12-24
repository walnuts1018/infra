resource "b2_bucket" "legacy_backup" {
  bucket_name = "walnuts-minio-biscuit-backup-81f18e5"
  bucket_type = "allPrivate"

  lifecycle_rules {
    file_name_prefix                                       = ""
    days_from_hiding_to_deleting                           = 30
    days_from_starting_to_canceling_unfinished_large_files = 0
    days_from_uploading_to_hiding                          = 0
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "b2_bucket" "biscuit_backup" {
  bucket_name = "walnuts-biscuit-seaweedfs-backup-81f18e5"
  bucket_type = "allPrivate"

  file_lock_configuration {
    is_file_lock_enabled = true
    default_retention {
      mode = "governance"
      period {
        duration = 14
        unit     = "days"
      }
    }
  }

  lifecycle_rules {
    file_name_prefix                                       = ""
    days_from_hiding_to_deleting                           = 30
    days_from_starting_to_canceling_unfinished_large_files = 2
    days_from_uploading_to_hiding                          = 0
  }

  lifecycle {
    prevent_destroy = true
  }
}

moved {
  from = b2_bucket.minio_biscuit_backup
  to   = b2_bucket.legacy_backup
}
