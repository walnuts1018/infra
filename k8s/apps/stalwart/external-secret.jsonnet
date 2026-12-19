(import '../../components/external-secret.libsonnet') {
  name: (import 'app.json5').name,
  data: [
    {
      secretKey: 'postgres_password',
      remoteRef: {
        key: 'postgres_passwords',
        property: 'stalwart',
      },
    },
    {
      secretKey: 'ses_smtp_username',
      remoteRef: {
        key: 'terraform-ses',
        property: 'smtp-username',
      },
    },
    {
      secretKey: 'ses_smtp_password',
      remoteRef: {
        key: 'terraform-ses',
        property: 'smtp-password',
      },
    },
  ],
  template_data: {
    postgres_password: '{{ .postgres_password }}',
    ses_smtp_username: '{{ .ses_smtp_username }}',
    ses_smtp_password: '{{ .ses_smtp_password }}',
  },
}
