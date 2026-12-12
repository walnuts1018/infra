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
    tls: { alpnProtocols: ['h2', 'http/1.1'] },
    headers: {
      lateResponseHeaders: {
        remove: ['Server'],
        addIfAbsent: [
          { name: 'Strict-Transport-Security', value: 'max-age=31536000' },
        ],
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
