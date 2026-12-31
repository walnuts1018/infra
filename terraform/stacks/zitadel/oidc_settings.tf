# ZITADELインスタンス全体のOIDCトークン有効期限をIaCで明示固定する。
resource "zitadel_default_oidc_settings" "default" {
  # Pomeriumの`cookie_expire`(`12h`、`k8s/apps/pomerium/_configs/config.yaml`)より十分長く保つことで、`identity_manager`が裏でZITADELの単回使用Refresh Tokenをローテーションしてしまう事故を防ぎつつ、他アプリのローカルJWT検証の露出上限も1日以内に抑える。
  access_token_lifetime = "24h0m0s"
  id_token_lifetime     = "24h0m0s"

  # 長期間使うMCPクライアントの不要な再認証を減らしつつ、未使用クライアントの自動失効と定期的な再認証上限を維持する。
  refresh_token_expiration      = "4320h0m0s" # 180日
  refresh_token_idle_expiration = "720h0m0s"  # 30日

  lifecycle {
    prevent_destroy = true
  }
}
