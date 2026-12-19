{
  endpoint: 'https://192.168.16.10:443',
  region: 'us-east-1',
  buckets: {
    longhorn: 'longhorn-backup',
    velero: 'velero-backup',
    'postgresql-default': 'postgres-default-backup',
    misskey: 'misskey-backup',
    'scylla-cluster': 'scylla-backup',
    'seaweedfs-default-backup': 'seaweedfs-backup',
  },
  credentials(app)::
    local item = 'biscuit-' + $.buckets[app.name];
    (import 'external-secret.libsonnet') {
      name: item,
      namespace: app.namespace,
      use_suffix: false,
      data: [
        {
          secretKey: key,
          remoteRef: {
            key: item,
            property: key,
          },
        }
        for key in ['access_key', 'secret_key', 'ca_cert']
      ],
    },
}
