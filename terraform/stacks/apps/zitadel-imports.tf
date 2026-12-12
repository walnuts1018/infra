import {
  to = zitadel_project.aerial
  id = "333339106471837764:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_api.aerial_api_server
  id = "333339441898717252:333339106471837764:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.agr
  id = "399549847444652339:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.agr_user
  id = "399549847444652339:agr-user:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.agr
  id = "399549847964746035:399549847444652339:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_agr_user
  id = "399549848317067571:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = module.akvorado.zitadel_project.this
  id = "385243484086337737:${local.zitadel_org_id}"
}

import {
  to = module.akvorado.zitadel_project_role.this[0]
  id = "385243484086337737:akvorado-admin:${local.zitadel_org_id}"
}

import {
  to = module.akvorado.zitadel_application_oidc.this
  id = "385243484572877225:385243484086337737:${local.zitadel_org_id}"
}

import {
  to = module.akvorado.zitadel_user_grant.this[0]
  id = "385243484807758025:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = module.argo_workflows.zitadel_project.this
  id = "400249317161435276:${local.zitadel_org_id}"
}

import {
  to = module.argo_workflows.zitadel_application_oidc.this
  id = "400249318151291797:400249317161435276:${local.zitadel_org_id}"
}

import {
  to = module.beast.zitadel_project.this
  id = "391616443902329228:${local.zitadel_org_id}"
}

import {
  to = module.beast.zitadel_project_role.this[0]
  id = "391616443902329228:beast-user:${local.zitadel_org_id}"
}

import {
  to = module.beast.zitadel_application_oidc.this
  id = "391616444254650414:391616443902329228:${local.zitadel_org_id}"
}

import {
  to = module.beast.zitadel_user_grant.this[0]
  id = "391643700670759308:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = module.coder.zitadel_project.this
  id = "391293690900906311:${local.zitadel_org_id}"
}

import {
  to = module.coder.zitadel_application_oidc.this
  id = "391293691303559495:391293690900906311:${local.zitadel_org_id}"
}

import {
  to = module.coder.zitadel_project_role.this[0]
  id = "391293690900906311:coder-admin:${local.zitadel_org_id}"
}

import {
  to = module.coder.zitadel_user_grant.this[0]
  id = "391492526613200942:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.dependency_track
  id = "400307343964766398:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.dependency_track_user
  id = "400307343964766398:dependency-track-user:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_dependency_track
  id = "400307344971399358:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.dependency_track
  id = "400307344635855765:400307343964766398:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.httpdump
  id = "341715548272329202:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.httpdump_envoy
  id = "341715627427234290:341715548272329202:${local.zitadel_org_id}"
}

import {
  to = module.hubble.zitadel_project.this
  id = "385243484187001257:${local.zitadel_org_id}"
}

import {
  to = module.hubble.zitadel_project_role.this[0]
  id = "385243484187001257:hubble-user:${local.zitadel_org_id}"
}

import {
  to = module.hubble.zitadel_application_oidc.this
  id = "385243484606431433:385243484187001257:${local.zitadel_org_id}"
}

import {
  to = module.hubble.zitadel_user_grant.this[0]
  id = "385243484958752969:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = module.ipu.zitadel_project.this
  id = "385244306220253385:${local.zitadel_org_id}"
}

import {
  to = module.ipu.zitadel_project_role.this[0]
  id = "385244306220253385:viewer:${local.zitadel_org_id}"
}

import {
  to = module.ipu.zitadel_application_oidc.this
  id = "385244306606129577:385244306220253385:${local.zitadel_org_id}"
}

import {
  to = module.ipu.zitadel_user_grant.this[0]
  id = "385244306908119241:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.ipxe_manager
  id = "336650775264493758:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.ipxe_manager_front
  id = "336658504880226460:336650775264493758:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_api.ipxe_manager_api_server
  id = "336650899332006083:336650775264493758:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.kubernetes
  id = "385225927988084784:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.kubernetes_cluster_admin
  id = "385225927988084784:cluster-admin:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_kubernetes_cluster_admin
  id = "385225928776613936:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.kubernetes_cli
  id = "393924905743155286:385225927988084784:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.kubernetes_radar_operator
  id = "385225927988084784:radar-operator:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.radar
  id = "385332731359264827:385225927988084784:${local.zitadel_org_id}"
}

import {
  to = module.longhorn.zitadel_project.this
  id = "385243484069560521:${local.zitadel_org_id}"
}

import {
  to = module.longhorn.zitadel_project_role.this[0]
  id = "385243484069560521:longhorn-admin:${local.zitadel_org_id}"
}

