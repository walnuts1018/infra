local stacks = import '../../../terraform/stack-names.json';
local app = import 'app.json5';
[
  {
    apiVersion: 'cilium.io/v2',
    kind: 'CiliumNetworkPolicy',
    metadata: {
      name: 'burrito-runner',
      namespace: 'terraform-runner-' + stack,
    },
    spec: {
      endpointSelector: {
        matchLabels: { 'k8s:burrito/component': 'runner' },
      },
      egress: [
        {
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
            rules: { dns: [{ matchPattern: '*' }] },
          }],
        },
        {
          toEntities: ['kube-apiserver'],
          toPorts: [{
            ports: [
              { port: '443', protocol: 'TCP' },
              { port: '6443', protocol: 'TCP' },
            ],
          }],
        },
        {
          toEndpoints: [
            {
              matchLabels: {
                'k8s:io.kubernetes.pod.namespace': app.namespace,
                'k8s:app.kubernetes.io/name': 'burrito-' + name,
              },
            }
            for name in ['datastore', 'hermitcrab']
          ],
          toPorts: [{
            ports: [
              { port: '443', protocol: 'TCP' },
              { port: '8080', protocol: 'TCP' },
            ],
          }],
        },
        {
          toFQDNs: [
            { matchName: name }
            for name in [
              'github.com',
              'api.github.com',
              'raw.githubusercontent.com',
              'objects.githubusercontent.com',
              'release-assets.githubusercontent.com',
              'codeload.github.com',
              'registry.opentofu.org',
              'registry.terraform.io',
              'releases.hashicorp.com',
              'get.opentofu.org',
            ]
          ],
          toPorts: [{ ports: [{ port: '443', protocol: 'TCP' }] }],
        },
      ],
    },
  }
  for stack in stacks
]
