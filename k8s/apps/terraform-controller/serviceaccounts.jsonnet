local stacks = import '../../../terraform/stack-names.json';
[
  {
    apiVersion: 'v1',
    kind: 'ServiceAccount',
    metadata: {
      name: 'terraform-' + stack,
      namespace: 'terraform-runner',
    },
  }
  for stack in stacks
] + [
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'RoleBinding',
    metadata: {
      name: 'terraform-' + stack,
      namespace: 'terraform-runner',
    },
    roleRef: {
      apiGroup: 'rbac.authorization.k8s.io',
      kind: 'ClusterRole',
      name: 'terraform-controller-runner',
    },
    subjects: [{
      kind: 'ServiceAccount',
      name: 'terraform-' + stack,
      namespace: 'terraform-runner',
    }],
  }
  for stack in stacks
]