import {
  to = module.longhorn.zitadel_application_oidc.this
  id = "385243484438659273:385243484069560521:${local.zitadel_org_id}"
}

import {
  to = module.longhorn.zitadel_user_grant.this[0]
  id = "385243485009084841:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = module.netbox.zitadel_project.this
  id = "385243484203778473:${local.zitadel_org_id}"
}

import {
  to = module.netbox.zitadel_project_role.this[0]
  id = "385243484203778473:netbox-admin:${local.zitadel_org_id}"
}

import {
  to = module.netbox.zitadel_application_oidc.this
  id = "385243484690317513:385243484203778473:${local.zitadel_org_id}"
}

import {
  to = module.netbox.zitadel_user_grant.this[0]
  id = "385243485025861833:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = module.oekaki.zitadel_project.this
  id = "379396091163967530:${local.zitadel_org_id}"
}

import {
  to = module.oekaki.zitadel_project_role.this[0]
  id = "379396091163967530:oekaki-admin:${local.zitadel_org_id}"
}

import {
  to = module.oekaki.zitadel_application_oidc.this
  id = "385246376193163689:379396091163967530:${local.zitadel_org_id}"
}

import {
  to = module.oekaki.zitadel_user_grant.this[0]
  id = "379396644728275381:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.openchokin
  id = "325476305464197242:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.openchokin_frontend
  id = "325476373009268858:325476305464197242:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_api.openchokin_backend
  id = "325476408660852806:325476305464197242:${local.zitadel_org_id}"
}

import {
  to = module.opencost.zitadel_project.this
  id = "385352712100774265:${local.zitadel_org_id}"
}

import {
  to = module.opencost.zitadel_application_oidc.this
  id = "385352712486649915:385352712100774265:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.penpot
  id = "394104234301194480:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.penpot_user
  id = "394104234301194480:penpot-user:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.penpot
  id = "394104234703847693:394104234301194480:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_penpot
  id = "394104235089723661:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.k1h_penpot
  id = "394215024576430468:394214506697327494:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.akitoshi_penpot
  id = "396537338794147910:396489270912614806:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.n4mlz_penpot
  id = "396537338794082374:396493738936893846:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.picca
  id = "386427299093807522:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.picca_admin
  id = "386427299093807522:picca-admin:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.picca
  id = "386427299479683490:386427299093807522:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_picca
  id = "386427299899113641:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.picca_dev
  id = "388999875519316141:386427299093807522:${local.zitadel_org_id}"
}

import {
  to = module.shumoku.zitadel_project.this
  id = "383952809537569106:${local.zitadel_org_id}"
}

import {
  to = module.shumoku.zitadel_application_oidc.this
  id = "383952809923445074:383952809537569106:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.terrakube
  id = "349881613179420909:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.terrakube_admin
  id = "349881613179420909:admin:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.terrakube_ui
  id = "349881633530184098:349881613179420909:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_terrakube_admin
  id = "349974042268139674:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.thermohygrometer
  id = "375241036420612774:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.thermohygrometer_read
  id = "375241036420612774:thermohygrometer.read:${local.zitadel_org_id}"
}

import {
  to = zitadel_project.warrior
  id = "379396091180745141:${local.zitadel_org_id}"
}

import {
  to = zitadel_project_role.warrior_user
  id = "379396091180745141:warrior-user:${local.zitadel_org_id}"
}

import {
  to = zitadel_application_oidc.warrior
  id = "379396091549909429:379396091180745141:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.walnuts_warrior
  id = "379396644728209845:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = module.webtop.zitadel_project.this
  id = "393366993551491741:${local.zitadel_org_id}"
}

import {
  to = module.webtop.zitadel_project_role.this[0]
  id = "393366993551491741:webtop-user:${local.zitadel_org_id}"
}

import {
  to = module.webtop.zitadel_application_oidc.this
  id = "393366993970921720:393366993551491741:${local.zitadel_org_id}"
}

import {
  to = module.webtop.zitadel_user_grant.this[0]
  id = "393366994356798109:237477703714865517:${local.zitadel_org_id}"
}

import {
  to = zitadel_machine_user.thermohygrometer_exporter
  id = "375322474050486927:false:${local.zitadel_org_id}"
}

import {
  to = zitadel_machine_key.thermohygrometer_exporter
  id = "375331462108414607:375322474050486927:${local.zitadel_org_id}"
}

import {
  to = zitadel_user_grant.thermohygrometer_exporter_grant
  id = "375322491465237135:375322474050486927:${local.zitadel_org_id}"
}
