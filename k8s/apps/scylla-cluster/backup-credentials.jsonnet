local biscuit = import '../../components/biscuit.libsonnet';
biscuit.credentials(import 'app.json5') {
  template_data: {
    'biscuit-ca.crt': '{{ .ca_cert }}',
    'scylla-manager-agent.yaml': std.manifestJson({
      s3: {
        provider: 'Other',
        endpoint: biscuit.endpoint,
        region: biscuit.region,
        force_path_style: 'true',
        acl: 'default',
        env_auth: 'false',
        access_key_id: '{{ .access_key }}',
        secret_access_key: '{{ .secret_key }}',
      },
    }),
  },
}
