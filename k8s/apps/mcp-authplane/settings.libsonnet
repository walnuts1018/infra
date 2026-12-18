{
  publishOAuth: false,
  host: 'mcp-auth.walnuts.dev',
  issuer: 'https://' + self.host,
  jwksURI: self.issuer + '/.well-known/jwks.json',
  databaseHost: 'postgresql-default-rw.databases.svc.cluster.local',
  databaseName: 'mcp_authplane',
  secretName: 'mcp-authplane-config',
}
