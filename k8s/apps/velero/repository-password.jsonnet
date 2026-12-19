local biscuit = import '../../components/biscuit.libsonnet';
(import '../../components/external-secret.libsonnet') {
  name: 'velero-repo-credentials',
  namespace: (import 'app.json5').namespace,
  use_suffix: false,
  data: [
    {
      secretKey: 'repository-password',
      remoteRef: {
        key: 'biscuit-' + biscuit.buckets.velero,
        property: 'repo_password',
      },
    },
  ],
  spec+: {
    target+: {
      creationPolicy: 'Orphan',
      deletionPolicy: 'Retain',
    },
  },
}
