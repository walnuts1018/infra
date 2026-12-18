function(registrations)
  local unique(values) = std.length(values) == std.length(std.set(values));
  assert unique(std.map(function(r) r.slug, registrations)) : 'Duplicate MCP resource slug';
  assert unique(std.map(function(r) r.uri, registrations)) : 'Duplicate MCP resource URI';
  assert std.all(std.map(function(r)
                           std.isString(r.slug) &&
                           std.isString(r.displayName) &&
                           std.isString(r.uri) &&
                           std.startsWith(r.uri, 'https://') &&
                           std.isArray(r.readScopes) &&
                           std.length(r.readScopes) > 0 &&
                           std.all(std.map(function(scope)
                                             std.isString(scope) && std.length(scope) > 0 && std.length(std.split(scope, ' ')) == 1,
                                           r.readScopes)),
                         registrations)) : 'Invalid MCP resource registration';
  {
    readScopes: std.set(std.flattenArrays(std.map(function(r) r.readScopes, registrations))),
    mintResources: [
      {
        slug: r.slug,
        uri: r.uri,
        backend_kind: 'mint',
        display_name: r.displayName,
        scopes: [{ name: scope } for scope in r.readScopes],
      }
      for r in registrations
    ],
  }
