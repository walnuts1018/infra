local app = import 'app.json5';
local externalSecret = import 'external-secret.jsonnet';
local httpRoute = import 'httproute.jsonnet';

{
  apiVersion: 'gateway.envoyproxy.io/v1alpha1',
  kind: 'SecurityPolicy',
  metadata: {
    name: app.name,
    namespace: app.namespace,
  },
  spec: {
    targetRefs: [
      {
        group: 'gateway.networking.k8s.io',
        kind: httpRoute.kind,
        name: httpRoute.metadata.name,
      },
    ],
    oidc: {
      provider: {
        issuer: 'https://auth.walnuts.dev',
      },
      clientIDRef: {
        name: externalSecret.spec.target.name,
      },
      clientSecret: {
        name: externalSecret.spec.target.name,
      },
      scopes: [
        'openid',
        'email',
        'profile',
      ],
      forwardAccessToken: true,
      redirectURL: 'https://shumoku.walnuts.dev/oauth2/callback',
      logoutPath: '/oauth2/logout',
    },
    jwt: {
      providers: [
        {
          name: 'zitadel',
          issuer: 'https://auth.walnuts.dev',
          remoteJWKS: {
            uri: 'https://auth.walnuts.dev/oauth/v2/keys',
          },
        },
      ],
    },
    authorization: {
      defaultAction: 'Deny',
      rules: [
        {
          name: 'allow-walnuts',
          action: 'Allow',
          principal: {
            jwt: {
              provider: 'zitadel',
              claims: [
                {
                  name: 'sub',
                  values: ['237477703714865517'],
                },
              ],
            },
          },
        },
      ],
    },
  },
}
