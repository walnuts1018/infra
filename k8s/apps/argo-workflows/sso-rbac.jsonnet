local app = import 'app.json5';
local serviceAccountName = app.name + '-sso-admin';
local clusterRoleName = app.name + '-sso-admin';

[
  {
    apiVersion: 'v1',
    kind: 'ServiceAccount',
    metadata: {
      name: serviceAccountName,
      namespace: app.namespace,
      annotations: {
        'workflows.argoproj.io/rbac-rule': "sub == '237477703714865517'",
        'workflows.argoproj.io/rbac-rule-precedence': '1',
      },
    },
    automountServiceAccountToken: false,
  },
  {
    apiVersion: 'v1',
    kind: 'Secret',
    metadata: {
      name: serviceAccountName + '.service-account-token',
      namespace: app.namespace,
      annotations: {
        'kubernetes.io/service-account.name': serviceAccountName,
      },
    },
    type: 'kubernetes.io/service-account-token',
  },
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'ClusterRole',
    metadata: {
      name: clusterRoleName,
    },
    rules: [
      {
        apiGroups: ['argoproj.io'],
        resources: [
          'workflows',
          'workflows/finalizers',
          'workfloweventbindings',
          'workflowtemplates',
          'workflowtemplates/finalizers',
          'cronworkflows',
          'cronworkflows/finalizers',
          'clusterworkflowtemplates',
          'clusterworkflowtemplates/finalizers',
          'workflowtasksets',
          'workflowtaskresults',
          'workflowartifactgctasks',
        ],
        verbs: ['get', 'list', 'watch', 'create', 'update', 'patch', 'delete'],
      },
      {
        apiGroups: [''],
        resources: ['events', 'pods', 'pods/log'],
        verbs: ['get', 'list', 'watch'],
      },
      {
        apiGroups: [''],
        resources: ['configmaps', 'namespaces'],
        verbs: ['get', 'list', 'watch'],
      },
    ],
  },
  {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'ClusterRoleBinding',
    metadata: {
      name: clusterRoleName,
    },
    roleRef: {
      apiGroup: 'rbac.authorization.k8s.io',
      kind: 'ClusterRole',
      name: clusterRoleName,
    },
    subjects: [
      {
        kind: 'ServiceAccount',
        name: serviceAccountName,
        namespace: app.namespace,
      },
    ],
  },
]
