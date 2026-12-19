local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';
local externalSecret = import 'external-secret.jsonnet';
local scyllaClientCertExternalSecret = import 'scylla-client-cert-external-secret.jsonnet';
local scyllaServingCaExternalSecret = import 'scylla-serving-ca-external-secret.jsonnet';
{
  apiVersion: 'apps/v1',
  kind: 'Deployment',
  metadata: {
    name: app.name,
    namespace: app.namespace,
    labels: labels(app.name),
  },
  spec: {
    replicas: 1,
    selector: {
      matchLabels: labels(app.name),
    },
    template: {
      metadata: {
        labels: labels(app.name),
      },
      spec: {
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
            image: 'ghcr.io/walnuts1018/prfexample/server:0.0.67@sha256:20d27005fc74db566949d3b58a8e5134870f9f697e0956bd9d84f24e96d6472f',
            imagePullPolicy: 'IfNotPresent',
            ports: [
              {
                containerPort: 8080,
              },
            ],
            resources: {
              requests: {
                cpu: '5m',
                memory: '20Mi',
              },
              limits: {
                cpu: '500m',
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
                name: 'SCYLLA_HOST',
                value: 'scylla-cluster-client.databases.svc.cluster.local',
              },
              {
                name: 'SCYLLA_PORT',
                value: '9142',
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
                name: 'SERVER_ADDITIONAL_ORIGINS',
                value: 'android:apk-key-hash:lQHKOP1Xm9fdIS_R8RbgdktIxTaucWdqLFaSe7QJTWM',
              },
            ],
            livenessProbe: {
              httpGet: {
                path: '/livez',
                port: 8080,
              },
            },
            readinessProbe: {
              httpGet: {
                path: '/readyz',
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
              allowPrivilegeEscalation: false,
            },
          }),
        ],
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
      },
    },
  },
}
