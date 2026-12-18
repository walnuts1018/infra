local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local registration = import './mcp-registration.libsonnet';
local app = import 'app.json5';
if !registration.publishRoute then [] else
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
