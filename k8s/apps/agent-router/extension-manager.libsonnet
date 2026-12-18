{
  hooks: {
    xdsTranslator: {
      translation: {
        listener: { includeAll: true },
        route: { includeAll: true },
        cluster: { includeAll: true },
        secret: { includeAll: true },
      },
      post: ['Translation', 'Cluster', 'Route'],
    },
  },
  service: {
    fqdn: {
      hostname: 'ai-gateway-controller.envoy-gateway-system.svc.cluster.local',
      port: 1063,
    },
  },
}
