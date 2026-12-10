local app = import 'app.json5';
(import '../../components/external-secret.libsonnet') {
  name: 'argo-workflows-postgres-config',
  namespace: app.namespace,
  use_suffix: false,
  data: [
    {
      secretKey: 'password',
      remoteRef: {
        key: 'terraform-runtime-argo-workflows-database-password',
        property: 'password',
      },
    },
  ],
  template_data: {
    username: 'argo_workflows',
    password: '{{ .password }}',
  },
}
