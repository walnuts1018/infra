{
  apiVersion: 'v1',
  kind: 'PersistentVolumeClaim',
  metadata: {
    name: 'kandev-shared',
    namespace: 'kandev-agents',
    annotations: {
      'argocd.argoproj.io/sync-options': 'Prune=false',
    },
  },
  spec: {
    storageClassName: 'local-path',
    accessModes: ['ReadWriteOnce'],
    resources: {
      requests: {
        storage: '128Gi',
      },
    },
  },
}
