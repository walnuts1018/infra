local app = import 'app.json5';
local collector = import '../opentelemetry-collectors/app.json5';
local scraper = app.name + '-metrics-reader';
local token = scraper + '-token';
[
  {
    apiVersion: 'v1',
    kind: 'ServiceAccount',
    metadata: {
      name: scraper,
      namespace: collector.namespace,
    },
    automountServiceAccountToken: false,
  },
  {
    apiVersion: 'v1',
    kind: 'Secret',
    metadata: {
      name: token,
      namespace: collector.namespace,
      annotations: {
        'kubernetes.io/service-account.name': scraper,
      },
    },
    type: 'kubernetes.io/service-account-token',
  },
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'ClusterRole',
    metadata: {
      name: scraper,
    },
    rules: [{
      nonResourceURLs: ['/metrics'],
      verbs: ['get'],
    }],
  },
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'ClusterRoleBinding',
    metadata: {
      name: scraper,
    },
    subjects: [{
      kind: 'ServiceAccount',
      name: scraper,
      namespace: collector.namespace,
    }],
    roleRef: {
      apiGroup: 'rbac.authorization.k8s.io',
      kind: 'ClusterRole',
      name: scraper,
    },
  },
  {
    apiVersion: 'monitoring.coreos.com/v1',
    kind: 'ServiceMonitor',
    metadata: {
      name: app.name,
      namespace: collector.namespace,
      labels: (import '../../components/labels.libsonnet')(app.name),
    },
    spec: {
      namespaceSelector: {
        matchNames: [app.namespace],
      },
      selector: {
        matchLabels: {
          'app.kubernetes.io/instance': app.name,
          'app.kubernetes.io/name': 'terraform-controller-for-argocd',
        },
      },
      endpoints: [
        {
          port: 'https',
          path: '/metrics',
          scheme: 'https',
          authorization: {
            type: 'Bearer',
            credentials: {
              name: token,
              key: 'token',
            },
          },
          tlsConfig: {
            insecureSkipVerify: true,
          },
        },
      ],
    },
  },
]
