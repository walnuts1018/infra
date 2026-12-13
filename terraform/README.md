# Terraform stacks

Burrito and local OpenTofu use the same stack HCL, AWS S3 state, encryption passphrase and state lock. Local execution does not depend on kurumi being available.

Configure your AWS profile for state access and the AWS provider, Google Application Default Credentials (for Google stacks), and 1Password CLI integration with the desktop app. For local runs, select the personal account with `export OP_ACCOUNT="$(op --account my account get --format json | jq -r '.id')"` and unset `OP_CONNECT_HOST`, `OP_CONNECT_TOKEN` and `OP_SERVICE_ACCOUNT_TOKEN` so the provider uses that account through the desktop app. The existing stack encryption passphrase belongs in an ignored `local.auto.tfvars` file (`state_passphrase`, or `bootstrap_state_passphrase` for bootstrap). Include any other stack-specific input variables there as needed.

```sh
cd terraform/stacks/cloudflare
tofu init
tofu plan
tofu apply
```

The runner uses AWS Roles Anywhere and native provider credential chains. The bootstrap and google-cloud-auth stacks publish runner identity information to 1Password, which External Secrets synchronizes automatically.

## 1Password items

Items in the `Terraform Runner` vault use names based on their contents:

- `terraform-<stack>` is a Secure Note for that stack's `state_passphrase` and other stack-only inputs.
- `terraform-runner-connect` is a Secure Note for the Connect token used by OpenTofu runners. The token is scoped to the `Terraform Runner` and `kurumi` vaults.
- `terraform-<stack>-aws-identity` and `terraform-<stack>-wif` are generated AWS and Google Cloud runner credentials.
- `terraform-provider-seaweedfs-s3` is a Login item for the SeaweedFS S3 provider's username and password.

Application login items such as `terraform-oidc-<application>` belong in the `kurumi` vault because applications consume them directly. Keep application credentials separate from credentials used by the runner itself.
