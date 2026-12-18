local helm = import '../../components/helm.libsonnet';
local app = import 'app.json5';
function() (helm) {
  name: app.name + '-crds',
  namespace: app.namespace,
  ociChartURL: 'docker.io/envoyproxy/ai-gateway-crds-helm',
  targetRevision: 'v1.3.0',
  metadata+: { annotations: { 'argocd.argoproj.io/sync-wave': '-2' } },
}
