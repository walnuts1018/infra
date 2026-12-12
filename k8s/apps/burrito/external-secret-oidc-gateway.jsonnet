local app = import 'app.json5';
(import '../../components/external-secret.libsonnet') {
  name: app.name + '-oidc-gateway',
  namespace: app.namespace,
  data: [
    {
      secretKey: 'client-id',
      remoteRef: {
        key: 'terraform-oidc-burrito-gateway',
        property: 'client-id',
      },
    },
    {
      secretKey: 'client-secret',
      remoteRef: {
        key: 'terraform-oidc-burrito-gateway',
        property: 'client-secret',
      },
    },
  ],
  metadata+: {
    annotations: { 'argocd.argoproj.io/sync-wave': '-2' },
  },
}
