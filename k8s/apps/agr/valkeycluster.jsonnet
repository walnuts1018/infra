local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
local valkeyCredential = import 'external-secret-valkey.jsonnet';
{
  apiVersion: 'valkey.io/v1alpha1',
  kind: 'ValkeyCluster',
  metadata: {
    name: app.name + '-valkey',
    namespace: app.namespace,
    annotations: {
      'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true',
    },
    labels: labels(app.name + '-valkey'),
  },
  spec: {
    shards: 1,
    replicas: 2,
    users: [
      {
        name: 'default',
        enabled: true,
        permissions: '+@all ~* &*',
        passwordSecret: {
          name: valkeyCredential.spec.target.name,
          keys: ['valkey_password'],
        },
      },
    ],
    exporter: {
      enabled: true,
      resources: {
        requests: { cpu: '5m', memory: '16Mi' },
        limits: { cpu: '20m', memory: '32Mi' },
      },
    },
    resources: {
      requests: { cpu: '10m', memory: '32Mi' },
      limits: { cpu: '50m', memory: '128Mi' },
    },
  },
}
