local app = import 'app.json5';
(import '../../components/external-secret.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  use_suffix: false,
  data: [
    {
      secretKey: 'database_password',
      remoteRef: {
        key: 'terraform-runtime-agr-database-password',
        property: 'password',
      },
    },
    {
      secretKey: 'gateway_token',
      remoteRef: {
        key: 'terraform-runtime-agr-gateway-token',
        property: 'password',
      },
    },
  ],
  template_data: {
    DATABASE_URL: 'postgresql://agr:{{ .database_password }}@postgresql-default-rw.databases.svc.cluster.local:5432/agr?sslmode=disable',
    SERVICE_GATEWAY_TOKEN: '{{ .gateway_token }}',
  },
}
