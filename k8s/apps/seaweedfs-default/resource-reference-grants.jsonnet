[
  {
    apiVersion: 'seaweed.seaweedfs.com/v1',
    kind: 'ResourceReferenceGrant',
    metadata: {
      name: credential,
      namespace: 'terraform',
    },
    spec: {
      from: [{
        group: 'seaweed.seaweedfs.com',
        kind: 'S3Credentials',
        namespace: 'seaweedfs',
      }],
      to: [{
        group: '',
        kind: 'Secret',
        name: credential,
      }],
    },
  }
  for credential in ['seaweedfs-tofu-credentials']
]
