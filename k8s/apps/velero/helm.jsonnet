local biscuit = import '../../components/biscuit.libsonnet';
local app = import 'app.json5';
local secret = (import 'external-secret.jsonnet').spec.target.name;
(import '../../components/helm.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  chart: 'velero',
  repoURL: 'https://vmware-tanzu.github.io/helm-charts',
  targetRevision: '12.2.6',
  valuesObject: std.mergePatch(
    std.parseYaml(importstr 'values.yaml'), {
      configuration: {
        backupStorageLocation: [
          {
            name: 'biscuit',
            default: true,
            provider: 'aws',
            bucket: biscuit.buckets.velero,
            caCertRef: { name: secret, key: 'ca.crt' },
            config: {
              s3Url: biscuit.endpoint,
              region: biscuit.region,
              s3ForcePathStyle: 'true',
            },
            credential: { name: secret, key: 'credentials' },
          },
        ],
        volumeSnapshotLocation: [],
      },
    }
  ),
}
