local stacks = [
  'aws-identity',
  'aws-ses',
  'cloudflare',
  'google-cloud',
  'b2',
  'zitadel',
  'netbird',
  'seaweedfs',
  'secrets',
];
[
  {
    apiVersion: 'cert-manager.io/v1',
    kind: 'Issuer',
    metadata: { name: 'terraform-selfsigned', namespace: 'cert-manager' },
    spec: { selfSigned: {} },
  },
  {
    apiVersion: 'cert-manager.io/v1',
    kind: 'Certificate',
    metadata: { name: 'terraform-ca', namespace: 'cert-manager' },
    spec: {
      secretName: 'terraform-ca',
      isCA: true,
      commonName: 'terraform-runner-ca',
      duration: '87600h',
      renewBefore: '720h',
      privateKey: { algorithm: 'ECDSA', size: 256, rotationPolicy: 'Never' },
      issuerRef: { name: 'terraform-selfsigned', kind: 'Issuer' },
      usages: ['cert sign', 'crl sign'],
    },
  },
  {
    apiVersion: 'cert-manager.io/v1',
    kind: 'ClusterIssuer',
    metadata: { name: 'terraform-ca' },
    spec: { ca: { secretName: 'terraform-ca' } },
  },
] + [
  {
    apiVersion: 'cert-manager.io/v1',
    kind: 'Certificate',
    metadata: { name: 'terraform-' + stack, namespace: 'terraform-' + stack },
    spec: {
      secretName: 'terraform-' + stack + '-certificate',
      commonName: 'terraform-' + stack,
      duration: '24h',
      renewBefore: '8h',
      privateKey: { algorithm: 'ECDSA', size: 256, rotationPolicy: 'Always' },
      usages: ['digital signature', 'client auth'],
      issuerRef: { name: 'terraform-ca', kind: 'ClusterIssuer' },
    },
  }
  for stack in stacks
]
