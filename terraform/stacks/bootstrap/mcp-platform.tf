ephemeral "random_bytes" "mcp_platform_state_passphrase" {
  length = 32
}

resource "onepassword_item" "mcp_platform_state_passphrase" {
  vault               = "njb3qyszkfycix7uosokugaviu"
  title               = "terraform-mcp-platform"
  category            = "password"
  password_wo         = ephemeral.random_bytes.mcp_platform_state_passphrase.hex
  password_wo_version = 1

  lifecycle {
    prevent_destroy = true
  }
}
