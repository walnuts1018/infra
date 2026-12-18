local routerApp = import '../agent-router/app.json5';
local routerSettings = import '../agent-router/settings.libsonnet';
local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local authApp = import '../mcp-authplane/app.json5';
local settings = import '../mcp-authplane/settings.libsonnet';
local horseApp = import './app.json5';
local backend = import './mcp-backend.jsonnet';
local registration = import './mcp-registration.libsonnet';
local allowedTools = [
  'pair_horse_account',
  'get_household_context',
  'search_purchases',
  'get_purchase',
  'list_unmatched_observations',
  'get_settlement',
  'search_items',
  'find_duplicate_candidates',
  'list_pending_reviews',
];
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
        toolSelector: { include: allowedTools },
        forwardHeaders: [{ name: registration.identityHeaders[claim] } for claim in std.objectFields(registration.identityHeaders)],
      }],
      securityPolicy: {
        authorization: {
          defaultAction: 'Deny',
          rules: [{
            source: { jwt: { scopes: registration.readScopes } },
            action: 'Allow',
          }],
        },
        oauth: {
          issuer: settings.issuer,
          audiences: [registration.uri],
          claimToHeaders: [
            { claim: claim, header: registration.identityHeaders[claim] }
            for claim in std.objectFields(registration.identityHeaders)
          ],
          protectedResourceMetadata: {
            resource: registration.uri,
            scopesSupported: registration.readScopes,
          },
        },
      },
    },
  }
