local app = import './app.json5';
{
  publishRoute: false,
  slug: 'horse',
  displayName: 'Horse',
  host: 'horse.walnuts.dev',
  path: '/mcp',
  origin: 'https://' + self.host,
  uri: self.origin + self.path,
  backendServiceName: app.name + '-mcp',
  backendHost: '%s.%s.svc.cluster.local' % [self.backendServiceName, app.namespace],
  backendPort: 8081,
  identityHeaders: {
    iss: 'x-horse-mcp-issuer',
    sub: 'x-horse-mcp-subject',
    client_id: 'x-horse-mcp-client',
    scope: 'x-horse-mcp-scope',
  },
  readScopes: ['horse:read'],
}
