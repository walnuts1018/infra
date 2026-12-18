local baseLabels = {
  'pod-security.kubernetes.io/audit': 'restricted',
  'pod-security.kubernetes.io/audit-version': 'v1.36',
  'pod-security.kubernetes.io/warn': 'restricted',
  'pod-security.kubernetes.io/warn-version': 'v1.36',
};

local gen = function(namespace)
  local labels = if namespace == 'coder-workspaces' then
    baseLabels { 'pod-security.kubernetes.io/enforce': 'privileged' }
  else
    baseLabels;

  local ghcrLabels = if std.member(['agr', 'beast', 'mcl-website', 'picca'], namespace) then
    { 'walnuts.dev/ghcr-login-secret': 'true' }
  else
    {};

  {
    apiVersion: 'v1',
    kind: 'Namespace',
    metadata: {
      name: namespace,
      labels: labels + ghcrLabels,
      [if namespace == 'terraform' || std.startsWith(namespace, 'terraform-') then 'annotations']: {
        'argocd.argoproj.io/sync-options': 'Prune=confirm,Delete=confirm',
      },
    },
  };

local authplane = import '../apps/mcp-authplane/app.json5';
std.map(gen, (import 'namespaces.json5') + (if std.objectHas(authplane.clusters, 'kurumi') then [authplane.namespace] else []))
