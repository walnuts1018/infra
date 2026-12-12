local app = import '../app.json5';
(import '../../../components/external-secret.libsonnet') {
  name: app.name + '-secret',
  data: [
    {
      secretKey: 'client-id',
      remoteRef: {
        key: 'terraform-oidc-oekaki',
        property: 'oekaki-client-id',
      },
    },
    {
      secretKey: 'client-secret',
      remoteRef: {
        key: 'terraform-oidc-oekaki',
        property: 'oekaki-client-secret',
      },
    },
  ],
}
