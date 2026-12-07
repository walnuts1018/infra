local x86_64_v3 = import 'x86-64-v3.libsonnet';
{
  priorityClassName: 'agr-learning',
  nodeSelector: x86_64_v3.nodeSelector,
  topologySpreadConstraints: [
    {
      maxSkew: 1,
      topologyKey: 'kubernetes.io/hostname',
      whenUnsatisfiable: 'ScheduleAnyway',
      labelSelector: {
        matchLabels: {
          'app.kubernetes.io/name': 'agr-workflow',
        },
      },
    },
  ],
  securityContext: {
    runAsNonRoot: true,
    runAsUser: 10001,
    runAsGroup: 10001,
    seccompProfile: { type: 'RuntimeDefault' },
  },
  imagePullSecrets: [{ name: 'ghcr-login-secret' }],
}
