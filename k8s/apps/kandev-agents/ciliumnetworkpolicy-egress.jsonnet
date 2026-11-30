local networkPolicy = import '../../components/network-policy.libsonnet';
local app = import 'app.json5';

{
  apiVersion: 'cilium.io/v2',
  kind: 'CiliumNetworkPolicy',
  metadata: {
    name: app.name + '-egress',
    namespace: app.namespace,
  },
  spec: {
    endpointSelector: {},
    egress: [
      {
        toEndpoints: [{
          matchLabels: {
            'k8s:io.kubernetes.pod.namespace': 'kube-system',
            'k8s:k8s-app': 'kube-dns',
          },
        }],
        toPorts: [{
          ports: [{ port: '53', protocol: 'ANY' }],
          rules: { dns: [{ matchPattern: '*' }] },
        }],
      },
      {
        toEndpoints: [{
          matchLabels: {
            'k8s:io.kubernetes.pod.namespace': 'kandev-cache',
          },
        }],
        toPorts: [{ ports: [{ port: '8000', protocol: 'TCP' }] }],
      },
      {
        toEndpoints: [{
          matchLabels: {
            'k8s:io.kubernetes.pod.namespace': 'envoy-gateway-system',
            'k8s:app.kubernetes.io/component': 'proxy',
            'k8s:app.kubernetes.io/managed-by': 'envoy-gateway',
            'k8s:app.kubernetes.io/name': 'envoy',
          },
        }],
        toPorts: [{ ports: [{ port: '443', protocol: 'TCP' }, { port: '8443', protocol: 'TCP' }] }],
      },
      {
        toFQDNs: [{ matchName: 'kandev.walnuts.dev' }],
        toPorts: [{ ports: [{ port: '443', protocol: 'TCP' }] }],
      },
      {
        toCIDRSet: networkPolicy.publicInternetCIDRSet,
      },
    ],
  },
}
