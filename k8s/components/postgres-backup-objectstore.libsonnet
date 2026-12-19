local biscuit = import 'biscuit.libsonnet';
function(app)
  local secret = biscuit.credentials(app).spec.target.name;
  {
    apiVersion: 'barmancloud.cnpg.io/v1',
    kind: 'ObjectStore',
    metadata: {
      name: 'biscuit-store',
      namespace: app.namespace,
    },
    spec: {
      configuration: {
        destinationPath: 's3://' + biscuit.buckets[app.name] + '/',
        endpointURL: biscuit.endpoint,
        endpointCA: { name: secret, key: 'ca_cert' },
        s3Credentials: {
          accessKeyId: { name: secret, key: 'access_key' },
          secretAccessKey: { name: secret, key: 'secret_key' },
        },
        data: { compression: 'bzip2' },
        wal: { compression: 'xz' },
      },
      retentionPolicy: '7d',
      instanceSidecarConfiguration: {
        env: [
          { name: 'AWS_REGION', value: biscuit.region },
          { name: 'AWS_DEFAULT_REGION', value: biscuit.region },
        ],
      },
    },
  }
