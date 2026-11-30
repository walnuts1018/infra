local app = import 'app.json5';

(import '../../components/configmap.libsonnet') {
  name: app.name + '-sync',
  namespace: app.namespace,
  use_suffix: false,
  data: {
    'config.json': std.manifestJson(import '_profiles/config.libsonnet'),
    'reconcile.py': importstr '_scripts/reconcile.py',
  },
}
