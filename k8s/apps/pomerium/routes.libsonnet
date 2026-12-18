local horse = import '../horse/mcp-registration.libsonnet';
[{
  host: horse.host,
  path: horse.path,
  backend: 'http://%s:%d' % [horse.backendHost, horse.backendPort],
  enabled: horse.publishRoute,
  allowedTools: [
    'create_purchase_draft',
    'find_duplicate_candidates',
    'get_household_context',
    'get_purchase',
    'get_settlement',
    'list_pending_reviews',
    'list_unmatched_observations',
    'search_items',
    'search_purchases',
  ],
}]
