local stacks = import '../../../terraform/stack-names.json';
local store = 'onepassword-terraform-runner';
local namespace(stack) = 'terraform-runner-' + stack;
local onepasswordProviderStacks = ['apps', 'cloudflare', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'];
local variables(stack) =
  ['state_passphrase'] +
  (if stack == 'zitadel' then ['zitadel_google_idp_client_secret'] else []);
local remoteVariables(stack) = [
  {
    secretKey: variable,
    remoteRef: { key: 'terraform-' + stack, property: variable },
  }
  for variable in variables(stack)
] + (if std.member(['apps', 'aws-sso', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'], stack) then [{
       secretKey: 'zitadel_jwt_profile_json',
       remoteRef: { key: 'opentofu-zitadel-profile', property: 'notesPlain' },
     }] else []) + (if std.member(onepasswordProviderStacks, stack) then [
                      {
                        secretKey: 'onepassword_service_account_token',
                        remoteRef: { key: 'terraform-cloudflare', property: 'onepassword_service_account_token' },
                      },
                    ] else []);
[
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ClusterSecretStore',
    metadata: { name: store },
    spec: {
      conditions: [{ namespaces: [namespace(stack) for stack in stacks] + ['terraform'] }],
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
      data: remoteVariables(stack),
    },
  }
  for stack in stacks
]
