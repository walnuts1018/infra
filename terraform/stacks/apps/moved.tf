moved {
  from = onepassword_item.akvorado_oidc
  to   = module.akvorado.onepassword_item.this
}

moved {
  from = zitadel_project.akvorado
  to   = module.akvorado.zitadel_project.this
}

moved {
  from = zitadel_project_role.akvorado_admin
  to   = module.akvorado.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.akvorado
  to   = module.akvorado.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_akvorado
  to   = module.akvorado.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.argo_workflows_oidc
  to   = module.argo_workflows.onepassword_item.this
}

moved {
  from = zitadel_project.argo_workflows
  to   = module.argo_workflows.zitadel_project.this
}

moved {
  from = zitadel_application_oidc.argo_workflows
  to   = module.argo_workflows.zitadel_application_oidc.this
}

moved {
  from = onepassword_item.beast_oidc
  to   = module.beast.onepassword_item.this
}

moved {
  from = zitadel_project.beast
  to   = module.beast.zitadel_project.this
}

moved {
  from = zitadel_project_role.beast_user
  to   = module.beast.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.beast
  to   = module.beast.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_beast_user
  to   = module.beast.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.coder_oidc
  to   = module.coder.onepassword_item.this
}

moved {
  from = zitadel_project.coder
  to   = module.coder.zitadel_project.this
}

moved {
  from = zitadel_application_oidc.coder
  to   = module.coder.zitadel_application_oidc.this
}

moved {
  from = zitadel_project_role.coder_admin
  to   = module.coder.zitadel_project_role.this[0]
}

moved {
  from = zitadel_user_grant.walnuts_coder
  to   = module.coder.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.hubble_oidc
  to   = module.hubble.onepassword_item.this
}

moved {
  from = zitadel_project.hubble
  to   = module.hubble.zitadel_project.this
}

moved {
  from = zitadel_project_role.hubble_user
  to   = module.hubble.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.hubble
  to   = module.hubble.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_hubble
  to   = module.hubble.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.ipu_oidc
  to   = module.ipu.onepassword_item.this
}

moved {
  from = zitadel_project.ipu_oauth2_proxy
  to   = module.ipu.zitadel_project.this
}

moved {
  from = zitadel_project_role.ipu_viewer
  to   = module.ipu.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.ipu_oauth2_proxy_app
  to   = module.ipu.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_ipu_viewer
  to   = module.ipu.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.longhorn_oidc
  to   = module.longhorn.onepassword_item.this
}

moved {
  from = zitadel_project.longhorn
  to   = module.longhorn.zitadel_project.this
}

moved {
  from = zitadel_project_role.longhorn_admin
  to   = module.longhorn.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.longhorn
  to   = module.longhorn.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_longhorn
  to   = module.longhorn.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.netbox_oidc
  to   = module.netbox.onepassword_item.this
}

moved {
  from = zitadel_project.netbox
  to   = module.netbox.zitadel_project.this
}

moved {
  from = zitadel_project_role.netbox_admin
  to   = module.netbox.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.netbox
  to   = module.netbox.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_netbox
  to   = module.netbox.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.oekaki_oidc
  to   = module.oekaki.onepassword_item.this
}

moved {
  from = zitadel_project.oekaki
  to   = module.oekaki.zitadel_project.this
}

moved {
  from = zitadel_project_role.oekaki_admin
  to   = module.oekaki.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.oekaki
  to   = module.oekaki.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_oekaki
  to   = module.oekaki.zitadel_user_grant.this[0]
}

moved {
  from = onepassword_item.opencost_oidc
  to   = module.opencost.onepassword_item.this
}

moved {
  from = zitadel_project.opencost
  to   = module.opencost.zitadel_project.this
}

moved {
  from = zitadel_application_oidc.opencost
  to   = module.opencost.zitadel_application_oidc.this
}

moved {
  from = onepassword_item.shumoku_oidc
  to   = module.shumoku.onepassword_item.this
}

moved {
  from = zitadel_project.shumoku
  to   = module.shumoku.zitadel_project.this
}

moved {
  from = zitadel_application_oidc.shumoku
  to   = module.shumoku.zitadel_application_oidc.this
}

moved {
  from = onepassword_item.webtop_oidc
  to   = module.webtop.onepassword_item.this
}

moved {
  from = zitadel_project.webtop
  to   = module.webtop.zitadel_project.this
}

moved {
  from = zitadel_project_role.webtop_user
  to   = module.webtop.zitadel_project_role.this[0]
}

moved {
  from = zitadel_application_oidc.webtop
  to   = module.webtop.zitadel_application_oidc.this
}

moved {
  from = zitadel_user_grant.walnuts_webtop_user
  to   = module.webtop.zitadel_user_grant.this[0]
}
