local helm = import '../../components/helm.libsonnet';
local router = import '../agent-router/app.json5';
local extensionManager = import '../agent-router/extension-manager.libsonnet';
local routerSettings = import '../agent-router/settings.libsonnet';
local app = import 'app.json5';
function() (helm) {
  name: app.name,
  namespace: app.namespace,
  ociChartURL: 'docker.io/envoyproxy/gateway-helm',
  targetRevision: '1.10.1',
  valuesObject: std.mergePatch(
    std.parseYaml(importstr 'values.yaml'),
    if routerSettings.enableGatewayExtension && std.objectHas(router.clusters, 'kurumi') then { config: { envoyGateway: { extensionManager: extensionManager } } } else {}
  ),
}
