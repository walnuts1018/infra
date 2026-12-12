local stacks = import '../../../terraform/stack-names.json';
local app = import 'app.json5';
local host = 'burrito.local.walnuts.dev';
local serviceDNS(name) = name + '.' + app.namespace + '.svc.cluster.local';
(import '../../components/helm.libsonnet') {
  name: app.name,
  namespace: app.namespace,
  ociChartURL: 'ghcr.io/padok-team/charts/burrito',
  targetRevision: '0.16.0',
  valuesObject: {
    config: {
      burrito: {
        controller: {
          types: ['layer', 'repository', 'run'],
          commitStatus: { enabled: false },
          timers: {
            driftDetection: '1h',
            repositorySync: '1m',
            failureGracePeriod: '30s',
          },
          maxConcurrentRunnerPods: 3,
          terraformMaxRetries: 10,
        },
        runner: {
          image: {
            repository: 'ghcr.io/walnuts1018/infra/burrito-runner',
            tag: 'latest',
            pullPolicy: 'Always',
          },
        },
        datastore: {
          hostname: serviceDNS('burrito-datastore'),
          tls: { enabled: false },
          tenantServiceAccounts: ['terraform-runner-' + stack + '/terraform-' + stack for stack in stacks],
          storage: {
            encryption: { enabled: true },
            s3: { bucket: 'burrito', usePathStyle: true },
          },
        },
        server: {
          publicUrl: 'https://' + host,
          session: { secure: true },
          basicAuth: { enabled: true },
        },
      },
    },
    tenants: [
      {
        namespace: { name: 'terraform-runner-' + stack, create: false },
        serviceAccounts: [],
      }
      for stack in stacks
    ],
    controllers: {
      service: { enabled: true },
    },
    datastore: {
      tls: {
        enabled: true,
        certManager: {
          certificate: {
            spec: {
              commonName: serviceDNS('burrito-datastore'),
              dnsNames: [serviceDNS('burrito-datastore')],
            },
          },
        },
      },
      deployment: {
        envFrom: [
          { secretRef: { name: 'burrito-s3-credentials' } },
          { secretRef: { name: 'burrito-datastore-encryption' } },
          { configMapRef: { name: 'burrito-s3-config' } },
        ],
      },
    },
    hermitcrab: {
      enabled: true,
      deployment: {
        securityContext: {
          capabilities: { add: ['NET_BIND_SERVICE'] },
        },
      },
      tls: {
        certManager: {
          certificate: {
            spec: {
              commonName: serviceDNS('burrito-hermitcrab'),
              dnsNames: [serviceDNS('burrito-hermitcrab')],
            },
          },
        },
      },
    },
  },
}
