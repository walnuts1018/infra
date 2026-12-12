local gatewayInternal = import 'gateway-internal.jsonnet';
local gateway = import 'gateway.jsonnet';
{
  apiVersion: 'gateway.envoyproxy.io/v1alpha1',
  kind: 'ClientTrafficPolicy',
  metadata: {
    name: 'enable-http3',
    namespace: gateway.metadata.namespace,
  },
  spec: {
    http3: {},
    headers: {
      lateResponseHeaders: {
        remove: ['Server'],
      },
    },
    targetRefs: [
      {
        group: 'gateway.networking.k8s.io',
        kind: 'Gateway',
        name: gateway.metadata.name,
      },
      {
        group: 'gateway.networking.k8s.io',
        kind: 'Gateway',
        name: gatewayInternal.metadata.name,
      },
    ],
  },
}
