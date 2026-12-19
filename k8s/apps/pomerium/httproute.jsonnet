local app = import './app.json5';
local settings = import './settings.libsonnet';
local gateway = (import '../envoy-gateway-class/gateway.jsonnet').metadata;
local routes = std.filter(function(route) route.enabled, import './routes.libsonnet');
local backend = { name: app.name, port: settings.port };
local route(name, host, rules) = {
  apiVersion: 'gateway.networking.k8s.io/v1',
  kind: 'HTTPRoute',
  metadata: { name: name, namespace: app.namespace },
  spec: {
    parentRefs: [{ name: gateway.name, namespace: gateway.namespace, sectionName: 'https' }],
    hostnames: [host],
    rules: rules,
  },
};
local match(kind, value) = { path: { type: kind, value: value } };
[
  route(app.name + '-auth', settings.authHost, [{
    matches: [match('PathPrefix', '/')],
    backendRefs: [backend],
  }]),
] + [
  route(app.name + '-' + std.strReplace(mcp.host, '.', '-'), mcp.host, [
    {
      matches: [match('Exact', mcp.path)],
      filters: [{
        type: 'RequestHeaderModifier',
        requestHeaderModifier: {
          remove: ['Cookie', 'X-Pomerium-Jwt-Assertion', 'X-Pomerium-Claim-Horse-Zitadel-Subject'],
        },
      }],
      timeouts: { request: '0s', backendRequest: '0s' },
      backendRefs: [backend],
    },
    {
      matches: [
        match('PathPrefix', '/.well-known/oauth-protected-resource'),
        match('Exact', '/.well-known/oauth-authorization-server'),
        match('PathPrefix', '/.pomerium/mcp'),
        match('Exact', '/.pomerium/callback'),
        match('Exact', '/.pomerium/callback/'),
      ],
      backendRefs: [backend],
    },
  ])
  for mcp in routes
]
