local labels = import '../../components/labels.libsonnet';
local x86_64_v3 = import '_workflow_templates/x86-64-v3.libsonnet';
local app = import 'app.json5';
local valkeyCredential = import 'external-secret-valkey.jsonnet';
local database = import 'external-secret.jsonnet';
local sa = import 'service-account-app.jsonnet';
{
  apiVersion: 'apps/v1',
  kind: 'Deployment',
  metadata: {
    name: app.name + '-server',
    namespace: app.namespace,
    labels: labels(app.name + '-server'),
  },
  spec: {
    selector: {
      matchLabels: labels(app.name + '-server'),
    },
    template: {
      metadata: {
        labels: labels(app.name + '-server'),
      },
      spec: {
        automountServiceAccountToken: false,
        nodeSelector: x86_64_v3.nodeSelector,
        serviceAccountName: sa.metadata.name,
        imagePullSecrets: [{ name: 'ghcr-login-secret' }],
        securityContext: {
          runAsUser: 65532,
          runAsGroup: 65532,
          fsGroup: 65532,
          seccompProfile: { type: 'RuntimeDefault' },
        },
        containers: [
          std.mergePatch((import '../../components/container.libsonnet') {
            name: 'app-service',
            image: 'ghcr.io/walnuts1018/agr-server:0.1.121@sha256:c5678a11d3efb2811402fd32ba80544dbfbaf42b6642d4ca9296feabe17dba77',
            imagePullPolicy: 'IfNotPresent',
            ports: [
              { name: 'grpc-web', containerPort: 8080, protocol: 'TCP' },
              { name: 'health', containerPort: 8081, protocol: 'TCP' },
            ],
            envFrom: [
              { secretRef: { name: database.spec.target.name } },
              { secretRef: { name: valkeyCredential.spec.target.name } },
            ],
            env: [
              { name: 'SERVICE_LISTEN_ADDR', value: '0.0.0.0:8080' },
              { name: 'SERVICE_HEALTH_ADDR', value: '0.0.0.0:8081' },
              { name: 'AGR_LEARNING_JOB_IDENTITIES', value: 'agr-planner,agr-actor,agr-dataset,agr-trainer,agr-validator,agr-evaluator,agr-promoter,agr-verify' },
              { name: 'AGR_LEARNING_ADMIN_IDENTITIES', valueFrom: { secretKeyRef: { name: 'agr-learning-admin-credential', key: 'AGR_LEARNING_ADMIN_IDENTITIES' } } },
              { name: 'AGR_LEARNING_ADMIN_GATEWAY_TOKEN', valueFrom: { secretKeyRef: { name: 'agr-learning-admin-credential', key: 'AGR_LEARNING_ADMIN_GATEWAY_TOKEN' } } },
              { name: 'AGR_AGENT_ENDPOINT', value: 'http://' + app.name + '-agent.' + app.namespace + '.svc.cluster.local:8080' },
              { name: 'AGR_AGENT_GATEWAY_TOKEN', valueFrom: { secretKeyRef: { name: database.spec.target.name, key: 'SERVICE_GATEWAY_TOKEN' } } },
              { name: 'AGR_POLICY_MODEL_S3_URI', value: 's3://agr-ai/worker-runs/models/active.json' },
              { name: 'AGR_ANALYSIS_REQUESTS_PER_MINUTE', value: '6000' },
              { name: 'WORKER_S3_BUCKET', value: 'agr-ai' },
              { name: 'AWS_ENDPOINT_URL_S3', value: 'http://seaweedfs-default-s3.seaweedfs.svc.cluster.local:8333' },
              { name: 'AWS_ENDPOINT_URL_STS', value: 'http://seaweedfs-default-s3.seaweedfs.svc.cluster.local:8333' },
              { name: 'AWS_REGION', value: 'us-east-1' },
              { name: 'AWS_ROLE_ARN', value: 'arn:aws:iam::role/agr-app-service' },
              { name: 'AWS_WEB_IDENTITY_TOKEN_FILE', value: '/projected/sts.seaweedfs.com/serviceaccount/token' },
              { name: 'AGR_RPC_HANDLER_TIMEOUT_SECONDS', value: '600' },
              { name: 'RUST_BACKTRACE', value: '1' },
              { name: 'OTEL_EXPORTER_OTLP_ENDPOINT', value: 'http://default-collector.opentelemetry-collector.svc.cluster.local:4318' },
            ],
            resources: {
              requests: { cpu: '500m', memory: '1Gi' },
              limits: { cpu: '4', memory: '4Gi' },
            },
            startupProbe: {
              httpGet: { path: '/livez', port: 'health' },
              periodSeconds: 5,
              timeoutSeconds: 2,
              failureThreshold: 60,
            },

            volumeMounts: [
              { name: 'tmp', mountPath: '/tmp' },
              { name: 'seaweedfs-sts-token', mountPath: '/projected/sts.seaweedfs.com/serviceaccount', readOnly: true },
              { name: 'kubernetes-api-credentials', mountPath: '/var/run/secrets/kubernetes.io/serviceaccount', readOnly: true },
            ],
          }, {
            securityContext: {
              runAsNonRoot: true,
              allowPrivilegeEscalation: false,
            },
          }),
        ],
        volumes: [
          { name: 'tmp', emptyDir: {} },
          {
            name: 'kubernetes-api-credentials',
            projected: {
              sources: [
                {
                  serviceAccountToken: {
                    expirationSeconds: 3600,
                    path: 'token',
                  },
                },
                {
                  configMap: {
                    name: 'kube-root-ca.crt',
                    items: [{ key: 'ca.crt', path: 'ca.crt' }],
                  },
                },
                {
                  downwardAPI: {
                    items: [{ path: 'namespace', fieldRef: { fieldPath: 'metadata.namespace' } }],
                  },
                },
              ],
            },
          },
          {
            name: 'seaweedfs-sts-token',
            projected: {
              sources: [{
                serviceAccountToken: {
                  audience: 'sts.seaweedfs.com',
                  expirationSeconds: 3600,
                  path: 'token',
                },
              }],
            },
          },
        ],
      },
    },
  },
}
