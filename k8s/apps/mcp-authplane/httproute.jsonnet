local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local settings = import './settings.libsonnet';
local app = import 'app.json5';
if !settings.publishOAuth then [] else
  {
    apiVersion: 'gateway.networking.k8s.io/v1',
    kind: 'HTTPRoute',
    metadata: { name: app.name, namespace: app.namespace },
    spec: {
      parentRefs: [{ name: gateway.metadata.name, namespace: gateway.metadata.namespace, sectionName: 'https' }],
      hostnames: [settings.host],
      rules: [{
        matches: [{ path: { type: 'PathPrefix', value: '/' } }],
        backendRefs: [{ name: app.name, port: 9000 }],
      }],
    },
  }
