local biscuit = import '../../components/biscuit.libsonnet';
local app = import 'app.json5';
(import '../../components/helm.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  chart: 'longhorn',
  repoURL: 'https://charts.longhorn.io',
  targetRevision: '1.12.1',
  valuesObject: std.mergePatch(
    std.parseYaml(importstr 'values.yaml'),
    {
      defaultBackupStore: {
        backupTarget: 's3://' + biscuit.buckets.longhorn + '@' + biscuit.region + '/',
        backupTargetCredentialSecret: (import 'external-secret.jsonnet').spec.target.name,
      },
    }
  ),
}
