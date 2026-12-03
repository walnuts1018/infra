local deployment = std.parseYaml(importstr '_configs/deployment.yaml');

deployment {
  spec+: {
    template+: {
      metadata+: {
        annotations+: {
          'checksum/profile-sync-script': std.md5(importstr '_scripts/reconcile.py'),
        },
      },
    },
  },
}
