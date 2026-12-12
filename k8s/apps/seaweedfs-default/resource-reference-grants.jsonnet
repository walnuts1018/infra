[
  {
    apiVersion: 'seaweed.seaweedfs.com/v1',
    kind: 'ResourceReferenceGrant',
    metadata: {
      name: 'burrito-s3-credentials',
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
        name: 'burrito-s3-credentials',
      }],
    },
  },
]
