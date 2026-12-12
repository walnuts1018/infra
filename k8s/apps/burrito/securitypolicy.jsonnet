local app = import 'app.json5';
local route = import 'httproute.jsonnet';
local oidc = import 'external-secret-oidc-gateway.jsonnet';
{
  apiVersion: 'gateway.envoyproxy.io/v1alpha1',
  kind: 'SecurityPolicy',
  metadata: {
    name: app.name,
    namespace: app.namespace,
    annotations: { 'argocd.argoproj.io/sync-wave': '-1' },
  },
  spec: {
    targetRefs: [{
      group: 'gateway.networking.k8s.io',
      kind: 'HTTPRoute',
      name: route.metadata.name,
    }],
    oidc: {
      provider: { issuer: 'https://auth.walnuts.dev' },
      clientIDRef: { name: oidc.spec.target.name },
      clientSecret: { name: oidc.spec.target.name },
      redirectURL: 'https://' + route.spec.hostnames[0] + '/oauth2/callback',
      logoutPath: '/oauth2/logout',
      scopes: ['openid', 'profile', 'email'],
      forwardAccessToken: false,
      passThroughAuthHeader: false,
      refreshToken: false,
    },
  },
}
