local service = import './api-service.jsonnet';
{
  publishRoute: false,
  slug: 'horse',
  displayName: 'Horse',
  host: 'horse.walnuts.dev',
  path: '/mcp',
  origin: 'https://' + self.host,
  uri: self.origin + self.path,
  backendHost: '%s.%s.svc.cluster.local' % [service.metadata.name, service.metadata.namespace],
  backendPort: service.spec.ports[0].port,
  linkSecretName: 'horse-mcp-account-link',
  readScopes: ['horse:read'],
  privateScopes: ['horse:link'],
}
