local biscuit = import '../../components/biscuit.libsonnet';
local container = import '../../components/container.libsonnet';
local labels = import '../../components/labels.libsonnet';
local app = import 'app.json5';

local biscuitSecret = (import 'external-secret.jsonnet').spec.target.name;
local rcloneConfig = import 'configmap-rclone.jsonnet';
local sa = import 'sa.jsonnet';

{
  apiVersion: 'batch/v1',
  kind: 'CronJob',
  metadata: {
    name: app.name,
    namespace: app.namespace,
    labels: labels(app.name),
  },
  spec: {
    schedule: '10 2 * * *',
    timeZone: 'Asia/Tokyo',
    concurrencyPolicy: 'Forbid',
    startingDeadlineSeconds: 21600,
    successfulJobsHistoryLimit: 3,
    failedJobsHistoryLimit: 3,
    jobTemplate: {
      spec: {
        backoffLimit: 2,
        activeDeadlineSeconds: 43200,
        template: {
          metadata: {
            labels: labels(app.name),
          },
          spec: {
            serviceAccountName: sa.metadata.name,
            restartPolicy: 'Never',
            containers: [
              (container) {
                name: 'rclone-sync',
                image: 'ghcr.io/rclone/rclone:1.76.1@sha256:62dae32d3bf7a5d665b6bdb184ae8a154f94a4ef3481de0172d9f25768166134',
                command: ['rclone'],
                args: [
                  'sync',
                  'kurumi:',
                  'biscuit:' + biscuit.buckets[app.name],
                  '--config=/config/rclone.conf',
                  '--filter-from=/config/filters.txt',
                  '--ca-cert=/etc/ssl/biscuit/ca.crt',
                  '--transfers=4',
                  '--checkers=8',
                  '--retries=5',
                  '--low-level-retries=20',
                  '--stats=1m',
                  '-v',
                ],
                env: [
                  { name: 'AWS_ROLE_ARN', value: 'arn:aws:iam::role/' + app.name },
                  { name: 'AWS_ROLE_SESSION_NAME', value: app.name },
                  { name: 'AWS_WEB_IDENTITY_TOKEN_FILE', value: '/var/run/secrets/sts.seaweedfs.com/serviceaccount/token' },
                  { name: 'AWS_REGION', value: 'us-east-1' },
                  { name: 'AWS_ENDPOINT_URL_STS', value: 'http://seaweedfs-default-filer.seaweedfs.svc.cluster.local:8333' },
                  {
                    name: 'RCLONE_CONFIG_BISCUIT_ACCESS_KEY_ID',
                    valueFrom: { secretKeyRef: { name: biscuitSecret, key: 'access_key' } },
                  },
                  {
                    name: 'RCLONE_CONFIG_BISCUIT_SECRET_ACCESS_KEY',
                    valueFrom: { secretKeyRef: { name: biscuitSecret, key: 'secret_key' } },
                  },
                ],
                resources: {
                  requests: { cpu: '100m', memory: '128Mi' },
                  limits: { memory: '1Gi' },
                },
                volumeMounts: [
                  { name: 'rclone-config', mountPath: '/config', readOnly: true },
                  { name: 'biscuit-ca', mountPath: '/etc/ssl/biscuit', readOnly: true },
                  { name: 'sts-token', mountPath: '/var/run/secrets/sts.seaweedfs.com/serviceaccount', readOnly: true },
                ],
              },
            ],
            volumes: [
              { name: 'rclone-config', configMap: { name: rcloneConfig.metadata.name } },
              {
                name: 'biscuit-ca',
                secret: {
                  secretName: biscuitSecret,
                  items: [{ key: 'ca_cert', path: 'ca.crt' }],
                },
              },
              {
                name: 'sts-token',
                projected: {
                  sources: [
                    {
                      serviceAccountToken: {
                        audience: 'sts.seaweedfs.com',
                        expirationSeconds: 86400,
                        path: 'token',
                      },
                    },
                  ],
                },
              },
            ],
          },
        },
      },
    },
  },
}
