function(app)
  local scyllaClientCertExternalSecret = (import 'client-cert-external-secret.libsonnet')(app);
  local scyllaServingCaExternalSecret = (import 'serving-ca-external-secret.libsonnet')(app);
  {
    env: [
      {
        name: 'SCYLLA_CA_CERT_PATH',
        value: '/etc/certs/scylla-db/ca.crt',
      },
      {
        name: 'SCYLLA_CLIENT_CERT_PATH',
        value: '/etc/certs/scylla-db-client/tls.crt',
      },
      {
        name: 'SCYLLA_CLIENT_KEY_PATH',
        value: '/etc/certs/scylla-db-client/tls.key',
      },
    ],
    volumes: [
      {
        name: 'scylla-db-ca-cert',
        secret: {
          secretName: scyllaServingCaExternalSecret.spec.target.name,
          items: [
            {
              key: 'tls.crt',
              path: 'ca.crt',
            },
          ],
        },
      },
      {
        name: 'scylla-db-client-cert',
        secret: {
          secretName: scyllaClientCertExternalSecret.spec.target.name,
          items: [
            {
              key: 'tls.crt',
              path: 'tls.crt',
            },
            {
              key: 'tls.key',
              path: 'tls.key',
            },
          ],
        },
      },
    ],
    volumeMounts: [
      {
        name: 'scylla-db-ca-cert',
        mountPath: '/etc/certs/scylla-db',
        readOnly: true,
      },
      {
        name: 'scylla-db-client-cert',
        mountPath: '/etc/certs/scylla-db-client',
        readOnly: true,
      },
    ],
  }
