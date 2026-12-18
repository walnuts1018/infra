local app = import 'app.json5';
(import '../../components/helm.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  chart: 'prometheus-node-exporter',
  repoURL: 'https://prometheus-community.github.io/helm-charts',
  targetRevision: '6.0.1',
  values: (importstr 'values.yaml'),
}
