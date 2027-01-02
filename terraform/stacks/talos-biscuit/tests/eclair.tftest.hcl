mock_provider "talos" {}
mock_provider "onepassword" {}
mock_provider "random" {}
mock_provider "tls" {}

variables {
  state_passphrase = "test-dummy-passphrase"
}

run "validate_eclair_patch" {
  command = plan

  assert {
    condition = !strcontains(
      templatefile("${path.module}/patches/eclair.yaml", {
        disk_wwid       = local.eclair_disk_wwid
        disk_size_bytes = local.eclair_disk_size_bytes
      }),
      "$${"
    )
    error_message = "eclair.yaml contains unresolved template placeholders."
  }

  assert {
    condition = alltrue([
      for doc in split("---", templatefile("${path.module}/patches/eclair.yaml", {
        disk_wwid       = local.eclair_disk_wwid
        disk_size_bytes = local.eclair_disk_size_bytes
      })) : can(yamldecode(doc))
    ])
    error_message = "Every YAML document in rendered eclair.yaml must parse cleanly."
  }

  assert {
    condition = anytrue([
      for doc in [
        for raw in split("---", templatefile("${path.module}/patches/eclair.yaml", {
          disk_wwid       = local.eclair_disk_wwid
          disk_size_bytes = local.eclair_disk_size_bytes
        })) : yamldecode(raw) if trimspace(raw) != ""
      ] :
      try(doc.kind, "") == "UserVolumeConfig" &&
      try(doc.name, "") == "seaweedfs-meta" &&
      strcontains(try(doc.provisioning.diskSelector.match, ""), local.eclair_disk_wwid) &&
      strcontains(try(doc.provisioning.diskSelector.match, ""), "${local.eclair_disk_size_bytes}u")
    ])
    error_message = "seaweedfs-meta UserVolumeConfig must reference eclair_disk_wwid and eclair_disk_size_bytes."
  }

  assert {
    condition = anytrue([
      for doc in [
        for raw in split("---", templatefile("${path.module}/patches/eclair.yaml", {
          disk_wwid       = local.eclair_disk_wwid
          disk_size_bytes = local.eclair_disk_size_bytes
        })) : yamldecode(raw) if trimspace(raw) != ""
      ] :
      try(doc.kind, "") == "NetworkDefaultActionConfig" &&
      try(doc.ingress, "") == "block"
    ])
    error_message = "eclair.yaml must keep NetworkDefaultActionConfig ingress blocked by default."
  }

  assert {
    condition = anytrue([
      for doc in [
        for raw in split("---", templatefile("${path.module}/patches/eclair.yaml", {
          disk_wwid       = local.eclair_disk_wwid
          disk_size_bytes = local.eclair_disk_size_bytes
        })) : yamldecode(raw) if trimspace(raw) != ""
      ] :
      try(doc.kind, "") == "NetworkRuleConfig" &&
      try(doc.name, "") == "kubernetes-api" &&
      contains([for rule in try(doc.ingress, []) : try(rule.subnet, "")], "192.168.110.14/32")
    ])
    error_message = "eclair.yaml kubernetes-api rule must permit berry (192.168.110.14/32) for cert-sync."
  }

  assert {
    condition     = !anytrue([for s in jsondecode(file("${path.module}/../../stack-names.json")) : startswith(s, "talos-")])
    error_message = "terraform/stack-names.json must not include talos-* stacks."
  }
}
