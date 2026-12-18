local app = import './app.json5';
{
  publishRoute: false,
  host: 'horse.walnuts.dev',
  path: '/mcp',
  origin: 'https://' + self.host,
  uri: self.origin + self.path,
  backendServiceName: app.name + '-mcp',
  backendHost: '%s.%s.svc.cluster.local' % [self.backendServiceName, app.namespace],
  backendPort: 8081,
}
