local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
{
  apiVersion: 'apps/v1',
  kind: 'Deployment',
  metadata: {
    name: app.name + '-web',
    namespace: app.namespace,
    labels: labels(app.name + '-web'),
  },
  spec: {
    replicas: 1,
    selector: {
      matchLabels: labels(app.name + '-web'),
    },
    template: {
      metadata: {
        labels: labels(app.name + '-web'),
      },
      spec: {
        automountServiceAccountToken: false,
        imagePullSecrets: [{ name: 'ghcr-login-secret' }],
        securityContext: {
          runAsUser: 65532,
          runAsGroup: 65532,
          fsGroup: 65532,
        },
        containers: [
          std.mergePatch((import '../../components/container.libsonnet') {
            name: 'web',
            image: 'ghcr.io/walnuts1018/agr-web:0.1.106@sha256:85dd9dc336216099e9692f5178426a9fc837701e16d6affd2e50ade318c0223c',
            imagePullPolicy: 'IfNotPresent',
            ports: [
              { name: 'http', containerPort: 3000, protocol: 'TCP' },
            ],
            env: [
              { name: 'NODE_ENV', value: 'production' },
              { name: 'NEXT_TELEMETRY_DISABLED', value: '1' },
            ],
            resources: {
              requests: { cpu: '50m', memory: '256Mi' },
              limits: { cpu: '1', memory: '1Gi' },
            },
            livenessProbe: {
              httpGet: { path: '/', port: 'http' },
              periodSeconds: 20,
              timeoutSeconds: 3,
            },
            readinessProbe: {
              httpGet: { path: '/', port: 'http' },
              periodSeconds: 10,
              timeoutSeconds: 3,
            },
            volumeMounts: [
              { name: 'next-cache', mountPath: '/app/web/.next/cache' },
            ],
          }, {
            securityContext: {
              runAsNonRoot: true,
              allowPrivilegeEscalation: false,
            },
          }),
        ],
        volumes: [
          { name: 'next-cache', emptyDir: {} },
        ],
      },
    },
  },
}
