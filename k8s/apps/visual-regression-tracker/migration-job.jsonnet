local container = import '../../components/container.libsonnet';
local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
local externalSecret = import 'external-secret.jsonnet';
local appname = app.name + '-migration';
local migrationImage = 'docker.io/visualregressiontracker/migration:6.0.0@sha256:0937916aeef93c408027a8b89d84f1f4829a458f7f96507b4d3914c2eec0896c';
local env = [
  {
    name: 'DATABASE_URL',
    valueFrom: {
      secretKeyRef: {
        name: externalSecret.spec.target.name,
        key: 'DATABASE_URL',
      },
    },
  },
  {
    name: 'DEFAULT_USER_EMAIL',
    value: 'admin@vrt.local.walnuts.dev',
  },
  {
    name: 'DEFAULT_USER_PASSWORD',
    valueFrom: {
      secretKeyRef: {
        name: externalSecret.spec.target.name,
        key: 'DEFAULT_USER_PASSWORD',
      },
    },
  },
  {
    name: 'DEFAULT_USER_API_KEY',
    valueFrom: {
      secretKeyRef: {
        name: externalSecret.spec.target.name,
        key: 'DEFAULT_USER_API_KEY',
      },
    },
  },
];
{
  apiVersion: 'batch/v1',
  kind: 'Job',
  metadata: {
    name: appname + '-' + std.md5(std.toString({ env: env, image: migrationImage }))[0:10],
    namespace: app.namespace,
    labels: labels(appname),
  },
  spec: {
    template: {
      metadata: {
        labels: labels(appname),
      },
      spec: {
        restartPolicy: 'Never',
        containers: [
          (container) {
            name: 'migration',
            image: migrationImage,
            imagePullPolicy: 'IfNotPresent',
            env: env,
          } + {
            securityContext+: {
              readOnlyRootFilesystem: false,
            },
          },
        ],
      },
    },
  },
}
