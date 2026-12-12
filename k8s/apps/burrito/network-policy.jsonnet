local stacks = import '../../../terraform/stack-names.json';
local np = import '../../components/network-policy.libsonnet';
local app = import 'app.json5';
local gateway = import '../envoy-gateway-class/gateway.jsonnet';
local publicGatewayProxy = np.envoyGatewayProxy {
  podSelector+: {
    matchLabels+: {
      'gateway.envoyproxy.io/owning-gateway-name': gateway.metadata.name,
      'gateway.envoyproxy.io/owning-gateway-namespace': gateway.metadata.namespace,
    },
  },
};
local peer(namespace, labels) = {
  namespaceSelector: { matchLabels: { 'kubernetes.io/metadata.name': namespace } },
  podSelector: { matchLabels: labels },
};
local component(name) = { 'app.kubernetes.io/name': 'burrito-' + name };
local runners = [peer('terraform-runner-' + stack, { 'burrito/component': 'runner' }) for stack in stacks];
local ingress(name, from, port) = {
  apiVersion: 'networking.k8s.io/v1',
  kind: 'NetworkPolicy',
  metadata: {
    name: 'burrito-' + name,
    namespace: app.namespace,
  },
  spec: {
    podSelector: { matchLabels: component(name) },
    policyTypes: ['Ingress'],
    ingress: [{
      from: from,
      ports: [{ protocol: 'TCP', port: port }],
    }],
  },
};
[
  ingress('server', [publicGatewayProxy], 8080),
  ingress('datastore', runners + [peer(app.namespace, component('controllers')), peer(app.namespace, component('server'))], 8080),
  ingress('hermitcrab', runners, 443),
  ingress('controllers', [np.otelPrometheusCollector], 8080),
]
