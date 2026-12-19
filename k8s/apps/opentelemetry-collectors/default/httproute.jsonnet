local gateway = import '../../envoy-gateway-class/gateway-internal.jsonnet';
local app = import '../app.json5';
{
  apiVersion: 'gateway.networking.k8s.io/v1',
  kind: 'HTTPRoute',
  metadata: {
    name: 'otlp-remote',
    namespace: app.namespace,
  },
  spec: {
    parentRefs: [{
      name: gateway.metadata.name,
      namespace: gateway.metadata.namespace,
      sectionName: 'https',
    }],
    hostnames: ['otlp.local.walnuts.dev'],
    rules: [{
      backendRefs: [{
        name: 'default-collector',
        port: 4319,
      }],
    }],
  },
}
