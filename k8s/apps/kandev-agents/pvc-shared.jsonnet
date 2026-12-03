{
  apiVersion: 'v1',
  kind: 'PersistentVolumeClaim',
  metadata: {
    name: 'kandev-shared-xfs',
    namespace: 'kandev-agents',
    annotations: {
      'argocd.argoproj.io/sync-options': 'Prune=false',
    },
  },
  spec: {
    storageClassName: 'kandev-xfs',
    accessModes: ['ReadWriteOnce'],
    resources: {
      requests: {
        storage: '128Gi',
      },
    },
  },
}
