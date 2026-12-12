local gatewayInternal = import '../envoy-gateway-class/gateway-internal.jsonnet';
local app = import 'app.json5';

{
  apiVersion: 'networking.k8s.io/v1',
  kind: 'NetworkPolicy',
  metadata: {
    name: app.name,
    namespace: app.namespace,
  },
  spec: {
    podSelector: {
      matchLabels: {
        'app.kubernetes.io/name': app.name,
      },
    },
    policyTypes: ['Ingress'],
    ingress: [
      {
        from: [
          {
            namespaceSelector: {
              matchLabels: {
                'kubernetes.io/metadata.name': gatewayInternal.metadata.namespace,
              },
            },
            podSelector: {
              matchLabels: {
                'app.kubernetes.io/component': 'proxy',
                'app.kubernetes.io/managed-by': 'envoy-gateway',
                'app.kubernetes.io/name': 'envoy',
                'gateway.envoyproxy.io/owning-gateway-name': gatewayInternal.metadata.name,
                'gateway.envoyproxy.io/owning-gateway-namespace': gatewayInternal.metadata.namespace,
              },
            },
          },
        ],
        ports: [
          {
            port: 8443,
            protocol: 'TCP',
          },
        ],
      },
    ],
  },
}
