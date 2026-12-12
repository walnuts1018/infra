local stacks = import '../../../terraform/stack-names.json';
[
  {
    apiVersion: 'v1',
    kind: 'LimitRange',
    metadata: {
      name: 'terraform-runner',
      namespace: 'terraform-runner-' + stack,
    },
    spec: {
      limits: [{
        type: 'Container',
        defaultRequest: {
          cpu: '100m',
          memory: '192Mi',
        },
        default: {
          memory: '2Gi',
        },
      }],
    },
  }
  for stack in stacks
]
