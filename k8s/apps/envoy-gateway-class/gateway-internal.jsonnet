local certificate = import './certificate-internal.jsonnet';

local httpListener(name, hostname) = {
  name: name,
  hostname: hostname,
  protocol: 'HTTP',
  port: 80,
  allowedRoutes: {
    namespaces: {
      from: 'Same',
    },
  },
};

local httpsListener(name, hostname) = {
  name: name,
  hostname: hostname,
  protocol: 'HTTPS',
  port: 443,
  allowedRoutes: {
    namespaces: {
      from: 'All',
    },
  },
  tls: {
    mode: 'Terminate',
    certificateRefs: [
      {
        kind: 'Secret',
        name: certificate.spec.secretName,
        group: '',
      },
    ],
  },
};

{
  apiVersion: 'gateway.networking.k8s.io/v1',
  kind: 'Gateway',
  metadata: {
    name: 'envoy-gateway-internal',
    namespace: (import 'app.json5').namespace,
    annotations: {
      'external-dns-local.alpha.kubernetes.io/target': '192.168.12.144',
    },
  },
  spec: {
    gatewayClassName: (import 'gateway-class.jsonnet').metadata.name,
    addresses: [
      {
        type: 'IPAddress',
        value: '192.168.12.144',
      },
    ],
    listeners: [
      httpListener('http', '*.local.walnuts.dev'),
      httpListener('http-seaweedfs', '*.seaweedfs.local.walnuts.dev'),
      httpsListener('https', '*.local.walnuts.dev'),
      httpsListener('https-seaweedfs', '*.seaweedfs.local.walnuts.dev'),
    ],
  },
}
