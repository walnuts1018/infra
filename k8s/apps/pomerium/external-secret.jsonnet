local ext = import '../../components/external-secret.libsonnet';
local app = import './app.json5';
local settings = import './settings.libsonnet';
(ext) {
  name: settings.secretName,
  namespace: app.namespace,
  use_suffix: false,
  data: [
    {
      secretKey: secret,
      remoteRef: { key: 'terraform-runtime-pomerium-' + secret, property: 'password' },
    }
    for secret in ['shared-secret', 'cookie-secret', 'signing-key', 'database-password']
  ] + [
    {
      secretKey: key,
      remoteRef: { key: 'terraform-oidc-pomerium', property: key },
    }
    for key in ['client-id', 'client-secret']
  ],
  template_data: {
    SHARED_SECRET: '{{ index . "shared-secret" }}',
    COOKIE_SECRET: '{{ index . "cookie-secret" }}',
    SIGNING_KEY: '{{ index . "signing-key" }}',
    IDP_CLIENT_ID: '{{ index . "client-id" }}',
    IDP_CLIENT_SECRET: '{{ index . "client-secret" }}',
    DATABROKER_STORAGE_CONNECTION_STRING: 'postgresql://%s:{{ index . "database-password" }}@%s:5432/%s?sslmode=require' % [settings.databaseName, settings.databaseHost, settings.databaseName],
  },
}
