{
  apiVersion: 'v1',
  kind: 'PersistentVolumeClaim',
  metadata: {
    labels: {
      'recurring-job.longhorn.io/source': 'enabled',
      'recurring-job-group.longhorn.io/biscuit': 'enabled',
    },
    name: 'musics',
  },
  spec: {
    storageClassName: 'longhorn',
    accessModes: [
      'ReadWriteOnce',
    ],
    resources: {
      requests: {
        storage: '40Gi',
      },
    },
  },
}
