local app = import 'app.json5';
local values = std.parseYaml(importstr 'values.yaml')[0];
local namespaces = [app.namespace] + values.runner.namespaces;
local controller = {
  'k8s:app.kubernetes.io/instance': app.name,
  'k8s:app.kubernetes.io/name': 'terraform-controller-for-argocd',
  'k8s:control-plane': 'controller-manager',
};
local runner = {
  'k8s:app.kubernetes.io/name': 'tf-runner',
};
local dns = {
  toEndpoints: [{
    matchLabels: {
      'k8s:io.kubernetes.pod.namespace': 'kube-system',
      'k8s:k8s-app': 'kube-dns',
    },
  }],
  toPorts: [{
    ports: [
      { port: '53', protocol: 'UDP' },
      { port: '53', protocol: 'TCP' },
    ],
    rules: {
      dns: [{ matchPattern: '*' }],
    },
  }],
};
local apiserver = {
  toEntities: ['kube-apiserver'],
  toPorts: [{
    ports: [
      { port: '443', protocol: 'TCP' },
      { port: '6443', protocol: 'TCP' },
    ],
  }],
};
local https(names) = {
  toFQDNs: [{ matchName: name } for name in names],
  toPorts: [{ ports: [{ port: '443', protocol: 'TCP' }] }],
};
local github = [
  'github.com',
  'api.github.com',
  'raw.githubusercontent.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
  'codeload.github.com',
];
local grpc = [{ ports: [{ port: '30000', protocol: 'TCP' }] }];

[
  {
    apiVersion: 'cilium.io/v2',
    kind: 'CiliumNetworkPolicy',
    metadata: {
      name: app.name,
      namespace: app.namespace,
    },
    spec: {
      endpointSelector: { matchLabels: controller },
      ingress: [
        {
          fromEntities: ['host'],
          toPorts: [{ ports: [{ port: '8081', protocol: 'TCP' }] }],
        },
        {
          fromEndpoints: [{
            matchLabels: {
              'k8s:io.kubernetes.pod.namespace': 'opentelemetry-collector',
              'k8s:app.kubernetes.io/instance': 'opentelemetry-collector.prometheus',
              'k8s:app.kubernetes.io/name': 'prometheus-collector',
            },
          }],
          toPorts: [{ ports: [{ port: '8443', protocol: 'TCP' }] }],
        },
      ],
      egress: [
        dns,
        apiserver,
        https(github),
        {
          toEndpoints: [{
            matchLabels: runner,
            matchExpressions: [{
              key: 'k8s:io.kubernetes.pod.namespace',
              operator: 'In',
              values: namespaces,
            }],
          }],
          toPorts: grpc,
        },
      ],
    },
  },
] + [
  {
    apiVersion: 'cilium.io/v2',
    kind: 'CiliumNetworkPolicy',
    metadata: {
      name: app.name + '-runner',
      namespace: namespace,
    },
    spec: {
      endpointSelector: if namespace == app.namespace then { matchLabels: runner } else {},
      ingress: [{
        fromEndpoints: [{
          matchLabels: controller + {
            'k8s:io.kubernetes.pod.namespace': app.namespace,
          },
        }],
        toPorts: grpc,
      }],
      egress: [
        dns,
        apiserver,
        https(github + [
          'registry.opentofu.org',
          'registry.terraform.io',
          'releases.hashicorp.com',
          'get.opentofu.org',
        ]),
      ],
    },
  }
  for namespace in namespaces
]
