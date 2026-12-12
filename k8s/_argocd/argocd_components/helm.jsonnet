local terraformController = import '../../apps/terraform-controller/helm.jsonnet';
local helm = import '../../components/helm.libsonnet';
local app = import 'app.json5';
local terraformVersion = terraformController.spec.source.targetRevision;
function(domain, ingressClassName='cilium', enableHPA=true) (helm) {
  name: app.name,
  namespace: app.namespace,
  chart: 'argo-cd',
  repoURL: 'https://argoproj.github.io/argo-helm',
  targetRevision: '10.18.2',
  valuesObject: std.mergePatch(
    std.parseYaml(importstr 'values.yaml'),
    {
      global: {
        domain: domain,
      },
      configs: {
        params: {
          'server.insecure': true,
        },
      },
      notifications: {
        argocdUrl: 'https://' + domain,
      },
      server: {
        ingress: {
          enabled: false,
        },
        httproute: {
          enabled: true,
          parentRefs: [
            {
              name: 'envoy-gateway',
              namespace: 'envoy-gateway-system',
            },
          ],
          hostnames: [domain],
          rules: [
            { matches: [{ path: { type: 'PathPrefix', value: '/' } }] },
          ],
        },
        grpcroute: {
          enabled: false,
        },
        autoscaling: {
          enabled: enableHPA,
        },
      },
      repoServer: {
        autoscaling: {
          enabled: enableHPA,
        },
      },
    }
  ),
  spec+: {
    source+: {
      helm+: {
        fileParameters: [
          {
            name: 'configs.cm.resource\\.customizations\\.health\\.infra\\.argoproj-labs\\.io_Terraform',
            path: 'https://raw.githubusercontent.com/argoproj-labs/terraform-controller-for-argocd/v%s/config/argocd/lua/health.lua' % terraformVersion,
          },
        ],
      },
    },
  },
}
