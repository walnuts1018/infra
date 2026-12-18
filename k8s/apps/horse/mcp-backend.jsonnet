local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local app = import 'app.json5';
{
  apiVersion: 'gateway.envoyproxy.io/v1alpha1',
  kind: 'Backend',
  metadata: {
    name: 'horse-mcp-upstream',
    namespace: gateway.metadata.namespace,
  },
  spec: {
    endpoints: [{
      fqdn: {
        hostname: '%s-api.%s.svc.cluster.local' % [app.name, app.namespace],
        port: 8080,
      },
    }],
  },
}
