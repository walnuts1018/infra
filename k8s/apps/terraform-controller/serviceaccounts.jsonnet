local stacks = import '../../../terraform/stack-names.json';
[
  {
    apiVersion: 'v1',
    kind: 'Namespace',
    metadata: {
      name: 'terraform-runner-' + stack,
      annotations: { 'argocd.argoproj.io/sync-wave': '-1' },
    },
  }
  for stack in stacks
] + [
  {
    apiVersion: 'v1',
    kind: 'ServiceAccount',
    metadata: {
      name: 'terraform-' + stack,
      namespace: 'terraform-runner-' + stack,
    },
  }
  for stack in stacks
] + [
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'RoleBinding',
    metadata: {
      name: 'terraform-' + stack,
      namespace: 'terraform-runner-' + stack,
    },
    roleRef: {
      apiGroup: 'rbac.authorization.k8s.io',
      kind: 'ClusterRole',
      name: 'terraform-controller-runner',
    },
    subjects: [{
      kind: 'ServiceAccount',
      name: 'terraform-' + stack,
      namespace: 'terraform-runner-' + stack,
    }],
  }
  for stack in stacks
]
