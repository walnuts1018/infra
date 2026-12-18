local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local settings = import '../mcp-authplane/settings.libsonnet';
local backend = import './mcp-backend.jsonnet';
local registration = import './mcp-registration.libsonnet';
if !registration.publishRoute then [] else
  {
    apiVersion: 'aigateway.envoyproxy.io/v1beta1',
    kind: 'MCPRoute',
    metadata: { name: 'horse-mcp', namespace: gateway.metadata.namespace },
    spec: {
      parentRefs: [{
        name: gateway.metadata.name,
        namespace: gateway.metadata.namespace,
        group: 'gateway.networking.k8s.io',
        kind: 'Gateway',
        sectionName: 'https',
      }],
      hostnames: [registration.host],
      path: registration.path,
      prefixMode: 'Never',
      backendRefs: [{
        name: backend.metadata.name,
        group: 'gateway.envoyproxy.io',
        kind: 'Backend',
        path: registration.path,
        forwardHeaders: [{ name: 'Authorization' }],
      }],
      securityPolicy: {
        oauth: {
          issuer: settings.issuer,
          audiences: [registration.uri],
          protectedResourceMetadata: {
            resource: registration.uri,
            scopesSupported: registration.readScopes,
          },
        },
      },
    },
  }
