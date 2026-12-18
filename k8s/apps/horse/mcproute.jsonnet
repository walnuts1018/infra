local routerApp = import '../agent-router/app.json5';
local routerSettings = import '../agent-router/settings.libsonnet';
local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local authApp = import '../mcp-authplane/app.json5';
local settings = import '../mcp-authplane/settings.libsonnet';
local horseApp = import './app.json5';
local backend = import './mcp-backend.jsonnet';
local registration = import './mcp-registration.libsonnet';
assert !registration.publishRoute || settings.publishOAuth : 'Horse MCP requires public OAuth metadata';
assert !registration.publishRoute || std.all([std.objectHas(routerApp.clusters, cluster) && std.objectHas(authApp.clusters, cluster) for cluster in std.objectFields(horseApp.clusters)]) : 'Horse MCP requires Agent Router and AuthPlane in its cluster';
assert !registration.publishRoute || routerSettings.enableGatewayExtension : 'Horse MCP requires the Agent Router Gateway extension';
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
