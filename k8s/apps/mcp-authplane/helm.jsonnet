local helm = import '../../components/helm.libsonnet';
local registrations = (import './registrations.libsonnet')(import './resources.libsonnet');
local settings = import './settings.libsonnet';
local app = import 'app.json5';
local secretEnv(name, key) = {
  name: name,
  valueFrom: { secretKeyRef: { name: settings.secretName, key: key } },
};

function() (helm) {
  name: app.name,
  namespace: app.namespace,
  ociChartURL: 'ghcr.io/authplane/charts/authplane',
  targetRevision: '0.4.5',
  valuesObject: {
    fullnameOverride: app.name,
    secrets: {
      existingSecret: settings.secretName,
      dataEncryption: { existingSecret: settings.secretName },
    },
    externalDatabase: {
      existingSecret: settings.secretName,
      existingSecretKey: 'dsn',
    },
    config: {
      server: { issuer: settings.issuer },
      storage: { driver: 'postgres' },
      signing: { key_store: 'postgres_key', algorithm: 'ES256' },
      data_encryption: {
        driver: 'aes_master',
        aes_master: { key_env: 'MCP_AUTHPLANE_MASTER_KEY' },
      },
      dcr: { mode: if std.length(registrations.mintResources) == 0 then 'admin_only' else 'open' },
      cimd: { enabled: std.length(registrations.mintResources) > 0 },
      oauth: { require_scope: true, default_client_scope: std.join(' ', registrations.readScopes) },
      client_credentials: { enabled: false },
      dpop: { enabled: false },
      token_exchange: { enabled: false },
      xaa: { enabled: false },
      oidc: {
        enabled: true,
        issuer: 'https://auth.walnuts.dev',
        display_name: 'ZITADEL',
        redirect_uri: settings.issuer + '/oidc/callback',
        show_local_login: false,
      },
      resources: registrations.mintResources,
    },
    extraEnv: [
      secretEnv('AUTHPLANE_OIDC_CLIENT_ID', 'oidc-client-id'),
      secretEnv('AUTHPLANE_OIDC_CLIENT_SECRET', 'oidc-client-secret'),
    ],
  },
}
