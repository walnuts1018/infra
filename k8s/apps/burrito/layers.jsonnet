local stacks = import '../../../terraform/stack-names.json';
local autoApplyStacks = ['cloudflare', 'google-cloud', 'seaweedfs'];
local enabledStacks = autoApplyStacks + ['aws-sso'];
local triggers(stack) =
  ['../../../k8s/apps/burrito'] +
  (if std.member(['google-cloud', 'horse'], stack) then ['../../google-common-services.json'] else []) +
  (if stack == 'seaweedfs' then ['../../../k8s/apps/seaweedfs-default/_configs/desired-state.json'] else []) +
  (if std.member(['apps', 'aws-sso', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'], stack) then ['../../zitadel-users.json'] else []);
local terraformVaultId = 'l7bcsd62twctvdqj74464hu3c4';
local managedItemsVaultId = 'minkdglb4cfiuu6e3aixrukhba';
local onepasswordProviderStacks = ['apps', 'aws-sso', 'cloudflare', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'];
local onepasswordItemStacks = ['apps', 'horse', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'];
local googleCloudBillingAccountId = '019D78-92E856-0D00FC';
local apiVersion = 'config.terraform.padok.cloud/v1alpha1';
local namespace(stack) = 'terraform-runner-' + stack;
local activeStacks = [stack for stack in stacks if std.member(enabledStacks, stack)];
local vars(stack) =
  (if std.member(onepasswordProviderStacks, stack) then [{ name: 'terraform_vault', value: terraformVaultId }] else []) +
  (if std.member(onepasswordItemStacks, stack) then [{ name: 'onepassword_vault', value: managedItemsVaultId }] else []) +
  (if stack == 'horse' then [{ name: 'google_cloud_billing_account_id', value: googleCloudBillingAccountId }] else []) +
  (if stack == 'seaweedfs' then [{ name: 'seaweedfs_web_identity_token_file', value: '/var/run/infra-identity/seaweedfs' }] else []);
local runnerEnv(stack) = [
  { name: 'AWS_CONFIG_FILE', value: '/home/burrito/.aws/config' },
  { name: 'AWS_PROFILE', value: 'infra-state' },
  { name: 'AWS_EC2_METADATA_DISABLED', value: 'true' },
] + (if std.member(['google-cloud', 'horse'], stack) then [
       { name: 'GOOGLE_APPLICATION_CREDENTIALS', value: '/var/run/google-identity/credentials.json' },
     ] else []);
local runnerVolumes(stack) = [
  {
    name: 'aws-certificate',
    secret: { secretName: 'terraform-' + stack + '-certificate' },
  },
  {
    name: 'aws-config',
    configMap: { name: 'terraform-' + stack + '-aws-config' },
  },
] + (if stack == 'seaweedfs' then [
       {
         name: 'identity',
         projected: {
           sources: [{
             serviceAccountToken: {
               audience: 'sts.seaweedfs.com',
               expirationSeconds: 3600,
               path: 'seaweedfs',
             },
           }],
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
                   ] else []);
local runnerMounts(stack) = [
  { name: 'aws-certificate', mountPath: '/var/run/aws-identity', readOnly: true },
  { name: 'aws-config', mountPath: '/home/burrito/.aws', readOnly: true },
] + (if stack == 'seaweedfs' then [
       { name: 'identity', mountPath: '/var/run/infra-identity', readOnly: true },
     ] else []) + (if std.member(['google-cloud', 'horse'], stack) then [
                     { name: 'google-identity', mountPath: '/var/run/google-identity', readOnly: true },
                   ] else []);
[
  {
    apiVersion: apiVersion,
    kind: 'TerraformRepository',
    metadata: {
      name: 'infra',
      namespace: namespace(stack),
      annotations: { 'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true' },
    },
    spec: {
      repository: { url: 'https://github.com/walnuts1018/infra.git' },
      terraform: { enabled: false },
      opentofu: { enabled: true, version: '1.13.1' },
      remediationStrategy: {
        autoApply: std.member(autoApplyStacks, stack),
        applyWithoutPlanArtifact: false,
      },
      overrideRunnerSpec: {
        imagePullPolicy: 'Always',
        serviceAccountName: 'terraform-' + stack,
        podSecurityContext: { runAsNonRoot: true, runAsUser: 65532, runAsGroup: 65532, fsGroup: 65532 },
        securityContext: { allowPrivilegeEscalation: false, capabilities: { drop: ['ALL'] } },
        env: runnerEnv(stack) + [
          { name: 'TF_IN_AUTOMATION', value: 'true' },
          { name: 'TF_INPUT', value: 'false' },
        ] + [{ name: 'TF_VAR_' + v.name, value: v.value } for v in vars(stack)],
        envFrom: [{ prefix: 'TF_VAR_', secretRef: { name: 'terraform-' + stack } }],
        volumes: runnerVolumes(stack),
        volumeMounts: runnerMounts(stack),
        extraPlanArgs: ['-lock-timeout=5m'],
        extraApplyArgs: ['-lock-timeout=5m'],
        metadata: { labels: { 'walnuts.dev/terraform-stack': stack } },
      },
    },
  }
  for stack in activeStacks
] + [
  {
    apiVersion: apiVersion,
    kind: 'TerraformLayer',
    metadata: {
      name: stack,
      namespace: namespace(stack),
      annotations: {
        'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true',
        'config.terraform.padok.cloud/additionnal-trigger-paths': std.join(',', triggers(stack)),
      },
    },
    spec: {
      repository: { name: 'infra', namespace: namespace(stack) },
      branch: 'main',
      path: 'terraform/stacks/' + stack,
    } + (if std.member(['aws-sso', 'seaweedfs'], stack) then {
      remediationStrategy: {
        autoApply: std.member(autoApplyStacks, stack),
        onError: { maxRetries: 4 },
      },
    } else {}),
  }
  for stack in activeStacks
]
