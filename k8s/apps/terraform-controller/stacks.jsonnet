local app = import 'app.json5';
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
[
  {
    apiVersion: 'infra.argoproj-labs.io/v1alpha1',
    kind: 'Terraform',
    metadata: {
      name: stack,
      namespace: app.namespace,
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
      approvePlan: 'auto',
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
            ] + (if stack == 'seaweedfs' then [
              { name: 'TF_VAR_seaweedfs_web_identity_token_file', value: '/var/run/infra-identity/seaweedfs' },
            ] else []),
            volumes: [
              {
                name: 'identity',
                projected: {
                  sources: [
                    {
                      serviceAccountToken: {
                        audience: 'sts.amazonaws.com',
                        expirationSeconds: 3600,
                        path: 'aws',
                      },
                    },
                  ] + (if stack == 'seaweedfs' then [
                    {
                      serviceAccountToken: {
                        audience: 'sts.seaweedfs.com',
                        expirationSeconds: 3600,
                        path: 'seaweedfs',
                      },
                    },
                  ] else []),
                },
              },
              {
                name: 'aws-config',
                secret: {
                  secretName: 'terraform-' + stack + '-aws-config',
                },
              },
            ],
            volumeMounts: [
              { name: 'identity', mountPath: '/var/run/infra-identity', readOnly: true },
              { name: 'aws-config', mountPath: '/home/runner/.aws', readOnly: true },
            ],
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
    metadata: { name: 'terraform-' + stack, namespace: app.namespace },
  }
  for stack in stacks
] + [
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'RoleBinding',
    metadata: { name: 'terraform-' + stack, namespace: app.namespace },
    roleRef: {
      apiGroup: 'rbac.authorization.k8s.io',
      kind: 'ClusterRole',
      name: 'terraform-controller-runner',
    },
    subjects: [{ kind: 'ServiceAccount', name: 'terraform-' + stack, namespace: app.namespace }],
  }
  for stack in stacks
]
