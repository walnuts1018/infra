local labels = (import '../../components/labels.libsonnet')((import './app.json5').name);
local app = import './app.json5';
local settings = import './settings.libsonnet';
{
  apiVersion: 'apps/v1',
  kind: 'Deployment',
  metadata: {
    name: app.name,
    namespace: app.namespace,
    labels: labels,
    annotations: { 'reloader.stakater.com/auto': 'true' },
  },
  spec: {
    replicas: 1,
    selector: { matchLabels: labels },
    template: {
      metadata: { labels: labels },
      spec: {
        automountServiceAccountToken: false,
        securityContext: {
          runAsNonRoot: true,
          runAsUser: 65532,
          runAsGroup: 65532,
          fsGroup: 65532,
          seccompProfile: { type: 'RuntimeDefault' },
        },
        containers: [{
          name: app.name,
          image: 'docker.io/pomerium/pomerium:v0.34.4@sha256:640d7a664424f34827b88309800043fa2cb16c3c5839ced7cb30a55ce2bf01b7',
          args: ['--config', '/pomerium/config.yaml'],
          ports: [{ name: 'http', containerPort: settings.port }],
          envFrom: [{ secretRef: { name: settings.secretName } }],
          volumeMounts: [
            { name: 'config', mountPath: '/pomerium', readOnly: true },
            { name: 'tmp', mountPath: '/tmp' },
          ],
          securityContext: {
            allowPrivilegeEscalation: false,
            capabilities: { drop: ['ALL'] },
            readOnlyRootFilesystem: true,
          },
          startupProbe: { httpGet: { path: '/ping', port: 'http' }, periodSeconds: 2, failureThreshold: 45 },
          readinessProbe: { httpGet: { path: '/ping', port: 'http' }, periodSeconds: 5 },
          resources: {
            requests: { cpu: '50m', memory: '128Mi' },
            limits: { memory: '512Mi' },
          },
        }],
        volumes: [
          { name: 'config', configMap: { name: app.name } },
          { name: 'tmp', emptyDir: { sizeLimit: '128Mi' } },
        ],
      },
    },
  },
}
