local app = import 'app.json5';

{
  apiVersion: 'policy/v1',
  kind: 'PodDisruptionBudget',
  metadata: {
    name: app.name + '-workflow',
    namespace: app.namespace,
  },
  spec: {
    maxUnavailable: 0,
    selector: {
      matchLabels: {
        'app.kubernetes.io/name': app.name + '-workflow',
      },
    },
  },
}
