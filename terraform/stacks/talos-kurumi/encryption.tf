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
      for name, kind in merge(
        { for volume in ["STATE", "ETCD", "EPHEMERAL", "CRI"] : volume => "VolumeConfig" },
        { longhorn = "UserVolumeConfig", piraeus-ssd = "RawVolumeConfig" },
        node == "cake" ? { piraeus-system = "RawVolumeConfig" } : {},
        ) : yamlencode({
          apiVersion = "v1alpha1"
          kind       = kind
          name       = name
          encryption = {
            provider      = "luks2"
            allowDiscards = name != "STATE"
            keys = concat([{
              slot        = 0
              lockToState = name != "STATE"
              tpm         = { checkSecurebootStatusOnEnroll = true }
              }], kind == "VolumeConfig" ? [] : [{
              slot   = 1
              static = { passphrase = recovery }
            }])
          }
      })
    ])
  }
}
