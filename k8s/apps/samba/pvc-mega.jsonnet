{
  apiVersion: 'v1',
  kind: 'PersistentVolumeClaim',
  metadata: {
    labels: {
      'recurring-job.longhorn.io/source': 'enabled',
      'recurring-job-group.longhorn.io/biscuit': 'enabled',
    },
    name: 'mega',
    namespace: (import 'app.json5').namespace,
  },
  spec: {
    storageClassName: 'longhorn-single-encrypted',
    accessModes: [
      'ReadWriteOnce',
    ],
    resources: {
      requests: {
        storage: '224Gi',
      },
    },
  },
}
