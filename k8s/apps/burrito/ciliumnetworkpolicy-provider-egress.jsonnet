local stacks = import '../../../terraform/stack-names.json';
local app = import 'app.json5';
[
  {
    apiVersion: 'cilium.io/v2',
    kind: 'CiliumNetworkPolicy',
    metadata: {
      name: app.name + '-provider-egress',
      namespace: 'terraform-runner-' + stack,
    },
    spec: {
      endpointSelector: {
        matchLabels: {
          'k8s:burrito/component': 'runner',
        },
      },
      egress: [
        {
          toEndpoints: [{
            matchLabels: {
              'k8s:io.kubernetes.pod.namespace': 'onepassword',
              'k8s:app': 'onepassword-connect',
            },
          }],
          toPorts: [{ ports: [{ port: '8080', protocol: 'TCP' }] }],
        },
        {
          toFQDNs: [
            { matchName: 'api.cloudflare.com' },
            { matchName: 'auth.walnuts.dev' },
            { matchName: 'netbird.walnuts.dev' },
            { matchName: 'seaweedfs.walnuts.dev' },
            { matchPattern: '*.amazonaws.com' },
            { matchPattern: '*.*.amazonaws.com' },
            { matchPattern: '*.*.*.amazonaws.com' },
            { matchPattern: '*.*.api.aws' },
            { matchPattern: '*.googleapis.com' },
            { matchPattern: '*.1password.com' },
            { matchPattern: '*.1password.ca' },
            { matchPattern: '*.1password.eu' },
            { matchPattern: '*.backblazeb2.com' },
          ],
          toPorts: [{ ports: [{ port: '443', protocol: 'TCP' }] }],
        },
        {
          toEndpoints: [{
            matchLabels: {
              'k8s:io.kubernetes.pod.namespace': 'envoy-gateway-system',
              'k8s:app.kubernetes.io/component': 'proxy',
              'k8s:app.kubernetes.io/managed-by': 'envoy-gateway',
              'k8s:app.kubernetes.io/name': 'envoy',
              'k8s:gateway.envoyproxy.io/owning-gateway-name': 'envoy-gateway',
              'k8s:gateway.envoyproxy.io/owning-gateway-namespace': 'envoy-gateway-system',
            },
          }],
          toPorts: [{ ports: [{ port: '10443', protocol: 'TCP' }] }],
        },
      ],
    },
  }
  for stack in stacks
]
