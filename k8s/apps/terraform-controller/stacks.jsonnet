local stacks = import '../../../terraform/stack-names.json';
local enabledStacks = ['cloudflare'];
local terraformVaultId = 'l7bcsd62twctvdqj74464hu3c4';
local managedItemsVaultId = 'minkdglb4cfiuu6e3aixrukhba';
local onepasswordProviderStacks = ['apps', 'aws-sso', 'cloudflare', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'];
local onepasswordItemStacks = ['apps', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'];
local googleCloudBillingAccountId = '019D78-92E856-0D00FC';
local runnerImage = 'ghcr.io/walnuts1018/infra/terraform-runner:v1.0.22@sha256:1f2e7b73342a1eeba323b6b745d457bfa6717a62c25aeb32bcfdbd28d586550b';
assert std.length(enabledStacks) == 0 || (runnerImage != null && std.length(std.split(runnerImage, '@sha256:')) == 2) : 'Enabled stacks require a verified runner image digest';
[
  {
    apiVersion: 'infra.argoproj-labs.io/v1alpha1',
    kind: 'Terraform',
    metadata: {
      name: stack,
      namespace: 'terraform-runner-' + stack,
      annotations: { 'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true' },
    },
    spec: {
      source: {
        git: {
          url: 'https://github.com/walnuts1018/infra.git',
          ref: { branch: 'main' },
        },
        interval: '1m',
      },
      path: './terraform/stacks/' + stack,
      interval: '1h',
      retryInterval: '10m',
      varsFrom: [{
        kind: 'Secret',
        name: 'terraform-' + stack,
        varsKeys: ['state_passphrase'] +
                  (if std.member(onepasswordProviderStacks, stack) then ['onepassword_service_account_token'] else []) +
                  (if stack == 'zitadel' then ['zitadel_google_idp_client_secret'] else []),
      }],
      vars: (if std.member(onepasswordProviderStacks, stack) then [
               { name: 'terraform_vault', value: terraformVaultId },
             ] else []) + (if std.member(onepasswordItemStacks, stack) then [
                             { name: 'onepassword_vault', value: managedItemsVaultId },
                           ] else []) + (if stack == 'horse' then [
                                           { name: 'google_cloud_billing_account_id', value: googleCloudBillingAccountId },
                                         ] else []) + (if stack == 'seaweedfs' then [
                                                         { name: 'seaweedfs_web_identity_token_file', value: '/var/run/infra-identity/seaweedfs' },
                                                       ] else []),
      suspend: !std.member(enabledStacks, stack),
      approvePlan: if std.member(['aws-sso', 'cloudflare'], stack) then '' else 'auto',
      destroyResourcesOnDeletion: false,
      upgradeOnInit: false,
      storeReadablePlan: 'none',
      enableInventory: false,
      backendConfig: {
        customConfiguration: std.format('backend "s3" {\n  bucket = "walnuts-dev-infra-state-v2"\n  key = "%s/terraform.tfstate"\n  region = "ap-northeast-1"\n  profile = "infra-state"\n  encrypt = true\n  use_lockfile = true\n}', [stack]),
      },
      tfstate: {
        forceUnlock: 'no',
        lockTimeout: '5m',
      },
      runner: {
        binary: 'tofu',
        [if runnerImage != null then 'image']: runnerImage,
        alwaysCleanup: true,
        serviceAccountName: 'terraform-' + stack,
        podTemplate: {
          metadata: {
            labels: { 'walnuts.dev/terraform-stack': stack },
          },
          spec: {
            env: [
              { name: 'AWS_CONFIG_FILE', value: '/home/runner/.aws/config' },
              { name: 'AWS_EC2_METADATA_DISABLED', value: 'true' },
            ] + (if std.member(['google-cloud', 'horse'], stack) then [
                   { name: 'GOOGLE_APPLICATION_CREDENTIALS', value: '/var/run/google-identity/credentials.json' },
                 ] else []),
            volumes: [
              {
                name: 'aws-certificate',
                secret: { secretName: 'terraform-' + stack + '-certificate' },
              },
              {
                name: 'aws-config',
                configMap: {
                  name: 'terraform-' + stack + '-aws-config',
                },
              },
            ] + (if stack == 'seaweedfs' then [
                   {
                     name: 'identity',
                     projected: {
                       sources: [
                         {
                           serviceAccountToken: {
                             audience: 'sts.seaweedfs.com',
                             expirationSeconds: 3600,
                             path: 'seaweedfs',
                           },
                         },
                       ],
                     },
                   },
                 ] else []) + (if std.member(['google-cloud', 'horse'], stack) then [
                                 {
                                   name: 'google-identity',
                                   projected: {
                                     sources: [
                                       { serviceAccountToken: { audience: 'opentofu-google-cloud', expirationSeconds: 3600, path: 'token' } },
                                       { configMap: { name: 'terraform-' + stack + '-wif', items: [{ key: 'credentials.json', path: 'credentials.json' }] } },
                                     ],
                                   },
                                 },
                               ] else []),
            volumeMounts: [
              { name: 'aws-certificate', mountPath: '/var/run/aws-identity', readOnly: true },
              { name: 'aws-config', mountPath: '/home/runner/.aws', readOnly: true },
            ] + (if stack == 'seaweedfs' then [
                   { name: 'identity', mountPath: '/var/run/infra-identity', readOnly: true },
                 ] else []) + (if std.member(['google-cloud', 'horse'], stack) then [
                                 { name: 'google-identity', mountPath: '/var/run/google-identity', readOnly: true },
                               ] else []),
          },
        },
      },
    },
  }
  for stack in stacks
]
