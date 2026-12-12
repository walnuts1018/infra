local app = import 'app.json5';
local stacks = import '../../../terraform/stack-names.json';
local np = import '../../components/network-policy.libsonnet';
local peer(namespace, labels) = {
  namespaceSelector: { matchLabels: { 'kubernetes.io/metadata.name': namespace } },
  podSelector: { matchLabels: labels },
};
local component(name) = { 'app.kubernetes.io/name': 'burrito-' + name };
local runners = [peer('terraform-runner-' + stack, { 'burrito/component': 'runner' }) for stack in stacks];
local ingress(name, from, port) = {
  apiVersion: 'networking.k8s.io/v1',
  kind: 'NetworkPolicy',
  metadata: { name: 'burrito-' + name, namespace: app.namespace },
  spec: {
    podSelector: { matchLabels: component(name) },
    policyTypes: ['Ingress'],
    ingress: [{ from: from, ports: [{ protocol: 'TCP', port: port }] }],
  },
};
[
  ingress('server', [np.envoyGatewayProxy], 8080),
  ingress('datastore', runners + [peer(app.namespace, component('controllers')), peer(app.namespace, component('server'))], 8080),
  ingress('hermitcrab', runners, 443),
  ingress('controllers', [np.otelPrometheusCollector], 8080),
] + [
  {
    apiVersion: 'cilium.io/v2',
    kind: 'CiliumNetworkPolicy',
    metadata: { name: 'burrito-runner', namespace: 'terraform-runner-' + stack },
    spec: {
      endpointSelector: { matchLabels: { 'burrito/component': 'runner' } },
      egress: [
        {
          toEndpoints: [{
            matchLabels: {
              'k8s:io.kubernetes.pod.namespace': app.namespace,
              'k8s:app.kubernetes.io/name': 'burrito-' + name,
            },
          } for name in ['datastore', 'hermitcrab']],
          toPorts: [{ ports: [{ port: '443', protocol: 'TCP' }, { port: '8080', protocol: 'TCP' }] }],
        },
      ],
    },
  }
  for stack in stacks
] + [
  policy {
    metadata+: { name: 'burrito-provider-egress' },
    spec+: { endpointSelector: { matchLabels: { 'burrito/component': 'runner' } } },
  }
  for policy in (import '../terraform-controller/ciliumnetworkpolicy-provider-egress.jsonnet')
]
