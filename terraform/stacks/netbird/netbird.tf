resource "netbird_identity_provider" "zitadel" {
  name          = "ZITADEL"
  type          = "zitadel"
  issuer        = "https://auth.walnuts.dev"
  client_id     = local.netbird_oidc_client_id
  client_secret = local.netbird_oidc_secret

}

resource "netbird_account_settings" "default" {
  peer_login_expiration_enabled      = true
  peer_login_expiration              = 1209600 # 14d (14 * 24 * 60 * 60)
  peer_inactivity_expiration_enabled = false
}

resource "netbird_group" "vyos_routers" {
  name = "vyos-routers"
}

resource "netbird_group" "remote_clients" {
  name = "remote-clients"
}

resource "netbird_group" "kubernetes_lan_resources" {
  name = "kubernetes-lan-resources"
}

resource "netbird_network" "kubernetes_lan" {
  name        = "kubernetes-lan"
  description = "LANs reachable through the Kubernetes routing peer"
}

resource "netbird_network_router" "kubernetes_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  peer_groups = [netbird_group.vyos_routers.id]
  enabled     = true
  masquerade  = true
}

resource "netbird_network_resource" "node_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  name        = "kubernetes-node-lan"
  description = "Kubernetes node subnet"
  address     = "192.168.0.0/24"
  groups      = [netbird_group.kubernetes_lan_resources.id]
  enabled     = true
}

resource "netbird_network_resource" "management_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  name        = "management-lan"
  description = "Management subnet"
  address     = "192.168.4.0/24"
  groups      = [netbird_group.kubernetes_lan_resources.id]
  enabled     = true
}

resource "netbird_network_resource" "kubernetes_service_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  name        = "kubernetes-service-lan"
  description = "Kubernetes service subnet"
  address     = "192.168.12.0/24"
  groups      = [netbird_group.kubernetes_lan_resources.id]
  enabled     = true
}

resource "netbird_network_resource" "kubernetes_apiserver_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  name        = "kubernetes-apiserver-lan"
  description = "Kubernetes API server VIP subnet"
  address     = "192.168.13.0/24"
  groups      = [netbird_group.kubernetes_lan_resources.id]
  enabled     = true
}

resource "netbird_network_resource" "berry_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  name        = "berry-lan"
  description = "berry cluster VLAN 110 subnet"
  address     = "192.168.110.0/24"
  groups      = [netbird_group.kubernetes_lan_resources.id]
  enabled     = true
}

resource "netbird_network_resource" "biscuit_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  name        = "biscuit-lan"
  description = "biscuit cluster VLAN 120 subnet"
  address     = "192.168.120.0/24"
  groups      = [netbird_group.kubernetes_lan_resources.id]
  enabled     = true
}

resource "netbird_network_resource" "biscuit_backup_lan" {
  network_id  = netbird_network.kubernetes_lan.id
  name        = "biscuit-backup-lan"
  description = "biscuit backup LoadBalancer subnet"
  address     = "192.168.16.0/24"
  groups      = [netbird_group.kubernetes_lan_resources.id]
  enabled     = true
}

resource "netbird_policy" "remote_clients_to_kubernetes_lan" {
  name        = "remote-clients-to-kubernetes-lan"
  description = "Allow remote NetBird clients to reach the routed Kubernetes LANs"
  enabled     = true

  rule {
    name          = "remote-clients-to-kubernetes-lan"
    action        = "accept"
    bidirectional = true
    enabled       = true
    protocol      = "all"
    sources       = [netbird_group.remote_clients.id]
    destinations  = [netbird_group.kubernetes_lan_resources.id]
  }
}

resource "netbird_group" "dev_workstation" {
  name = "dev-workstation"
}

resource "netbird_policy" "remote_clients_to_dev_workstation" {
  name        = "remote-clients-to-dev-workstation"
  description = "Allow remote clients to connect to the dev workstation via RDP, SSH, and dev ports"
  enabled     = true

  rule {
    name          = "all"
    action        = "accept"
    bidirectional = false
    enabled       = true
    protocol      = "all"
    sources       = [netbird_group.remote_clients.id]
    destinations  = [netbird_group.dev_workstation.id]
  }
}

resource "netbird_setup_key" "vyos_router" {
  name                   = "vyos-routing-peer"
  type                   = "one-off"
  expiry_seconds         = 86400
  allow_extra_dns_labels = false
  auto_groups            = [netbird_group.vyos_routers.id]
  ephemeral              = false
  revoked                = true
  usage_limit            = 1
}

resource "netbird_setup_key" "dev_workstation" {
  name                   = "dev-workstation"
  type                   = "one-off"
  expiry_seconds         = 86400
  allow_extra_dns_labels = false
  auto_groups = [
    netbird_group.remote_clients.id,
    netbird_group.dev_workstation.id,
  ]
  ephemeral   = false
  revoked     = false
  usage_limit = 1
}
