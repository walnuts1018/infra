resource "random_password" "mcp_grafana_server_token" {
  length  = 48
  special = false
}

resource "onepassword_item" "mcp_grafana_server_token" {
  vault    = var.onepassword_vault
  title    = "terraform-mcp-grafana-server-token"
  category = "password"

  section_map = {
    terraform = {
      field_map = {
        password = {
          type  = "CONCEALED"
          value = random_password.mcp_grafana_server_token.result
        }
      }
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
