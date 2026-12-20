local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
local externalSecret = import 'external-secret.jsonnet';
local scyllaClientCertExternalSecret = import 'scylla-client-cert-external-secret.jsonnet';
local scyllaServingCaExternalSecret = import 'scylla-serving-ca-external-secret.jsonnet';
{
  apiVersion: 'apps/v1',
  kind: 'Deployment',
  metadata: {
    name: app.appname.backend,
    namespace: app.namespace,
    labels: labels(app.appname.backend),
  },
  spec: {
    selector: {
      matchLabels: labels(app.appname.backend),
    },
    template: {
      metadata: {
        labels: labels(app.appname.backend),
      },
      spec: {
        securityContext: {
          runAsUser: 65532,
          runAsGroup: 65532,
        },
        containers: [
          std.mergePatch((import '../../components/container.libsonnet') {
            name: 'apiserver',
            resizePolicy: [
              {
                resourceName: 'cpu',
                restartPolicy: 'NotRequired',
              },
              {
                resourceName: 'memory',
                restartPolicy: 'RestartContainer',
              },
            ],
            image: 'ghcr.io/walnuts1018/walnuk-backend:v0.0.179@sha256:27de62b0ac70e2dd71eaede12d9fa919479c9d80bd67dca03ee7f3b50b9ea8f8',
            imagePullPolicy: 'IfNotPresent',
            ports: [
              {
                containerPort: 8080,
              },
            ],
            resources: {
              requests: {
                cpu: '10m',
                memory: '32Mi',
              },
              limits: {
                cpu: '200m',
                memory: '256Mi',
              },
            },
            env: [
              {
                name: 'OTEL_EXPORTER_OTLP_ENDPOINT',
                value: 'http://default-collector.opentelemetry-collector.svc.cluster.local:4317',
              },
              {
                name: 'SCYLLA_CA_CERT_PATH',
                value: '/etc/certs/scylla-db/ca.crt',
              },
              {
                name: 'SCYLLA_CLIENT_CERT_PATH',
                value: '/etc/certs/scylla-db-client/tls.crt',
              },
              {
                name: 'SCYLLA_CLIENT_KEY_PATH',
                value: '/etc/certs/scylla-db-client/tls.key',
              },
              {
                name: 'SCYLLA_URL',
                value: 'scylla-cluster-client.databases.svc.cluster.local:9142',
              },
              {
                name: 'SCYLLA_USER',
                valueFrom: {
                  secretKeyRef: {
                    name: externalSecret.spec.target.name,
                    key: 'scylladb_username',
                  },
                },
              },
              {
                name: 'SCYLLA_PASSWORD',
                valueFrom: {
                  secretKeyRef: {
                    name: externalSecret.spec.target.name,
                    key: 'scylladb_password',
                  },
                },
              },
              {
                name: 'RUST_BACKTRACE',
                value: '1',
              },
            ],
            livenessProbe: {
              httpGet: {
                path: '/health/livez',
                port: 8080,
              },
            },
            readinessProbe: {
              httpGet: {
                path: '/health/readyz',
                port: 8080,
              },
            },
            volumeMounts: [
              {
                name: 'tmp',
                mountPath: '/tmp',
              },
              {
                name: 'scylla-db-ca-cert',
                mountPath: '/etc/certs/scylla-db',
                readOnly: true,
              },
              {
                name: 'scylla-db-client-cert',
                mountPath: '/etc/certs/scylla-db-client',
                readOnly: true,
              },
            ],
          }, {
            securityContext: {
              runAsNonRoot: true,
              allowPrivilegeEscalation: false,
            },
          }),
        ],
        priorityClassName: 'high',
        volumes: [
          {
            name: 'tmp',
            emptyDir: {},
          },
          {
            name: 'scylla-db-ca-cert',
            secret: {
              secretName: scyllaServingCaExternalSecret.spec.target.name,
              items: [
                {
                  key: 'tls.crt',
                  path: 'ca.crt',
                },
              ],
            },
          },
          {
            name: 'scylla-db-client-cert',
            secret: {
              secretName: scyllaClientCertExternalSecret.spec.target.name,
              items: [
                {
                  key: 'tls.crt',
                  path: 'tls.crt',
                },
                {
                  key: 'tls.key',
                  path: 'tls.key',
                },
              ],
            },
          },
        ],
        topologySpreadConstraints: [
          {
            maxSkew: 1,
            topologyKey: 'kubernetes.io/hostname',
            whenUnsatisfiable: 'ScheduleAnyway',
            labelSelector: {
              matchLabels: labels(app.appname.backend),
            },
          },
        ],
      },
    },
  },
}
