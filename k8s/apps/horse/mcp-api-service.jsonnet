local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
local mcp = import 'mcp-registration.libsonnet';
if !mcp.publishRoute then [] else
  {
    apiVersion: 'v1',
    kind: 'Service',
    metadata: {
      name: mcp.backendServiceName,
      namespace: app.namespace,
      labels: labels(mcp.backendServiceName),
    },
    spec: {
      ports: [{ name: 'mcp', port: mcp.backendPort, targetPort: mcp.backendPort }],
      selector: labels(app.name + '-api'),
      type: 'ClusterIP',
    },
  }
