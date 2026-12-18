local ext = import '../../components/external-secret.libsonnet';
local settings = import './settings.libsonnet';
local app = import 'app.json5';
local runtimeSecret(name) = {
  secretKey: name,
  remoteRef: {
    key: 'terraform-runtime-mcp-authplane-' + name,
    property: 'password',
  },
};

(ext) {
  name: settings.secretName,
  namespace: app.namespace,
  use_suffix: false,
  data: std.map(runtimeSecret, ['session-secret', 'admin-api-key', 'master-key', 'database-password']) + [
    {
      secretKey: 'oidc-client-id',
      remoteRef: { key: 'terraform-oidc-mcp-authplane', property: 'client-id' },
    },
    {
      secretKey: 'oidc-client-secret',
      remoteRef: { key: 'terraform-oidc-mcp-authplane', property: 'client-secret' },
    },
  ],
  template_data: {
    'session-secret': '{{ index . "session-secret" }}',
    'admin-api-key': '{{ index . "admin-api-key" }}',
    'aes-master-key': '{{ index . "master-key" }}',
    'oidc-client-id': '{{ index . "oidc-client-id" }}',
    'oidc-client-secret': '{{ index . "oidc-client-secret" }}',
    dsn: 'postgresql://%s:{{ index . "database-password" }}@%s:5432/%s?sslmode=require' % [settings.databaseName, settings.databaseHost, settings.databaseName],
  },
}
