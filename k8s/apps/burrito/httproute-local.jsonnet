local gateway = import '../envoy-gateway-class/gateway-internal.jsonnet';
local app = import 'app.json5';
{
  apiVersion: 'gateway.networking.k8s.io/v1',
  kind: 'HTTPRoute',
  metadata: {
    name: app.name + '-local',
    namespace: app.namespace,
  },
  spec: {
    parentRefs: [{
      name: gateway.metadata.name,
      namespace: gateway.metadata.namespace,
      sectionName: 'https',
    }],
    hostnames: ['burrito.local.walnuts.dev'],
    rules: [{
      matches: [{
        path: {
          type: 'PathPrefix',
          value: '/',
        },
      }],
      filters: [{
        type: 'RequestRedirect',
        requestRedirect: {
          scheme: 'https',
          hostname: 'burrito.walnuts.dev',
          statusCode: 302,
        },
      }],
    }],
  },
}
