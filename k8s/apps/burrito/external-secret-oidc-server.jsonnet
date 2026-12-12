local app = import 'app.json5';
(import '../../components/external-secret.libsonnet') {
  name: app.name + '-oidc-server',
  namespace: app.namespace,
  data: [
    {
      secretKey: 'BURRITO_SERVER_OIDC_CLIENTID',
      remoteRef: {
        key: 'terraform-oidc-burrito-server',
        property: 'client-id',
      },
    },
    {
      secretKey: 'BURRITO_SERVER_OIDC_CLIENTSECRET',
      remoteRef: {
        key: 'terraform-oidc-burrito-server',
        property: 'client-secret',
      },
    },
  ],
  metadata+: {
    annotations: { 'argocd.argoproj.io/sync-wave': '-2' },
  },
}
