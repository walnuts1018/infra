removed {
  from = random_password.mcp_grafana_server_token

  lifecycle {
    destroy = true
  }
}

removed {
  from = onepassword_item.mcp_grafana_server_token_secure_note

  lifecycle {
    destroy = false
  }
}
