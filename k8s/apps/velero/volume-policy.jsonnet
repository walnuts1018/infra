{
  apiVersion: 'v1',
  kind: 'ConfigMap',
  metadata: {
    name: 'longhorn-snapshots',
    namespace: (import 'app.json5').namespace,
  },
  data: {
    'policy.yaml': std.manifestYamlDoc({
      version: 'v1',
      volumePolicies: [
        {
          conditions: { pvcLabels: { 'biscuit-backup/exclude': 'true' } },
          action: { type: 'skip' },
        },
        {
          conditions: { csi: { driver: 'driver.longhorn.io' } },
          action: { type: 'snapshot' },
        },
      ],
    }),
  },
}
