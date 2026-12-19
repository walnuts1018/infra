local app = import './app.json5';
local labels = (import '../../components/labels.libsonnet')(app.name);
local settings = import './settings.libsonnet';
{
  apiVersion: 'v1',
  kind: 'Service',
  metadata: { name: app.name, namespace: app.namespace, labels: labels },
  spec: {
    selector: labels,
    ports: [{ name: 'http', port: settings.port, targetPort: 'http' }],
  },
}
