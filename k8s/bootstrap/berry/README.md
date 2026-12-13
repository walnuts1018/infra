# berry

`nix/berry` の ARM64 イメージを cheese の USB SSD に書き込む。OS と K3s は Flake で更新する。更新前には SQLite の整合したバックアップと server token をセットでクラスター外に保管する。NixOS のロールバックは K3s のデータを戻さない。

初回だけ、管理者専用の 1Password Vault `k8s-management` で `mise run berry:identity` を実行する。Mac では OpenSSL 3 を使用する。CA 秘密鍵はクラスターに配布しない。復旧時に初期化を繰り返さず、必ず同じ `berry-identity` を使う。

`berry` context を設定し、対象ブランチを main にマージした後に `mise run berry:bootstrap` を実行する。Helmfile は初回と復旧時のテンプレート生成専用。通常は `berry-root` が自身と管理コンポーネントを同期する。管理 UI は `kubectl --context berry -n argocd port-forward svc/argocd-server 8443:443` とローカル管理者で復旧できる。

証明書の期限は発行から 365 日。期限前に `mise run berry:renew` で CA・JWT 鍵・Redis パスワードを維持してリーフを更新し、同じ Git revision で berry の bootstrap と各 Spoke の join を再実行する。
