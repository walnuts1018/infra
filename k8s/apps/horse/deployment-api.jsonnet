local container = import '../../components/container.libsonnet';
local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
local name = app.name + '-api';
local externalSecret = import 'external-secret.jsonnet';
local mcp = import 'mcp-registration.libsonnet';
local pomerium = import '../pomerium/settings.libsonnet';
local s3Credentials = (import '../../components/seaweedfs-s3-credentials.libsonnet')('horse');
{
  apiVersion: 'apps/v1',
  kind: 'Deployment',
  metadata: {
    name: name,
    namespace: app.namespace,
    labels: labels(name),
    annotations: {
      'argocd.argoproj.io/sync-wave': '0',
      'reloader.stakater.com/auto': 'true',
    },
  },
  spec: {
    replicas: 1,
    selector: { matchLabels: labels(name) },
    template: {
      metadata: { labels: labels(name) },
      spec: {
        securityContext: {
          runAsNonRoot: true,
          runAsUser: 10001,
          runAsGroup: 10001,
          seccompProfile: { type: 'RuntimeDefault' },
        },
        imagePullSecrets: [{ name: 'ghcr-login-secret' }],
        volumes: [
          { name: 'tmp', emptyDir: { sizeLimit: '1Gi' } },
          {
            name: 'local-ca-bundle',
            configMap: {
              name: 'local-ca-bundle',
              items: [{ key: 'trust-bundle.pem', path: 'trust-bundle.pem' }],
            },
          },
        ],
        initContainers: [
          container {
            name: 'migrate',
            image: 'ghcr.io/walnuts1018/horse:v0.0.2007@sha256:6d4c838eaefef23a48b9e29deb49f01f0aa37b0b226b5a825a4efab0edb82ba0',
            imagePullPolicy: 'IfNotPresent',
            securityContext: {
              allowPrivilegeEscalation: false,
              capabilities: { drop: ['ALL'] },
              readOnlyRootFilesystem: true,
            },
            command: [
              '/usr/local/bin/atlas',
              'migrate',
              'apply',
              '--config',
              'file:///app/atlas-rust.hcl',
              '--env',
              'rust',
            ],
            env: [{
              name: 'RUST_DATABASE_URL',
              valueFrom: { secretKeyRef: { name: externalSecret.spec.target.name, key: 'DATABASE_URL' } },
            }],
            resources: {
              requests: { cpu: '10m', memory: '64Mi' },
              limits: { cpu: '500m', memory: '256Mi' },
            },
          },
        ],
        containers: [
          container {
            name: 'api',
            image: 'ghcr.io/walnuts1018/horse:v0.0.2007@sha256:6d4c838eaefef23a48b9e29deb49f01f0aa37b0b226b5a825a4efab0edb82ba0',
            imagePullPolicy: 'IfNotPresent',
            command: ['/app/api'],
            securityContext: {
              allowPrivilegeEscalation: false,
              capabilities: { drop: ['ALL'] },
              readOnlyRootFilesystem: true,
            },
            ports: [{ name: 'http', containerPort: 8080 }] +
                   (if mcp.publishRoute then [{ name: 'mcp', containerPort: mcp.backendPort }] else []),
            volumeMounts: [
              { name: 'tmp', mountPath: '/tmp' },
              {
                name: 'local-ca-bundle',
                mountPath: '/etc/ssl/certs/trust-bundle.pem',
                subPath: 'trust-bundle.pem',
                readOnly: true,
              },
            ],
            env: [
              { name: 'PORT', value: '8080' },
              { name: 'AUTO_MIGRATE', value: 'false' },
              { name: 'PUBLIC_ORIGIN', value: mcp.origin },
              { name: 'FRONTEND_ORIGIN', value: mcp.origin },
              { name: 'OIDC_ISSUER_URL', value: 'https://auth.walnuts.dev' },
              { name: 'OIDC_ADDITIONAL_AUDIENCES', value: '394746205243965482' },
              { name: 'OIDC_REDIRECT_URL', value: 'https://horse.walnuts.dev/auth/callback' },
              { name: 'OTEL_EXPORTER_OTLP_ENDPOINT', value: 'http://default-collector.opentelemetry-collector.svc.cluster.local:4318' },
              { name: 'OTEL_EXPORTER_OTLP_INSECURE', value: 'true' },
              { name: 'SSL_CERT_FILE', value: '/etc/ssl/certs/trust-bundle.pem' },
              { name: 'S3_ENDPOINT', value: 'http://seaweedfs-default-s3.seaweedfs.svc.cluster.local:8333' },
              { name: 'S3_BUCKET', value: 'horse' },
              {
                name: 'DATABASE_URL',
                valueFrom: { secretKeyRef: { name: externalSecret.spec.target.name, key: 'DATABASE_URL' } },
              },
              {
                name: 'OIDC_CLIENT_ID',
                valueFrom: { secretKeyRef: { name: externalSecret.spec.target.name, key: 'OIDC_CLIENT_ID' } },
              },
              {
                name: 'OIDC_CLIENT_SECRET',
                valueFrom: { secretKeyRef: { name: externalSecret.spec.target.name, key: 'OIDC_CLIENT_SECRET' } },
              },
              {
                name: 'S3_ACCESS_KEY_ID',
                valueFrom: { secretKeyRef: { name: s3Credentials.secretName, key: s3Credentials.accessKeyField } },
              },
              {
                name: 'S3_SECRET_ACCESS_KEY',
                valueFrom: { secretKeyRef: { name: s3Credentials.secretName, key: s3Credentials.secretKeyField } },
              },
              {
                name: 'EMAIL_BODY_ENCRYPTION_KEYS',
                valueFrom: { secretKeyRef: { name: externalSecret.spec.target.name, key: 'EMAIL_BODY_ENCRYPTION_KEYS' } },
              },
            ] + (if mcp.publishRoute then [
                   { name: 'MCP_GATEWAY_PORT', value: std.toString(mcp.backendPort) },
                   { name: 'MCP_GATEWAY_HOST', value: mcp.backendHost },
                   { name: 'MCP_JWT_HEADER', value: 'x-pomerium-jwt-assertion' },
                   { name: 'MCP_JWT_USER_ID_CLAIM', value: 'horse_zitadel_subject' },
                   { name: 'MCP_JWT_ISSUER', value: mcp.origin + '/' },
                   { name: 'MCP_JWT_AUDIENCE', value: mcp.host },
                   { name: 'MCP_JWT_JWKS_URL', value: pomerium.jwksURL },
                 ] else []),
            livenessProbe: {
              httpGet: { path: '/healthz', port: 'http' },
              periodSeconds: 10,
            },
            readinessProbe: {
              httpGet: { path: '/readyz', port: 'http' },
              periodSeconds: 5,
            },
            resources: {
              requests: { cpu: '25m', memory: '128Mi' },
              limits: { cpu: '1000m', memory: '1Gi' },
            },
          },
        ],
      },
    },
  },
}
