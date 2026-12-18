local stacks = import '../../../terraform/stack-names.json';
local autoApplyStacks = ['apps', 'aws-sso', 'cloudflare', 'google-cloud', 'horse', 'minio-biscuit', 'netbird', 'seaweedfs', 'stalwart', 'zitadel'];
local enabledStacks = autoApplyStacks + ['mcp-platform'];
local triggers(stack) =
  ['../../../k8s/apps/burrito'] +
  (if stack == 'apps' then ['../../modules/zitadel-oidc-app'] else []) +
  (if std.member(['google-cloud', 'horse'], stack) then ['../../google-common-services.json'] else []) +
  (if stack == 'seaweedfs' then ['../../../k8s/apps/seaweedfs-default/_configs/desired-state.json'] else []) +
  (if std.member(['apps', 'aws-sso', 'horse', 'mcp-platform', 'minio-biscuit', 'netbird', 'stalwart', 'zitadel'], stack) then ['../../zitadel-users.json'] else []);
local onepasswordProviderStacks = ['apps', 'aws-sso', 'cloudflare', 'horse', 'mcp-platform', 'minio-biscuit', 'netbird', 'seaweedfs', 'stalwart', 'zitadel'];
local apiVersion = 'config.terraform.padok.cloud/v1alpha1';
local namespace(stack) = 'terraform-runner-' + stack;
local activeStacks = [stack for stack in stacks if std.member(enabledStacks, stack)];
local runnerEnv(stack) = [
  { name: 'AWS_EC2_METADATA_SERVICE_ENDPOINT', value: 'http://127.0.0.1:9911' },
] + (if std.member(['google-cloud', 'horse'], stack) then [
       { name: 'GOOGLE_APPLICATION_CREDENTIALS', value: '/var/run/google-identity/credentials.json' },
     ] else []) + (if std.member(onepasswordProviderStacks, stack) then [
                     { name: 'OP_CONNECT_HOST', value: 'http://onepassword-connect.onepassword.svc.cluster.local:8080' },
                     { name: 'OP_CONNECT_TOKEN', valueFrom: { secretKeyRef: { name: 'terraform-' + stack + '-provider', key: 'token' } } },
                   ] else []);
local runnerVolumes(stack) = [
  { name: 'tofu-bin', emptyDir: {} },
  {
    name: 'aws-certificate',
    secret: { secretName: 'terraform-' + stack + '-certificate' },
  },
] + (if std.member(['google-cloud', 'horse'], stack) then [
       {
         name: 'google-identity',
         projected: {
           sources: [
             { serviceAccountToken: { audience: 'opentofu-google-cloud', expirationSeconds: 3600, path: 'token' } },
             { secret: { name: 'terraform-' + stack + '-wif', items: [{ key: 'credentials.json', path: 'credentials.json' }] } },
           ],
         },
       },
     ] else []);
local runnerMounts(stack) = [{ name: 'tofu-bin', mountPath: '/runner/bin' }] +
                            if std.member(['google-cloud', 'horse'], stack) then [
                              { name: 'google-identity', mountPath: '/var/run/google-identity', readOnly: true },
                            ] else [];
local awsIdentity(stack) = {
  name: 'aws-identity',
  image: 'public.ecr.aws/rolesanywhere/credential-helper:latest@sha256:0dcc7f1bc7630d3bea5c80b9073ac1e6df8da32d5c1ee5b57b2bae5314647ebf',
  restartPolicy: 'Always',
  command: ['/usr/local/bin/aws_signing_helper'],
  args: [
    'serve',
    '--certificate',
    '/var/run/aws-identity/tls.crt',
    '--private-key',
    '/var/run/aws-identity/tls.key',
    '--trust-anchor-arn',
    '$(TRUST_ANCHOR_ARN)',
    '--profile-arn',
    '$(PROFILE_ARN)',
    '--role-arn',
    '$(ROLE_ARN)',
    '--port',
    '9911',
  ],
  env: [
    {
      name: std.asciiUpper(std.strReplace(field, '-', '_')),
      valueFrom: { secretKeyRef: { name: 'terraform-' + stack + '-aws-identity', key: field } },
    }
    for field in ['trust-anchor-arn', 'profile-arn', 'role-arn']
  ],
  volumeMounts: [{ name: 'aws-certificate', mountPath: '/var/run/aws-identity', readOnly: true }],
  resources: { requests: { cpu: '10m', memory: '32Mi' }, limits: { memory: '128Mi' } },
  securityContext: { allowPrivilegeEscalation: false, capabilities: { drop: ['ALL'] } },
};
local installTofu = {
  name: 'install-tofu',
  image: 'ghcr.io/opentofu/opentofu:1.13.12@sha256:3e0947935fed2fbb8c996e9b299634bb38975b210d53b0bacc7a31dd3db5dd73',
  command: ['/bin/sh', '-c'],
  args: ['version="$(tofu version | head -n 1 | cut -d " " -f 2 | cut -c 2-)"; mkdir -p "/runner/bin/OpenTofu/$version" && cp /usr/local/bin/tofu "/runner/bin/OpenTofu/$version/tofu"'],
  volumeMounts: [{ name: 'tofu-bin', mountPath: '/runner/bin' }],
  resources: { requests: { cpu: '10m', memory: '32Mi' }, limits: { memory: '128Mi' } },
  securityContext: { allowPrivilegeEscalation: false, capabilities: { drop: ['ALL'] } },
};
local tofuImageRef = std.split(std.split(installTofu.image, '@')[0], ':');
local tofuVersion = tofuImageRef[std.length(tofuImageRef) - 1];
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
      opentofu: { enabled: true, version: tofuVersion },
      remediationStrategy: {
        autoApply: std.member(autoApplyStacks, stack),
        applyWithoutPlanArtifact: false,
        onError: { maxRetries: 3 },
      },
      overrideRunnerSpec: {
        serviceAccountName: 'terraform-' + stack,
        podSecurityContext: { runAsNonRoot: true, runAsUser: 65532, runAsGroup: 65532, fsGroup: 65532 },
        securityContext: { allowPrivilegeEscalation: false, capabilities: { drop: ['ALL'] } },
        env: runnerEnv(stack) + [
          { name: 'TF_IN_AUTOMATION', value: 'true' },
          { name: 'TF_INPUT', value: 'false' },
        ],
        initContainers: [installTofu, awsIdentity(stack)],
        envFrom: [{ prefix: 'TF_VAR_', secretRef: { name: 'terraform-' + stack } }],
        volumes: runnerVolumes(stack),
        volumeMounts: runnerMounts(stack),
        extraPlanArgs: ['-lock-timeout=5m'],
        extraApplyArgs: ['-lock-timeout=5m'],
        metadata: { labels: { 'walnuts.dev/terraform-stack': stack } },
      },
    },
  }
  for stack in stacks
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
    },
  }
  for stack in activeStacks
]
