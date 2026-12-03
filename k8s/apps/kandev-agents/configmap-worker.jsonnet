local app = import 'app.json5';

(import '../../components/configmap.libsonnet') {
  name: app.name + '-worker',
  namespace: app.namespace,
  use_suffix: false,
  data: {
    'prepare-workspace.sh': importstr '_scripts/prepare-workspace.sh',
    'install-tools.sh': importstr '_scripts/install-tools.sh',
    'config.toml': importstr '_configs/mise.toml',
    'daemon.json': importstr '_configs/daemon.json',
  },
}
