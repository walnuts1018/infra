local app = import 'app.json5';
local values = std.parseYaml(importstr 'values.yaml')[0];
[
  {
    apiVersion: 'v1',
    kind: 'LimitRange',
    metadata: {
      name: app.name + '-runner',
      namespace: namespace,
    },
    spec: {
      limits: [{
        type: 'Container',
        defaultRequest: {
          cpu: '100m',
          memory: '192Mi',
        },
        default: {
          memory: '2Gi',
        },
      }],
    },
  }
  for namespace in [app.namespace] + values.runner.namespaces
]
