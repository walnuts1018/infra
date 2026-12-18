local ext = import '../../components/external-secret.libsonnet';
local app = import 'app.json5';
[
  (ext) {
    name: 'agent-router-' + seed,
    namespace: app.namespace,
    use_suffix: false,
    data: [{
      secretKey: 'seed',
      remoteRef: {
        key: 'terraform-runtime-agent-router-' + seed,
        property: 'password',
      },
    }],
  }
  for seed in ['session-seed', 'file-id-seed']
]
