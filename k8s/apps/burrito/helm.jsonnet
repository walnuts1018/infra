local stacks = import '../../../terraform/stack-names.json';
local app = import 'app.json5';
local host = 'burrito.walnuts.dev';
local oidcSecret = import 'external-secret-oidc-server.jsonnet';
local users = import '../../../terraform/zitadel-users.json';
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
            driftDetection: '24h',
            repositorySync: '1m',
            failureGracePeriod: '30s',
          },
          maxConcurrentRunnerPods: 3,
          terraformMaxRetries: 10,
        },
        datastore: {
          hostname: serviceDNS('burrito-datastore'),
          tenantServiceAccounts: ['terraform-runner-' + stack + '/terraform-' + stack for stack in stacks],
          storage: {
            encryption: { enabled: true },
            s3: { bucket: 'burrito', usePathStyle: true },
          },
        },
        server: {
          publicUrl: 'https://' + host,
          session: { secure: true, maxAge: 28800 },
          basicAuth: { enabled: false },
          oidc: {
            enabled: true,
            issuerUrl: 'https://auth.walnuts.dev',
            redirectUrl: 'https://' + host + '/auth/callback',
            scopes: ['openid', 'profile', 'email'],
            requiredClaims: { sub: [users.walnuts] },
          },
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
    server: {
      deployment: {
        replicas: 1,
        envFrom: [{ secretRef: { name: oidcSecret.spec.target.name } }],
      },
    },
    controllers: {
      service: { enabled: true },
    },
    datastore: {
      tls: {
        enabled: false,
      },
      deployment: {
        envFrom: [
          { secretRef: { name: 'burrito-datastore-encryption' } },
          { configMapRef: { name: 'burrito-s3-config' } },
        ],
        extraVolumes: [{
          name: 'seaweedfs-identity',
          projected: {
            sources: [{
              serviceAccountToken: { audience: 'sts.seaweedfs.com', expirationSeconds: 3600, path: 'token' },
            }],
          },
        }],
        extraVolumeMounts: [{ name: 'seaweedfs-identity', mountPath: '/var/run/seaweedfs-identity', readOnly: true }],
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
