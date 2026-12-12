local stacks = import '../../../terraform/stack-names.json';
[
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'RoleBinding',
    metadata: { name: 'burrito-' + stack, namespace: 'terraform-runner-' + stack },
    roleRef: { apiGroup: 'rbac.authorization.k8s.io', kind: 'ClusterRole', name: 'burrito-runner' },
    subjects: [{ kind: 'ServiceAccount', name: 'terraform-' + stack, namespace: 'terraform-runner-' + stack }],
  }
  for stack in stacks
]
