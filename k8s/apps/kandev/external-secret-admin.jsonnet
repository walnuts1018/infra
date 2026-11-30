local app = import 'app.json5';

(import '../../components/external-secret.libsonnet') {
  name: app.name + '-admin',
  namespace: app.namespace,
  use_suffix: false,
  data: [{
    secretKey: 'email',
    remoteRef: {
      key: 'terraform-external-secrets',
      property: 'kandev-admin-email',
    },
  }, {
    secretKey: 'password',
    remoteRef: {
      key: 'terraform-external-secrets',
      property: 'kandev-admin-password',
    },
  }],
}
