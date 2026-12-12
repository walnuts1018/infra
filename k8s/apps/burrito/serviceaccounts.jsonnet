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
]
