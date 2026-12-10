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
    spec: { policyName: name, validationActions: ['Deny'] },
  },
];
policy(
  'terraform-ca-certificates',
  'certificates',
  |||
    object.spec.issuerRef.name != 'terraform-ca' ||
    (request.namespace in ['terraform-aws-identity', 'terraform-aws-ses', 'terraform-cloudflare', 'terraform-google-cloud', 'terraform-b2', 'terraform-zitadel', 'terraform-netbird', 'terraform-seaweedfs', 'terraform-secrets'] &&
     object.metadata.name == request.namespace &&
     object.spec.commonName == request.namespace &&
     object.spec.secretName == request.namespace + '-certificate' &&
     (!has(object.spec.isCA) || !object.spec.isCA))
  |||
) + policy(
  'terraform-ca-certificate-requests',
  'certificaterequests',
  |||
    object.spec.issuerRef.name != 'terraform-ca' ||
    (request.userInfo.username == 'system:serviceaccount:cert-manager:cert-manager' &&
     request.namespace in ['terraform-aws-identity', 'terraform-aws-ses', 'terraform-cloudflare', 'terraform-google-cloud', 'terraform-b2', 'terraform-zitadel', 'terraform-netbird', 'terraform-seaweedfs', 'terraform-secrets'] &&
     (!has(object.spec.isCA) || !object.spec.isCA))
  |||
)
