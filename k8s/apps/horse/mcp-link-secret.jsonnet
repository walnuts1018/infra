local ext = import '../../components/external-secret.libsonnet';
local app = import './app.json5';
local registration = import './mcp-registration.libsonnet';
if !registration.publishRoute then [] else
  (ext) {
    name: registration.linkSecretName,
    namespace: app.namespace,
    use_suffix: false,
    data: [
      {
        secretKey: key,
        remoteRef: { key: registration.linkSecretName, property: key },
      }
      for key in ['client-id', 'client-secret']
    ],
  }
