local app = import 'app.json5';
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
    metadata: { name: 'terraform-selfsigned', namespace: app.namespace },
    spec: { selfSigned: {} },
  },
  {
    apiVersion: 'cert-manager.io/v1',
    kind: 'Certificate',
    metadata: { name: 'terraform-ca', namespace: app.namespace },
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
    kind: 'Issuer',
    metadata: { name: 'terraform-ca', namespace: app.namespace },
    spec: { ca: { secretName: 'terraform-ca' } },
  },
] + [
  {
    apiVersion: 'cert-manager.io/v1',
    kind: 'Certificate',
    metadata: { name: 'terraform-' + stack, namespace: app.namespace },
    spec: {
      secretName: 'terraform-' + stack + '-certificate',
      commonName: 'terraform-' + stack,
      duration: '24h',
      renewBefore: '8h',
      privateKey: { algorithm: 'ECDSA', size: 256, rotationPolicy: 'Always' },
      usages: ['digital signature', 'client auth'],
      issuerRef: { name: 'terraform-ca', kind: 'Issuer' },
    },
  }
  for stack in stacks
]
