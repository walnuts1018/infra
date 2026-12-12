local stacks = import '../../../terraform/stack-names.json';
local certificateNames = '[' + std.join(', ', ["'terraform-" + stack + "'" for stack in stacks]) + ']';
local policy(name, resource, expression) = [
  {
    apiVersion: 'admissionregistration.k8s.io/v1',
    kind: 'ValidatingAdmissionPolicy',
    metadata: { name: name },
    spec: {
      failurePolicy: 'Fail',
      matchConstraints: {
        resourceRules: [{
          apiGroups: ['cert-manager.io'],
          apiVersions: ['v1'],
          operations: ['CREATE', 'UPDATE'],
          resources: [resource],
        }],
      },
      validations: [{ expression: expression, message: 'The Terraform CA is restricted to Terraform runner identities' }],
    },
  },
  {
    apiVersion: 'admissionregistration.k8s.io/v1',
    kind: 'ValidatingAdmissionPolicyBinding',
    metadata: { name: name },
    spec: {
      policyName: name,
      validationActions: ['Deny'],
    },
  },
];
policy(
  'terraform-ca-certificates',
  'certificates',
  |||
    object.spec.issuerRef.name != 'terraform-ca' ||
    (request.namespace == 'terraform-runner' &&
     object.spec.issuerRef.kind == 'ClusterIssuer' &&
     object.metadata.name in %s &&
     !has(object.spec.subject) &&
     !has(object.spec.literalSubject) &&
     !has(object.spec.dnsNames) &&
     !has(object.spec.uris) &&
     !has(object.spec.ipAddresses) &&
     !has(object.spec.emailAddresses) &&
     !has(object.spec.otherNames) &&
     object.spec.commonName == object.metadata.name &&
     object.spec.secretName == object.metadata.name + '-certificate' &&
     (!has(object.spec.isCA) || !object.spec.isCA))
  ||| % certificateNames,
) + policy(
  'terraform-ca-certificate-requests',
  'certificaterequests',
  |||
    object.spec.issuerRef.name != 'terraform-ca' ||
    (request.userInfo.username == 'system:serviceaccount:cert-manager:cert-manager' &&
     request.namespace == 'terraform-runner' &&
     object.spec.issuerRef.kind == 'ClusterIssuer' &&
     (!has(object.spec.isCA) || !object.spec.isCA))
  |||
)
