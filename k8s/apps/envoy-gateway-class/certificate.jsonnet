{
  apiVersion: 'cert-manager.io/v1',
  kind: 'Certificate',
  metadata: {
    name: 'envoy-gateway',
    namespace: (import 'app.json5').namespace,
  },
  spec: {
    dnsNames: [
      '*.seaweedfs.walnuts.dev',
      '*.walnuts.dev',
      'walnuts.dev',
      '*.waln.uk',
      'waln.uk',
    ],
    issuerRef: {
      group: 'cert-manager.io',
      kind: 'ClusterIssuer',
      name: (import '../clusterissuer/letsencrypt-prod.jsonnet').metadata.name,
    },
    secretName: 'envoy-gateway-cert',
  },
}
