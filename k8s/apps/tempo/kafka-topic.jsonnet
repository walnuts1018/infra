local app = import 'app.json5';
local labels = import '../../components/labels.libsonnet';
local kafkaCluster = app.name + '-kafka';
{
  apiVersion: 'kafka.strimzi.io/v1',
  kind: 'KafkaTopic',
  metadata: {
    name: 'tempo-traces',
    namespace: app.namespace,
    labels: {
      'strimzi.io/cluster': kafkaCluster,
    } + labels(app.name + '-kafka'),
    annotations: {
      'argocd.argoproj.io/sync-options': 'SkipDryRunOnMissingResource=true',
    },
  },
  spec: {
    partitions: 3,
    replicas: 3,
    config: {
      'cleanup.policy': 'delete',
      'retention.ms': '86400000',
      'min.insync.replicas': '2',
      'max.message.bytes': '16000000',
    },
  },
}
