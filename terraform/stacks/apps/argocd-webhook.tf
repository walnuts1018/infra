resource "random_id" "argocd_webhook" {
  byte_length = 32
}

resource "onepassword_item" "argocd_webhook" {
  vault    = var.onepassword_vault
  title    = "terraform-argocd-webhook-secret"
  category = "password"
  password = random_id.argocd_webhook.hex
}

import {
  to = github_repository_webhook.argocd
  id = "infra:729748784"
}

resource "github_repository_webhook" "argocd" {
  repository = "infra"
  active     = true
  events     = ["push"]

  configuration {
    url          = "https://argocd.walnuts.dev/api/webhook"
    content_type = "json"
    insecure_ssl = false
    secret       = random_id.argocd_webhook.hex
  }
}

import {
  to = github_repository_webhook.argocd_applicationset
  id = "infra:729769628"
}

resource "github_repository_webhook" "argocd_applicationset" {
  repository = "infra"
  active     = true
  events     = ["push"]

  configuration {
    url          = "https://argocd.walnuts.dev/api/applicationset/webhook"
    content_type = "json"
    insecure_ssl = false
    secret       = random_id.argocd_webhook.hex
  }
}
