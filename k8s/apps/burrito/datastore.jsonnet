local app = import 'app.json5';
[
  {
    apiVersion: 'v1',
    kind: 'ConfigMap',
    metadata: {
      name: 'burrito-s3-config',
      namespace: app.namespace,
    },
    data: {
      AWS_ENDPOINT_URL_S3: 'http://seaweedfs-default-s3.seaweedfs.svc.cluster.local:8333',
      AWS_REGION: 'us-east-1',
      AWS_EC2_METADATA_DISABLED: 'true',
      AWS_REQUEST_CHECKSUM_CALCULATION: 'WHEN_REQUIRED',
      AWS_RESPONSE_CHECKSUM_VALIDATION: 'WHEN_REQUIRED',
    },
  },
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: {
      name: 'burrito-datastore-encryption',
      namespace: app.namespace,
    },
    spec: {
      secretStoreRef: { kind: 'ClusterSecretStore', name: 'onepassword-terraform-runner' },
      refreshInterval: '1h',
      target: {
        name: 'burrito-datastore-encryption',
        template: {
          engineVersion: 'v2',
          data: { BURRITO_DATASTORE_STORAGE_ENCRYPTION_KEY: '{{ .encryption_key }}' },
        },
      },
      data: [{
        secretKey: 'encryption_key',
        remoteRef: { key: 'burrito', property: 'encryption_key' },
      }],
    },
  },
  {
    apiVersion: 'external-secrets.io/v1',
    kind: 'ExternalSecret',
    metadata: {
      name: 'burrito-s3-credentials',
      namespace: app.namespace,
    },
    spec: {
      secretStoreRef: { kind: 'ClusterSecretStore', name: 'onepassword-terraform-runner' },
      refreshInterval: '1h',
      target: { name: 'burrito-s3-credentials' },
      data: [
        {
          secretKey: 'AWS_ACCESS_KEY_ID',
          remoteRef: { key: 'burrito', property: 's3_access_key_id' },
        },
        {
          secretKey: 'AWS_SECRET_ACCESS_KEY',
          remoteRef: { key: 'burrito', property: 's3_secret_access_key' },
        },
      ],
    },
  },
]
