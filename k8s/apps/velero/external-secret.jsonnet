local biscuit = import '../../components/biscuit.libsonnet';
biscuit.credentials(import 'app.json5') {
  template_data: {
    credentials: importstr './_config/credentials.toml.tmpl',
    'ca.crt': '{{ .ca_cert }}',
  },
}
