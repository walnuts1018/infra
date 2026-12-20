local biscuit = import '../../components/biscuit.libsonnet';
local app = import 'app.json5';

local backupBuckets = [
  'burrito',
  'horse',
  'ipu',
  'mcl-playground',
  'misskey',
  'netbox-media',
  'netbox-scripts',
  'oekaki-dengon-game',
  'penpot',
  'picca',
  'stalwart',
  'visual-regression-tracker',
];

local rcloneConf = |||
  [kurumi]
  type = s3
  provider = SeaweedFS
  env_auth = true
  region = us-east-1
  endpoint = http://seaweedfs-default-s3.seaweedfs.svc.cluster.local:8333

  [biscuit]
  type = s3
  provider = SeaweedFS
  region = %s
  endpoint = %s
  force_path_style = true
  no_check_bucket = true
  upload_cutoff = 16M
||| % [biscuit.region, biscuit.endpoint];

local backupPaths = [
  'agr-ai/worker-runs/models/**',
];

local filtersTxt = std.lines(
  ['+ /' + p for p in backupPaths] + ['+ /' + b + '/**' for b in backupBuckets] + ['- *']
);

(import '../../components/configmap.libsonnet') {
  name: app.name + '-rclone',
  namespace: app.namespace,
  labels: (import '../../components/labels.libsonnet')(app.name),
  data: {
    'rclone.conf': rcloneConf,
    'filters.txt': filtersTxt,
  },
}
