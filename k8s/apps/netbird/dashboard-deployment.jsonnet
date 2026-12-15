local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
{
  apiVersion: 'apps/v1',
  kind: 'Deployment',
  metadata: {
    name: app.name + '-dashboard',
    namespace: app.namespace,
    labels: labels(app.name + '-dashboard'),
  },
  spec: {
    replicas: 1,
    selector: { matchLabels: labels(app.name + '-dashboard') },
    template: {
      metadata: { labels: labels(app.name + '-dashboard') },
      spec: {
        containers: [{
          name: 'dashboard',
          image: 'netbirdio/dashboard:v2.102.1@sha256:23d194ab330009269f4448fe910e9984fbb7c1f3d4d868abd882a55f4bb9761a',
          env: [
            {
              name: 'NETBIRD_MGMT_API_ENDPOINT',
              value: 'https://netbird.walnuts.dev',
            },
            {
              name: 'NETBIRD_MGMT_GRPC_API_ENDPOINT',
              value: 'https://netbird.walnuts.dev',
            },
            {
              name: 'AUTH_AUDIENCE',
              value: 'netbird-dashboard',
            },
            {
              name: 'AUTH_CLIENT_ID',
              value: 'netbird-dashboard',
            },
            {
              name: 'AUTH_AUTHORITY',
              value: 'https://netbird.walnuts.dev/oauth2',
            },
            {
              name: 'USE_AUTH0',
              value: 'false',
            },
            {
              name: 'AUTH_SUPPORTED_SCOPES',
              value: 'openid profile email offline_access',
            },
            {
              name: 'AUTH_REDIRECT_URI',
              value: '/auth',
            },
            {
              name: 'AUTH_SILENT_REDIRECT_URI',
              value: '/silent-auth',
            },
          ],
          ports: [{
            name: 'http',
            containerPort: 80,
            protocol: 'TCP',
          }],
          resources: {
            requests: {
              cpu: '10m',
              memory: '64Mi',
            },
            limits: {
              memory: '256Mi',
            },
          },
        }],
      },
    },
  },
}
