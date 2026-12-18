local labels = import '../../components/labels.libsonnet';
local common = import '../../components/network-policy.libsonnet';
local horse = import '../horse/app.json5';
local mcp = import '../horse/mcp-registration.libsonnet';
local app = import './app.json5';
local settings = import './settings.libsonnet';
{
  apiVersion: 'networking.k8s.io/v1',
  kind: 'NetworkPolicy',
  metadata: { name: app.name, namespace: app.namespace },
  spec: {
    podSelector: { matchLabels: labels(app.name) },
    policyTypes: ['Ingress', 'Egress'],
    ingress: [{
      from: [common.envoyGatewayProxy],
      ports: [{ protocol: 'TCP', port: settings.port }],
    }],
    egress: [
      {
        to: [common.kubeDns],
        ports: [{ protocol: 'UDP', port: 53 }, { protocol: 'TCP', port: 53 }],
      },
      {
        to: [{
          namespaceSelector: { matchLabels: { 'kubernetes.io/metadata.name': 'databases' } },
          podSelector: { matchLabels: { 'cnpg.io/cluster': 'postgresql-default', 'cnpg.io/instanceRole': 'primary' } },
        }],
        ports: [{ protocol: 'TCP', port: 5432 }],
      },
      {
        to: [common.envoyGatewayProxy],
        ports: [{ protocol: 'TCP', port: 10443 }],
      },
      {
        to: common.publicInternet,
        ports: [{ protocol: 'TCP', port: 443 }],
      },
    ] + (if mcp.publishRoute then [{
           to: [{
             namespaceSelector: { matchLabels: { 'kubernetes.io/metadata.name': horse.namespace } },
             podSelector: { matchLabels: labels(horse.name + '-api') },
           }],
           ports: [{ protocol: 'TCP', port: mcp.backendPort }],
         }] else []),
  },
}
