function(app)
  local worker = (import 'deployment.libsonnet')(app);
  {
    apiVersion: 'keda.sh/v1alpha1',
    kind: 'ScaledObject',
    metadata: {
      name: worker.metadata.name,
      namespace: app.namespace,
      // picca.empty-trashキューが存在せず、v0.0.95イメージもmanifest unknownで起動できないため停止する
      annotations: {
        'autoscaling.keda.sh/paused': 'true',
        'autoscaling.keda.sh/paused-replicas': '0',
      },
    },
    spec: {
      pollingInterval: 5,
      minReplicaCount: 0,
      maxReplicaCount: 2,
      scaleTargetRef: { name: worker.metadata.name },
      triggers: [{
        type: 'rabbitmq',
        metricType: 'AverageValue',
        metadata: { protocol: 'http', queueName: 'picca.empty-trash', mode: 'QueueLength', value: '1' },
        authenticationRef: { name: app.name + '-rabbitmq-worker-auth' },
      }],
    },
  }
