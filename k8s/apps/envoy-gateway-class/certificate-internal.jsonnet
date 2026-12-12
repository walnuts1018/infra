{
  apiVersion: 'cert-manager.io/v1',
  kind: 'Certificate',
  metadata: {
    name: 'envoy-gateway-internal',
    namespace: (import 'app.json5').namespace,
  },
  spec: {
    dnsNames: [
      '*.local.walnuts.dev',
      '*.seaweedfs.local.walnuts.dev',
    ],
    issuerRef: {
      group: 'cert-manager.io',
      kind: 'ClusterIssuer',
      name: (import '../clusterissuer/letsencrypt-prod.jsonnet').metadata.name,
    },
    secretName: 'envoy-gateway-internal-cert',
  },
}
