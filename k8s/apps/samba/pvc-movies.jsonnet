{
  apiVersion: 'v1',
  kind: 'PersistentVolumeClaim',
  metadata: {
    name: 'movies',
    labels: {
      'biscuit-backup/exclude': 'true',
    },
  },
  spec: {
    storageClassName: 'longhorn-single',
    accessModes: [
      'ReadWriteOnce',
    ],
    resources: {
      requests: {
        storage: '248Gi',
      },
    },
  },
}
