local app = import 'app.json5';

(import '../../components/external-secret.libsonnet') {
  name: app.name + '-oidc-filter',
  data: [
    {
      secretKey: 'client-id',
      remoteRef: {
        key: 'terraform-oidc-picca',
        property: 'picca-dev-client-id',
      },
    },
    {
      secretKey: 'client-secret',
      remoteRef: {
        key: 'terraform-oidc-picca',
        property: 'picca-dev-client-secret',
      },
    },
  ],
}
