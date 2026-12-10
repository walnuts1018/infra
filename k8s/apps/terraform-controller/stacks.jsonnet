local stacks = [
  'aws-identity',
  'aws-ses',
  'cloudflare',
  'google-cloud',
  'b2',
  'zitadel',
  'netbird',
  'seaweedfs',
  'secrets',
];
local enabledStacks = [];
local runnerImage = null;
assert std.length(enabledStacks) == 0 || (runnerImage != null && std.length(std.split(runnerImage, '@sha256:')) == 2) : 'Enabled stacks require a verified runner image digest';
[
  {
    apiVersion: 'infra.argoproj-labs.io/v1alpha1',
    kind: 'Terraform',
    metadata: {
      name: stack,
      namespace: 'terraform-' + stack,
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
      interval: '10m',
      retryInterval: '2m',
      suspend: !std.member(enabledStacks, stack),
      approvePlan: if stack == 'aws-identity' then '' else 'auto',
      destroyResourcesOnDeletion: false,
      upgradeOnInit: false,
      storeReadablePlan: 'none',
      enableInventory: false,
      backendConfig: {
        customConfiguration: |||
          backend "s3" {
            bucket       = "walnuts-dev-infra-state-v2"
            key          = "%s/terraform.tfstate"
            region       = "ap-northeast-1"
            profile      = "infra-state"
            encrypt      = true
            use_lockfile = true
          }
        ||| % stack,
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
            envFrom: [{ secretRef: { name: 'terraform-' + stack } }] + (if std.member(['cloudflare', 'netbird'], stack) then [
              { secretRef: { name: 'terraform-' + stack + '-dependencies' } },
            ] else []),
            env: [
              { name: 'AWS_CONFIG_FILE', value: '/home/runner/.aws/config' },
              { name: 'TF_IN_AUTOMATION', value: '1' },
              { name: 'AWS_EC2_METADATA_DISABLED', value: 'true' },
            ] + (if stack == 'seaweedfs' then [
              { name: 'TF_VAR_seaweedfs_web_identity_token_file', value: '/var/run/infra-identity/seaweedfs' },
            ] else []) + (if stack == 'google-cloud' then [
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
            ] else []) + (if stack == 'google-cloud' then [
              {
                name: 'google-identity',
                projected: {
                  sources: [
                    { serviceAccountToken: { audience: 'opentofu-google-cloud', expirationSeconds: 3600, path: 'token' } },
                    { configMap: { name: 'terraform-google-cloud-wif', items: [{ key: 'credentials.json', path: 'credentials.json' }] } },
                  ],
                },
              },
            ] else []),
            volumeMounts: [
              { name: 'aws-certificate', mountPath: '/var/run/aws-identity', readOnly: true },
              { name: 'aws-config', mountPath: '/home/runner/.aws', readOnly: true },
            ] + (if stack == 'seaweedfs' then [
              { name: 'identity', mountPath: '/var/run/infra-identity', readOnly: true },
            ] else []) + (if stack == 'google-cloud' then [
              { name: 'google-identity', mountPath: '/var/run/google-identity', readOnly: true },
            ] else []),
            resources: {
              requests: { cpu: '100m', memory: '256Mi' },
              limits: { memory: '2Gi' },
            },
          },
        },
      },
    },
  }
  for stack in stacks
] + [
  {
    apiVersion: 'v1',
    kind: 'ServiceAccount',
    metadata: { name: 'terraform-' + stack, namespace: 'terraform-' + stack },
  }
  for stack in stacks
] + [
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'RoleBinding',
    metadata: { name: 'terraform-' + stack, namespace: 'terraform-' + stack },
    roleRef: {
      apiGroup: 'rbac.authorization.k8s.io',
      kind: 'ClusterRole',
      name: 'terraform-controller-runner',
    },
    subjects: [{ kind: 'ServiceAccount', name: 'terraform-' + stack, namespace: 'terraform-' + stack }],
  }
  for stack in stacks
]
