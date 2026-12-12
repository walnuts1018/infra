local app = import 'app.json5';
local externalSecret = import 'external-secret-oidc-filter.jsonnet';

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
        kind: 'HTTPRoute',
        name: app.name,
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
      cookieNames: {
        accessToken: 'picca-dev-access-token',
        idToken: 'picca-dev-id-token',
        suffix: 'picca-dev',
      },
      forwardAccessToken: false,
      scopes: [
        'openid',
        'email',
        'profile',
      ],
      redirectURL: 'https://picca-dev.walnuts.dev/oauth2/callback',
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
          extractFrom: {
            cookies: ['picca-dev-access-token'],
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
