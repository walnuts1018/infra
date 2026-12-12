local stacks = import '../../../terraform/stack-names.json';
local store = 'onepassword-terraform-runner';
local namespace(stack) = 'terraform-runner-' + stack;
local onepasswordStacks = ['apps', 'aws-sso', 'cloudflare', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'];
local variables(stack) =
  ['state_passphrase'] +
  (if std.member(['apps', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'], stack) then ['onepassword_vault'] else []) +
  (if stack == 'horse' then ['google_cloud_billing_account_id'] else []) +
  (if stack == 'zitadel' then ['zitadel_google_idp_client_secret'] else []);
[
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ClusterSecretStore',
    metadata: { name: store },
    spec: {
      conditions: [{ namespaces: [namespace(stack) for stack in stacks] }],
      provider: {
        onepassword: {
          connectHost: 'http://onepassword-connect.onepassword.svc.cluster.local:8080',
          vaults: { 'Terraform Runner': 1 },
          auth: {
            secretRef: {
              connectTokenSecretRef: {
                namespace: 'onepassword',
                name: 'terraform-runner-connect-token',
                key: 'token',
              },
            },
          },
        },
      },
    },
  },
] + [
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: { name: 'terraform-' + stack, namespace: namespace(stack) },
    spec: {
      secretStoreRef: { kind: 'ClusterSecretStore', name: store },
      refreshInterval: '1h',
      target: { name: 'terraform-' + stack },
      data: [
        {
          secretKey: 'TF_VAR_' + variable,
          remoteRef: { key: 'terraform-' + stack, property: variable },
        }
        for variable in variables(stack)
      ] + (if std.member(onepasswordStacks, stack) then [
             {
               secretKey: 'TF_VAR_terraform_vault',
               remoteRef: { key: 'terraform-cloudflare', property: 'terraform_vault' },
             },
             {
               secretKey: 'TF_VAR_onepassword_service_account_token',
               remoteRef: { key: 'terraform-cloudflare', property: 'onepassword_service_account_token' },
             },
           ] else []),
    },
  }
  for stack in stacks
]
