local authplane = import '../mcp-authplane/app.json5';
[
  {
    db_name: 'horse',
    user_name: 'horse',
    secret_source_key: 'terraform-external-secrets',
    secret_source_property: 'horse-database-password',
  },
  {
    db_name: 'agr',
    user_name: 'agr',
    secret_source_key: 'terraform-runtime-agr-database-password',
    secret_source_property: 'password',
  },
  {
    db_name: 'argo_workflows',
    user_name: 'argo_workflows',
    secret_source_key: 'terraform-runtime-argo-workflows-database-password',
    secret_source_property: 'password',
  },
  {
    db_name: 'picca',
    user_name: 'picca',
    extensions: [
      { name: 'postgis' },
    ],
  },
  {
    db_name: 'beast',
    user_name: 'beast',
    secret_source_key: 'terraform-runtime-beast-database-password',
    secret_source_property: 'password',
  },
  {
    db_name: 'picca_dev',
    user_name: 'picca_dev',
    extensions: [
      { name: 'postgis' },
    ],
  },
  {
    db_name: 'fitbit_manager',
    user_name: 'fitbit_manager',
  },
  {
    db_name: 'grafana',
    user_name: 'grafana',
  },
  {
    db_name: 'hedgedoc',
    user_name: 'hedgedoc',
  },
  {
    db_name: 'nextcloud',
    user_name: 'nextcloud',
  },
  {
    db_name: 'penpot',
    user_name: 'penpot',
    secret_source_key: 'terraform-runtime-penpot-database-password',
    secret_source_property: 'password',
  },
  {
    db_name: 'oekaki_dengon_game',
    user_name: 'oekaki_dengon_game',
  },
  {
    db_name: 'openchokin',
    user_name: 'openchokin',
  },
  {
    db_name: 'wakatime_to_slack',
    user_name: 'wakatime',
  },
  {
    db_name: 'zitadel',
    user_name: 'zitadel',
  },
  {
    db_name: 'ac_hacking',
    user_name: 'ac_hacking',
  },
  {
    db_name: 'mucaron',
    user_name: 'mucaron',
  },
  {
    db_name: 'affine',
    user_name: 'affine',
  },
  {
    db_name: 'n8n',
    user_name: 'n8n',
  },
  {
    db_name: 'stalwart',
    user_name: 'stalwart',
  },
  {
    db_name: 'netbox',
    user_name: 'netbox',
  },
  {
    db_name: 'netbird',
    user_name: 'netbird',
  },
  {
    db_name: 'coder',
    user_name: 'coder',
    secret_source_key: 'terraform-runtime-coder-database-password',
    secret_source_property: 'password',
  },
  {
    db_name: 'visual_regression_tracker',
    user_name: 'visual_regression_tracker',
  },
  {
    db_name: 'mcl_web',
    user_name: 'mcl_web',
  },
  {
    db_name: 'mcl_playground',
    user_name: 'mcl_playground',
    secret_source_key: 'terraform-runtime-mcl-playground-database-password',
    secret_source_property: 'password',
  },
  {
    db_name: 'dependency_track',
    user_name: 'dependency_track',
    secret_source_key: 'terraform-runtime-dependency-track-database-password',
    secret_source_property: 'password',
  },
  {
    db_name: 'gha_cache_server',
    user_name: 'gha_cache_server',
  },
] + (if std.objectHas(authplane.clusters, 'kurumi') then [
       {
         db_name: 'mcp_authplane',
         user_name: 'mcp_authplane',
         secret_source_key: 'terraform-runtime-mcp-authplane-database-password',
         secret_source_property: 'password',
       },
     ] else [])
