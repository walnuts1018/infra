local storage = import '../../components/storage.libsonnet';
local app = import 'app.json5';
{
  apiVersion: 'postgresql.cnpg.io/v1',
  kind: 'Cluster',
  metadata: {
    name: app.name + '-postgresql',
  },
  spec: {
    affinity: storage.avoidSlowNodeAffinity,
    instances: 1,
    imageCatalogRef: {
      apiGroup: 'postgresql.cnpg.io',
      kind: 'ClusterImageCatalog',
      name: (import '../cloudnative-pg-image-catalog/standard.jsonnet').metadata.name,
      major: 18,
    },
    storage: {
      size: '10Gi',
      storageClass: 'local-path',
    },
    superuserSecret: {
      name: 'superuser-secret',
    },
    bootstrap: {
      initdb: {
        database: 'misskey',
        owner: 'misskey',
        secret: {
          name: (import 'postgres-password.jsonnet').spec.target.name,
        },
      },
    },
    resources: {
      requests: {
        cpu: '12m',
        memory: '600Mi',
      },
      limits: {
        cpu: '2',
        memory: '4Gi',
      },
    },
    plugins: [
      {
        name: 'barman-cloud.cloudnative-pg.io',
        isWALArchiver: true,
        parameters: {
          barmanObjectName: (import 'postgres-backup-objectstore.jsonnet').metadata.name,
        },
      },
    ],
  },
}
