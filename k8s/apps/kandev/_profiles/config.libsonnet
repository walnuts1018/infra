{
  executor: {
    name: 'kurumi',
    type: 'k8s',
    config: {
      auth_mode: 'in_cluster',
      namespace: 'kandev-agents',
      request_timeout_seconds: '30',
    },
  },
  profile: {
    name: 'default',
    config: {
      platform: 'linux/amd64',
      main_container: 'kandev-agent',
      pod_template_yaml: importstr '../../kandev-agents/_profiles/pod-template.yaml',
      'workspace.mode': 'managed_pvc',
      'workspace.size': '32Gi',
      'workspace.storage_class': 'kandev-xfs',
      'workspace.access_modes': '["ReadWriteOnce"]',
    },
    prepare_script: importstr '../../kandev-agents/_profiles/prepare.sh',
    env_vars: [
      { key: std.splitLimit(line, '=', 1)[0], value: std.splitLimit(line, '=', 1)[1] }
      for line in std.split(importstr '../../kandev-agents/_profiles/environment.env', '\n')
      if line != ''
    ],
  },
}
