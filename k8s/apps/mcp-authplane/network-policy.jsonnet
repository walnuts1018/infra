local policy = import '../../components/network-policy.libsonnet';
local app = import 'app.json5';
{
  apiVersion: 'networking.k8s.io/v1',
  kind: 'NetworkPolicy',
  metadata: { name: app.name, namespace: app.namespace },
  spec: {
    podSelector: {
      matchLabels: {
        'app.kubernetes.io/name': 'authplane',
        'app.kubernetes.io/instance': app.name,
      },
    },
    policyTypes: ['Ingress', 'Egress'],
    ingress: [{
      from: [policy.envoyGatewayProxy],
      ports: [{ protocol: 'TCP', port: 9000 }],
    }],
    egress: [
      {
        to: [policy.kubeDns],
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
        to: policy.publicInternet,
        ports: [{ protocol: 'TCP', port: 443 }],
      },
    ],
  },
}
