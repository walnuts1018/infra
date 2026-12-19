local app = import './app.json5';
{
  authHost: 'mcp-auth.walnuts.dev',
  authenticateURL: 'https://' + self.authHost,
  jwksURL: self.authenticateURL + '/.well-known/pomerium/jwks.json',
  idpIssuer: 'https://auth.walnuts.dev',
  secretName: app.name + '-config',
  port: 8080,
  databaseHost: 'postgresql-default-rw.databases.svc.cluster.local',
  databaseName: 'pomerium',
  allowedClientMetadataDomains: [
    'chatgpt.com',
    'gemini.google.com',
    'openai.com',
  ],
}
