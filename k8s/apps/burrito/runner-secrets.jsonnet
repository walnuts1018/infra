local stacks = import '../../../terraform/stack-names.json';
local store = 'onepassword-terraform-runner';
local namespace(stack) = 'terraform-runner-' + stack;
local onepasswordProviderStacks = ['apps', 'aws-sso', 'cloudflare', 'horse', 'mcp-platform', 'minio-biscuit', 'netbird', 'seaweedfs', 'stalwart', 'zitadel'];
local variables(stack) =
  ['state_passphrase'] +
  (if stack == 'zitadel' then ['zitadel_google_idp_client_secret'] else []);
local remoteVariables(stack) = [
  {
    secretKey: variable,
    remoteRef: { key: 'terraform-' + stack, property: if stack == 'mcp-platform' then 'password' else variable },
  }
  for variable in variables(stack)
];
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
+ [
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: { name: 'terraform-' + stack + '-provider', namespace: namespace(stack) },
    spec: {
      secretStoreRef: { kind: 'ClusterSecretStore', name: store },
      refreshInterval: '1h',
      target: { name: 'terraform-' + stack + '-provider' },
      data: [{
        secretKey: 'token',
        remoteRef: { key: 'terraform-runner-connect', property: 'token' },
      }],
    },
  }
  for stack in onepasswordProviderStacks
] + [
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: { name: 'terraform-' + stack + '-aws-identity', namespace: namespace(stack) },
    spec: {
      secretStoreRef: { kind: 'ClusterSecretStore', name: store },
      refreshInterval: '1h',
      target: { name: 'terraform-' + stack + '-aws-identity' },
      data: [
        {
          secretKey: field,
          remoteRef: { key: 'terraform-' + stack + '-aws-identity', property: field },
        }
        for field in ['trust-anchor-arn', 'profile-arn', 'role-arn']
      ],
    },
  }
  for stack in stacks
] + [
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: { name: 'terraform-' + stack + '-wif', namespace: namespace(stack) },
    spec: {
      secretStoreRef: { kind: 'ClusterSecretStore', name: store },
      refreshInterval: '1h',
      target: { name: 'terraform-' + stack + '-wif' },
      data: [{
        secretKey: 'credentials.json',
        remoteRef: { key: 'terraform-' + stack + '-wif', property: 'notesPlain' },
      }],
    },
  }
  for stack in ['google-cloud', 'horse']
]
+ [
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: { name: 'seaweedfs-tofu-credentials', namespace: 'terraform' },
    spec: {
      secretStoreRef: { kind: 'ClusterSecretStore', name: store },
      refreshInterval: '1h',
      target: { name: 'seaweedfs-tofu-credentials' },
      data: [
        { secretKey: 'accesskey', remoteRef: { key: 'terraform-provider-seaweedfs-s3', property: 'username' } },
        { secretKey: 'secretkey', remoteRef: { key: 'terraform-provider-seaweedfs-s3', property: 'password' } },
      ],
    },
  },
]
