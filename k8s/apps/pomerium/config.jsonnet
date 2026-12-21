local app = import './app.json5';
local routes = import './routes.libsonnet';
local settings = import './settings.libsonnet';
{
  apiVersion: 'v1',
  kind: 'ConfigMap',
  metadata: { name: app.name, namespace: app.namespace },
  data: {
    'config.yaml': std.manifestYamlDoc({
      services: 'all',
      address: ':%d' % settings.port,
      insecure_server: true,
      xff_num_trusted_hops: 1,
      authenticate_service_url: settings.authenticateURL,
      idp_provider: 'oidc',
      idp_provider_url: settings.idpIssuer,
      idp_scopes: ['openid', 'profile', 'email', 'offline_access'],
      databroker_storage_type: 'postgres',
      jwt_issuer_format: 'uri',
      jwt_claims_headers: { 'X-Pomerium-Claim-Horse-Zitadel-Subject': 'horse_zitadel_subject' },
      cookie_name: 'pomerium_mcp',
      cookie_expire: '5m',
      runtime_flags: { mcp_dynamic_client_registration: true },
      mcp_allowed_client_id_domains: settings.allowedClientMetadataDomains,
      routes: [
        {
          from: 'https://' + route.host,
          to: route.backend,
          path: route.path,
          mcp: {
            server: if std.objectHas(route, 'maxRequestBytes') then { max_request_bytes: route.maxRequestBytes } else {},
          },
          pass_identity_headers: true,
          preserve_host_header: true,
          remove_request_headers: ['Authorization', 'Cookie'],
          policy: {
            allow: { and: [{ authenticated_user: true }] },
            deny: { or: [{ mcp_tool: { not_in: route.allowedTools } }] },
          },
        }
        for route in routes
        if route.enabled
      ],
    }),
  },
}
