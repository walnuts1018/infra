{
  apiVersion: 'v1',
  kind: 'ResourceQuota',
  metadata: {
    name: 'kandev-agents',
    namespace: 'kandev-agents',
  },
  spec: {
    hard: {
      pods: '8',
      persistentvolumeclaims: '17',
      'requests.storage': '640Gi',
    },
  },
}
