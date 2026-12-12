local app = import 'app.json5';
local gateway = import '../envoy-gateway-class/gateway.jsonnet';
{
  apiVersion: 'cilium.io/v2',
  kind: 'CiliumNetworkPolicy',
  metadata: {
    name: app.name + '-server-egress',
    namespace: app.namespace,
  },
  spec: {
    endpointSelector: {
      matchLabels: { 'k8s:app.kubernetes.io/name': 'burrito-server' },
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
        toEndpoints: [{
          matchLabels: {
            'k8s:io.kubernetes.pod.namespace': app.namespace,
            'k8s:app.kubernetes.io/name': 'burrito-datastore',
          },
        }],
        toPorts: [{
          ports: [{ port: '8080', protocol: 'TCP' }],
        }],
      },
      {
        toFQDNs: [{ matchName: 'auth.walnuts.dev' }],
        toPorts: [{
          ports: [{ port: '443', protocol: 'TCP' }],
        }],
      },
      {
        toEndpoints: [{
          matchLabels: {
            'k8s:io.kubernetes.pod.namespace': gateway.metadata.namespace,
            'k8s:app.kubernetes.io/component': 'proxy',
            'k8s:app.kubernetes.io/managed-by': 'envoy-gateway',
            'k8s:app.kubernetes.io/name': 'envoy',
            'k8s:gateway.envoyproxy.io/owning-gateway-name': gateway.metadata.name,
            'k8s:gateway.envoyproxy.io/owning-gateway-namespace': gateway.metadata.namespace,
          },
        }],
        toPorts: [{
          ports: [{ port: '10443', protocol: 'TCP' }],
        }],
      },
    ],
  },
}
