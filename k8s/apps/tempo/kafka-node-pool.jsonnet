local app = import 'app.json5';
local labels = import '../../components/labels.libsonnet';
local kafkaCluster = app.name + '-kafka';

[
  {
    apiVersion: 'kafka.strimzi.io/v1',
    kind: 'KafkaNodePool',
    metadata: {
      name: app.name + '-kafka-controllers',
      namespace: app.namespace,
      labels: {
        'strimzi.io/cluster': kafkaCluster,
      } + labels(app.name + '-kafka'),
      annotations: {
        'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true',
      },
    },
    spec: {
      replicas: 3,
      roles: ['controller'],
      resources: {
        requests: {
          cpu: '100m',
          memory: '512Mi',
        },
        limits: {
          memory: '1Gi',
        },
      },
      storage: {
        type: 'persistent-claim',
        size: '2Gi',
        class: 'longhorn',
        deleteClaim: false,
        kraftMetadata: 'shared',
      },
    },
  },
  {
    apiVersion: 'kafka.strimzi.io/v1',
    kind: 'KafkaNodePool',
    metadata: {
      name: app.name + '-kafka-brokers',
      namespace: app.namespace,
      labels: {
        'strimzi.io/cluster': kafkaCluster,
      } + labels(app.name + '-kafka'),
      annotations: {
        'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true',
      },
    },
    spec: {
      replicas: 3,
      roles: ['broker'],
      resources: {
        requests: {
          cpu: '500m',
          memory: '2Gi',
        },
        limits: {
          memory: '4Gi',
        },
      },
      storage: {
        type: 'persistent-claim',
        size: '20Gi',
        class: 'longhorn',
        deleteClaim: false,
      },
    },
  },
]
