locals {
  pomerium_random_secrets = toset(["shared-secret", "cookie-secret", "database-password"])
}

ephemeral "random_bytes" "pomerium" {
  for_each = local.pomerium_random_secrets
  length   = 32
}

ephemeral "tls_private_key" "pomerium_signing" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "onepassword_item" "pomerium_runtime" {
  for_each = setunion(local.pomerium_random_secrets, toset(["signing-key"]))

  vault               = var.onepassword_vault
  title               = "terraform-runtime-pomerium-${each.key}"
  category            = "password"
  password_wo         = each.key == "signing-key" ? base64encode(ephemeral.tls_private_key.pomerium_signing.private_key_pem) : each.key == "database-password" ? ephemeral.random_bytes.pomerium[each.key].hex : ephemeral.random_bytes.pomerium[each.key].base64
  password_wo_version = 1

  lifecycle {
    prevent_destroy = true
  }
}

removed {
  from = onepassword_item.runtime
  lifecycle {
    destroy = false
  }
}

removed {
  from = onepassword_item.authplane_oidc
  lifecycle {
    destroy = false
  }
}

removed {
  from = zitadel_application_oidc.authplane
  lifecycle {
    destroy = false
  }
}

removed {
  from = zitadel_user_grant.walnuts_mcp_user
  lifecycle {
    destroy = false
  }
}

removed {
  from = zitadel_project_role.mcp_user
  lifecycle {
    destroy = false
  }
}

removed {
  from = zitadel_project.mcp_authorization
  lifecycle {
    destroy = false
  }
}
