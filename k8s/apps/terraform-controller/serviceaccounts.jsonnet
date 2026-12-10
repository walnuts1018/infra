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
[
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
