local app = import 'app.json5';
(import '../../components/external-secret.libsonnet') {
  name: 'kellnr-admin',
  namespace: app.namespace,
  use_suffix: false,
  data: [
    {
      secretKey: 'password',
      remoteRef: {
        key: 'terraform-external-secrets',
        property: 'kellnr-admin-password',
      },
    },
    {
      secretKey: 'token',
      remoteRef: {
        key: 'terraform-external-secrets',
        property: 'kellnr-admin-token',
      },
    },
  ],
}
