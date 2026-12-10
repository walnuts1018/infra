local app = import 'app.json5';
(import '../../components/helm.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  ociChartURL: 'ghcr.io/argoproj-labs/terraform-controller-for-argocd',
  targetRevision: '0.1.0',
  values: (importstr 'values.yaml'),
}
