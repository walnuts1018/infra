local helm = import '../../components/helm.libsonnet';
local app = import 'app.json5';
function() (helm) {
  name: app.name,
  namespace: app.namespace,
  ociChartURL: 'docker.io/envoyproxy/ai-gateway-helm',
  targetRevision: 'v1.3.0',
  metadata+: { annotations: { 'argocd.argoproj.io/sync-wave': '-1' } },
  valuesObject: {
    controller: {
      fullnameOverride: 'ai-gateway-controller',
      mutatingWebhook: { certManager: { enable: true } },
      mcp: { sessionEncryption: { existingSecret: 'agent-router-session-seed' } },
      fileIDEncryption: { existingSecret: 'agent-router-file-id-seed' },
    },
  },
}
