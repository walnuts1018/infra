locals {
  api_patches = {
    for node, peer in {
      cake   = "192.168.13.25"
      hotate = "192.168.13.26"
      lemon  = "192.168.13.19"
      } : node => templatefile("${path.module}/patches/api.yaml.tftpl", {
        peer = peer
        pod  = templatefile("${path.module}/../../../k8s/bootstrap/talos/kube-vip.yaml", { peer = peer })
    })
  }
}
