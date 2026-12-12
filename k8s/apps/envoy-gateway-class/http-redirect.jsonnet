local gateways = [
  import 'gateway.jsonnet',
  import 'gateway-internal.jsonnet',
];

[
  {
    apiVersion: 'gateway.networking.k8s.io/v1',
    kind: 'HTTPRoute',
    metadata: {
      name: gateway.metadata.name + '-http-redirect',
      namespace: gateway.metadata.namespace,
      annotations: {
        'external-dns-cloudflare.alpha.kubernetes.io/controller': 'ignore',
        'external-dns-local.alpha.kubernetes.io/controller': 'ignore',
      },
    },
    spec: {
      parentRefs: [
        {
          name: gateway.metadata.name,
          sectionName: listener.name,
        }
        for listener in gateway.spec.listeners
        if listener.protocol == 'HTTP'
      ],
      rules: [
        {
          filters: [
            {
              type: 'RequestRedirect',
              requestRedirect: {
                scheme: 'https',
                statusCode: 301,
              },
            },
          ],
        },
      ],
    },
  }
  for gateway in gateways
]
