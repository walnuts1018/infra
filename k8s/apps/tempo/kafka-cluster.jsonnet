local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
local kafkaCluster = app.name + '-kafka';
{
  apiVersion: 'kafka.strimzi.io/v1',
  kind: 'Kafka',
  metadata: {
    name: kafkaCluster,
    namespace: app.namespace,
    labels: labels(kafkaCluster),
    annotations: {
      'strimzi.io/node-pools': 'enabled',
      'strimzi.io/kraft': 'enabled',
      'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true',
    },
  },
  spec: {
    kafka: {
      version: '4.3.2',
      listeners: [
        {
          name: 'plain',
          port: 9092,
          type: 'internal',
          tls: false,
        },
      ],
      config: {
        'auto.create.topics.enable': false,
        'default.replication.factor': 3,
        'min.insync.replicas': 2,
        'offsets.topic.replication.factor': 3,
        'transaction.state.log.min.isr': 2,
        'transaction.state.log.replication.factor': 3,
        'message.max.bytes': 16000000,
      },
    },
    entityOperator: {
      topicOperator: {},
    },
  },
}
