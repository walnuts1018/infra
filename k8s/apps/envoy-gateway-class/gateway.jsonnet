local certificate = import './certificate.jsonnet';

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
    name: 'envoy-gateway',
    namespace: (import 'app.json5').namespace,
    annotations: {
      'external-dns-cloudflare.alpha.kubernetes.io/target': '111.100.165.117',
    },
  },
  spec: {
    gatewayClassName: (import 'gateway-class.jsonnet').metadata.name,
    addresses: [
      {
        type: 'IPAddress',
        value: '192.168.12.138',
      },
    ],
    listeners: [
      httpListener('http', '*.walnuts.dev'),
      httpListener('http-apex', 'walnuts.dev'),
      httpListener('http-seaweedfs', '*.seaweedfs.walnuts.dev'),
      httpListener('http-waln-uk', 'waln.uk'),
      httpListener('http-waln-uk-wildcard', '*.waln.uk'),
      httpsListener('https', '*.walnuts.dev'),
      httpsListener('https-apex', 'walnuts.dev'),
      httpsListener('https-seaweedfs', '*.seaweedfs.walnuts.dev'),
      httpsListener('https-waln-uk', 'waln.uk'),
      httpsListener('https-waln-uk-wildcard', '*.waln.uk'),
      {
        name: 'tls-passthrough',
        hostname: '*.tls.walnuts.dev',
        protocol: 'TLS',
        port: 8443,
        allowedRoutes: {
          kinds: [
            {
              group: 'gateway.networking.k8s.io',
              kind: 'TLSRoute',
            },
          ],
          namespaces: {
            from: 'All',
          },
        },
        tls: {
          mode: 'Passthrough',
        },
      },
      {
        name: 'smtp',
        protocol: 'TCP',
        port: 25,
        allowedRoutes: {
          namespaces: {
            from: 'All',
          },
        },
      },
      {
        name: 'smtps',
        protocol: 'TCP',
        port: 465,
        allowedRoutes: {
          namespaces: {
            from: 'All',
          },
        },
      },
      {
        name: 'submission',
        protocol: 'TCP',
        port: 587,
        allowedRoutes: {
          namespaces: {
            from: 'All',
          },
        },
      },
      {
        name: 'imaps',
        protocol: 'TCP',
        port: 993,
        allowedRoutes: {
          namespaces: {
            from: 'All',
          },
        },
      },
    ],
  },
}
