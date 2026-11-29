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
      persistentvolumeclaims: '9',
      'requests.storage': '512Gi',
    },
  },
}
