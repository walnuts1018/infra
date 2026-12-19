local biscuit = import '../../components/biscuit.libsonnet';
local storage = import '../../components/storage.libsonnet';
local app = import 'app.json5';
local backupSecret = (import 'backup-credentials.jsonnet').spec.target.name;
function(enableServiceMonitor=true) (import '../../components/helm.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  chart: 'scylla',
  repoURL: 'https://scylla-operator-charts.storage.googleapis.com/stable',
  targetRevision: 'v1.22.0',
  valuesObject: {
    developerMode: true,
    scyllaImage: {
      repository: 'scylladb/scylla',
      tag: '2026.3.2',  // TODO: Operatorのサポートバージョンがあるので、手動で指定するのをやめる？
    },
    agentImage: {
      repository: 'scylladb/scylla-manager-agent',
      tag: '3.12.1@sha256:b04eedb439652d1c949dead49de4837cf3f2a3656c8ecc5f574c340556da7673',
    },
    datacenter: 'iwakura',
    backups: [
      {
        name: 'biscuit-daily',
        location: ['s3:' + biscuit.buckets[app.name]],
        cron: '15 20 * * *',
        retention: 7,
      },
    ],
    racks: [
      {
        name: 'iwakura-a',
        scyllaConfig: (import 'configmap-scylla-config.jsonnet').metadata.name,
        scyllaAgentConfig: backupSecret,
        volumes: [
          {
            name: 'biscuit-ca',
            secret: {
              secretName: backupSecret,
              items: [{ key: 'biscuit-ca.crt', path: 'biscuit-ca.crt' }],
            },
          },
        ],
        agentVolumeMounts: [
          {
            name: 'biscuit-ca',
            mountPath: '/etc/ssl/certs/biscuit-ca.crt',
            subPath: 'biscuit-ca.crt',
            readOnly: true,
          },
        ],
        members: 3,
        storage: {
          storageClassName: 'local-path',
          capacity: '8Gi',
        },
        resources: {
          requests: {
            cpu: '20m',
            memory: '300Mi',
          },
          limits: {
            cpu: '1',  // なんかoperatorがlimitつけろってうるさいのでつける
            memory: '2Gi',
          },
        },
        placement: {
          nodeAffinity: storage.avoidSlowNodeAffinity.nodeAffinity,
          podAffinity: {},
          podAntiAffinity: {
            preferredDuringSchedulingIgnoredDuringExecution: [
              {
                weight: 100,
                podAffinityTerm: {
                  labelSelector: {
                    matchExpressions: [
                      {
                        key: 'scylla/cluster',
                        operator: 'In',
                        values: [
                          'scylla-cluster',
                        ],
                      },
                    ],
                  },
                  topologyKey: 'kubernetes.io/hostname',
                },
              },
            ],
          },
          tolerations: [],
        },
      },
    ],
    serviceMonitor: {
      create: true,
    },
  },
}
