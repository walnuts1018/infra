function(registrations)
  local unique(values) = std.length(values) == std.length(std.set(values));
  local privateScopes(registration) = std.get(registration, 'privateScopes', []);
  local validScopes(scopes) =
    std.isArray(scopes) &&
    std.all(std.map(function(scope)
                      std.isString(scope) && std.length(scope) > 0 && std.length(std.split(scope, ' ')) == 1,
                    scopes));
  local read = std.set(std.flattenArrays(std.map(function(r) r.readScopes, registrations)));
  local restricted = std.set(std.flattenArrays(std.map(privateScopes, registrations)));
  assert unique(std.map(function(r) r.slug, registrations)) : 'Duplicate MCP resource slug';
  assert unique(std.map(function(r) r.uri, registrations)) : 'Duplicate MCP resource URI';
  assert std.all(std.map(function(r)
                           std.isString(r.slug) &&
                           std.isString(r.displayName) &&
                           std.isString(r.uri) &&
                           std.startsWith(r.uri, 'https://') &&
                           validScopes(r.readScopes) &&
                           std.length(r.readScopes) > 0 &&
                           validScopes(privateScopes(r)),
                         registrations)) : 'Invalid MCP resource registration';
  assert std.length(std.setInter(read, restricted)) == 0 : 'MCP private scopes cannot be granted by dynamic client registration';
  {
    readScopes: read,
    mintResources: [
      {
        slug: r.slug,
        uri: r.uri,
        backend_kind: 'mint',
        display_name: r.displayName,
        scopes: [{ name: scope } for scope in std.set(r.readScopes + privateScopes(r))],
      }
      for r in registrations
    ],
  }
