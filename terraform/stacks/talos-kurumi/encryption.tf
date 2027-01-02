data "onepassword_vault" "management" {
  name = "k8s-management"
}

data "onepassword_item" "talos_kurumi" {
  vault = data.onepassword_vault.management.uuid
  title = "terraform-talos-kurumi"
}

locals {
  talos_kurumi_fields = {
    for field in flatten([
      for section in data.onepassword_item.talos_kurumi.section : section.field
    ]) : field.label => field.value
  }

  talos_recovery_keys = {
    cake   = local.talos_kurumi_fields["recovery_key_cake"]
    hotate = local.talos_kurumi_fields["recovery_key_hotate"]
    lemon  = local.talos_kurumi_fields["recovery_key_lemon"]
  }

  encryption_patches = {
    for node, recovery in local.talos_recovery_keys : node => join("---\n", [
      for name in ["STATE", "ETCD", "EPHEMERAL", "CRI"] : yamlencode({
        apiVersion = "v1alpha1"
        kind       = "VolumeConfig"
        name       = name
        encryption = {
          provider      = "luks2"
          allowDiscards = name != "STATE"
          keys = [
            {
              slot        = 0
              lockToState = name != "STATE"
              tpm         = { checkSecurebootStatusOnEnroll = true }
            },
            {
              slot = 1
              static = {
                passphrase = recovery
              }
            },
          ]
        }
      })
    ])
  }
}

check "talos_recovery_keys" {
  assert {
    condition = (
      alltrue([for key in local.talos_recovery_keys : can(regex("^[A-Za-z0-9_-]{43,128}$", key))]) &&
      length(distinct(values(local.talos_recovery_keys))) == 3
    )
    error_message = "Provide an independent randomly generated base64url recovery passphrase (at least 32 random bytes, unpadded) per control plane node."
  }
}
