local biscuit = import '../../components/biscuit.libsonnet';
biscuit.credentials(import 'app.json5') {
  template_data: {
    AWS_ACCESS_KEY_ID: '{{ .access_key }}',
    AWS_SECRET_ACCESS_KEY: '{{ .secret_key }}',
    AWS_CERT: '{{ .ca_cert | trim }}',
    AWS_ENDPOINTS: biscuit.endpoint,
    VIRTUAL_HOSTED_STYLE: 'false',
  },
}
