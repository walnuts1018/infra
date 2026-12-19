removed {
  from = onepassword_item.pomerium_runtime
  lifecycle {
    destroy = false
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
