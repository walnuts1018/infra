local app = import 'app.json5';
{
  apiVersion: 'v1',
  kind: 'PersistentVolumeClaim',
  metadata: {
    labels: {
      'recurring-job.longhorn.io/source': 'enabled',
      'recurring-job-group.longhorn.io/biscuit': 'enabled',
    },
    name: app.name + '-server',
    namespace: app.namespace,
  },
  spec: {
    accessModes: ['ReadWriteOnce'],
    storageClassName: 'longhorn',
    resources: {
      requests: {
        storage: '1Gi',
      },
    },
  },
}
