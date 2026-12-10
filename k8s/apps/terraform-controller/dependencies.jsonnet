local app = import 'app.json5';
local dependencies = {
  cloudflare: [
    { name: 'TF_VAR_amazonses_verification_token_walnuts_dev', item: 'terraform-ses', property: 'verification-token' },
    { name: 'TF_VAR_amazonses_dkim_tokens_walnuts_dev', item: 'terraform-ses', property: 'dkim-tokens' },
  ],
  netbird: [
    { name: 'TF_VAR_netbird_oidc_client_id', item: 'terraform-oidc', property: 'netbird-client-id' },
    { name: 'TF_VAR_netbird_oidc_client_secret', item: 'terraform-oidc', property: 'netbird-client-secret' },
  ],
};
[
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: {
      name: 'terraform-' + stack + '-dependencies',
      namespace: app.namespace,
    },
    spec: {
      refreshInterval: '5m',
      secretStoreRef: { name: 'onepassword', kind: 'ClusterSecretStore' },
      target: { name: 'terraform-' + stack + '-dependencies' },
      data: [
        {
          secretKey: dependency.name,
          remoteRef: { key: dependency.item, property: dependency.property },
        }
        for dependency in dependencies[stack]
      ],
    },
  }
  for stack in std.objectFields(dependencies)
]
