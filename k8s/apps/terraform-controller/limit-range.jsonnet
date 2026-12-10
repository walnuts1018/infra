{
  apiVersion: 'v1',
  kind: 'LimitRange',
  metadata: {
    name: 'terraform-runner',
    namespace: 'terraform-runner',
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
