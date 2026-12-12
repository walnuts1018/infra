local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local app = import 'app.json5';
{
  apiVersion: 'gateway.networking.k8s.io/v1',
  kind: 'HTTPRoute',
  metadata: {
    name: app.name,
    namespace: app.namespace,
  },
  spec: {
    parentRefs: [
      {
        name: gateway.metadata.name,
        namespace: gateway.metadata.namespace,
      },
    ],
    hostnames: [
      'autoconfig.walnuts.dev',
      'autodiscover.walnuts.dev',
    ],
    rules: [
      {
        backendRefs: [
          {
            kind: 'Service',
            name: (import 'service.jsonnet').metadata.name,
            port: 8080,
            weight: 1,
          },
        ],
        matches: [
          {
            path: {
              type: 'Exact',
              value: '/.well-known/autoconfig/mail/config-v1.1.xml',
            },
          },
          {
            path: {
              type: 'Exact',
              value: '/autodiscover/autodiscover.xml',
            },
          },
          {
            path: {
              type: 'Exact',
              value: '/Autodiscover/Autodiscover.xml',
            },
          },
          {
            path: {
              type: 'Exact',
              value: '/healthz/ready',
            },
          },
        ],
      },
    ],
  },
}
