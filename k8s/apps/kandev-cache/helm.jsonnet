local app = import 'app.json5';
(import '../../components/helm.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  chart: 'kellnr',
  repoURL: 'https://kellnr.github.io/helm',
  targetRevision: '6.9.0',
  values: importstr 'values.yaml',
}
