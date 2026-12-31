variable "talos_recovery_keys" {
  type = object({
    cake   = string
    hotate = string
    lemon  = string
  })
  sensitive = true
  nullable  = false

  validation {
    condition = (
      alltrue([for key in var.talos_recovery_keys : can(regex("^[A-Za-z0-9_-]{43,128}$", key))]) &&
      length(distinct(values(var.talos_recovery_keys))) == 3
    )
    error_message = "Provide an independent randomly generated base64url recovery passphrase (at least 32 random bytes, unpadded) per control plane node."
  }
}

locals {
  encryption_patches = {
    for node, recovery in var.talos_recovery_keys : node => join("---\n", [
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
