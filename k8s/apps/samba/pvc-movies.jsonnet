{
  apiVersion: 'v1',
  kind: 'PersistentVolumeClaim',
  metadata: {
    labels: {
      'recurring-job.longhorn.io/source': 'enabled',
      'recurring-job-group.longhorn.io/biscuit': 'enabled',
    },
    name: 'movies',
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
