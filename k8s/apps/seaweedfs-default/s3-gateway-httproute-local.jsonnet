local labels = import '../../components/labels.libsonnet';
local gateway = import '../envoy-gateway-class/gateway-internal.jsonnet';
local app = import 'app.json5';
{
  apiVersion: 'gateway.networking.k8s.io/v1',
  kind: 'HTTPRoute',
  metadata: {
    name: app.name + '-s3-local',
    namespace: app.namespace,
    labels: labels(app.name + '-s3-local'),
  },
  spec: {
    parentRefs: [
      {
        name: gateway.metadata.name,
        namespace: gateway.metadata.namespace,
      },
    ],
    // 内部専用バケットの hostname を列挙する。
    hostnames: [
      'visual-regression-tracker.seaweedfs.local.walnuts.dev',
    ],
    rules: [
      {
        backendRefs: [
          {
            kind: 'Service',
            name: app.name + '-s3',
            port: 8333,
          },
        ],
      },
    ],
  },
}
