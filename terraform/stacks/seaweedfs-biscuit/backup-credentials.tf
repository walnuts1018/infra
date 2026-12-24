resource "onepassword_item" "backup" {
  vault    = var.onepassword_vault
  title    = "terraform-b2"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "b2-application-key"    = { type = "CONCEALED", value = b2_application_key.biscuit_backup_writer.application_key }
        "b2-application-key-id" = { type = "STRING", value = b2_application_key.biscuit_backup_writer.application_key_id }
      }
    }
  }
}

resource "onepassword_item" "backup_runner" {
  vault    = var.terraform_vault
  title    = "biscuit-seaweedfs-b2-backup"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "application_key"    = { type = "CONCEALED", value = b2_application_key.biscuit_backup_writer.application_key }
        "application_key_id" = { type = "STRING", value = b2_application_key.biscuit_backup_writer.application_key_id }
      }
    }
  }
}

resource "onepassword_item" "backup_recovery" {
  vault    = var.terraform_vault
  title    = "biscuit-seaweedfs-b2-recovery"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "application_key"    = { type = "CONCEALED", value = b2_application_key.biscuit_backup_recovery.application_key }
        "application_key_id" = { type = "STRING", value = b2_application_key.biscuit_backup_recovery.application_key_id }
      }
    }
  }
}

resource "onepassword_item" "backup_writer" {
  vault    = var.terraform_vault
  title    = "biscuit-seaweedfs-b2-writer"
  category = "login"

  section_map = {
    terraform = {
      field_map = {
        "application_key"    = { type = "CONCEALED", value = b2_application_key.biscuit_backup_writer.application_key }
        "application_key_id" = { type = "STRING", value = b2_application_key.biscuit_backup_writer.application_key_id }
      }
    }
  }
}
