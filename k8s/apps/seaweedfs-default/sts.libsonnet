local policy = import 'policy.libsonnet';

local providerByName(providers, name) = std.filter(
  function(provider) provider.name == name,
  providers,
)[0];

local subjectsForRole(p, role) =
  if std.objectHas(role, 'subjectPatterns') then
    role.subjectPatterns
  else
    [m.value for m in p.mappings if m.claim == 'sub' && m.role == role.name];

local trustPolicy(providers, role) =
  local p = if std.objectHas(role, 'provider') then providerByName(providers, role.provider) else null;
  local subjects = if p == null then [] else subjectsForRole(p, role);
  assert p == null || std.length(subjects) > 0 : 'STS role ' + role.name + ' must have oidc:sub restrictions';
  {
    Version: '2012-10-17',
    Statement: [
      {
        Effect: 'Allow',
        Principal: { Federated: '*' },
        Action: ['sts:AssumeRoleWithWebIdentity'],
      } + if p == null then {} else {
        Condition: {
          StringEquals: {
            'oidc:iss': p.issuer,
            'oidc:aud': p.clientId,
          },
          StringLike: {
            'oidc:sub': subjects,
          },
        },
      },
    ],
  };

local provider(p) = {
  name: p.name,
  type: p.type,
  enabled: true,
  config: {
    issuer: p.issuer,
    clientId: p.clientId,
    jwksUri: p.jwksUri,
    [if std.objectHas(p, 'tlsCaCert') then 'tlsCaCert']: p.tlsCaCert,
    roleMapping: {
      rules: [
        { claim: mapping.claim, value: mapping.value, role: policy.roleArn(mapping.role) }
        for mapping in p.mappings
      ],
      defaultRole: policy.roleArn(p.defaultRole),
    },
  },
};

local role(providers, r) = {
  roleName: r.name,
  roleArn: policy.roleArn(r.name),
  attachedPolicies: r.policies,
  trustPolicy: trustPolicy(providers, r),
};

{
  build(sts):: {
    sts: {
      tokenDuration: sts.tokenDuration,
      maxSessionLength: sts.maxSessionLength,
      issuer: sts.issuer,
      signingKey: '{{ .' + sts.signingKeyProperty + ' | b64enc }}',
      providers: [provider(p) for p in sts.providers],
    },
    policies: [
      { name: p.name, document: policy.document(p.statements) }
      for p in sts.policies
    ],
    roles: [role(sts.providers, r) for r in sts.roles],
  },
}
