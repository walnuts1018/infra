local app = import 'app.json5';
{
  apiVersion: 'rbac.authorization.k8s.io/v1',
  kind: 'RoleBinding',
  metadata: {
    name: 'agr-verify',
    namespace: app.namespace,
  },
  roleRef: {
    apiGroup: 'rbac.authorization.k8s.io',
    kind: 'Role',
    name: 'agr-verify',
  },
  subjects: [{
    kind: 'ServiceAccount',
    name: 'agr-verify',
    namespace: app.namespace,
  }],
}
