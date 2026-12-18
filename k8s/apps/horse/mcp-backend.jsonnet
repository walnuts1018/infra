local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local registration = import './mcp-registration.libsonnet';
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
          hostname: registration.backendHost,
          port: registration.backendPort,
        },
      }],
    },
  }
