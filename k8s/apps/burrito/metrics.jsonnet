local app = import 'app.json5';
local collector = import '../opentelemetry-collectors/app.json5';
{
  apiVersion: 'monitoring.coreos.com/v1',
  kind: 'ServiceMonitor',
  metadata: {
    name: app.name,
    namespace: collector.namespace,
    labels: (import '../../components/labels.libsonnet')(app.name),
  },
  spec: {
    namespaceSelector: { matchNames: [app.namespace] },
    selector: { matchLabels: { 'app.kubernetes.io/name': 'burrito-controllers' } },
    endpoints: [{ port: 'metrics', path: '/metrics' }],
  },
}
