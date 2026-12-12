local app = import 'app.json5';
local gateway = import '../envoy-gateway-class/gateway-internal.jsonnet';
{
  apiVersion: 'gateway.networking.k8s.io/v1',
  kind: 'HTTPRoute',
  metadata: {
    name: app.name,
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
      backendRefs: [{ name: 'burrito-server', port: 80 }],
    }],
  },
}
