# Terraform stacks

Burrito and local OpenTofu use the same stack HCL, AWS S3 state, encryption passphrase and state lock. Local execution does not depend on kurumi being available.

Configure the `walnuts1018` AWS profile and 1Password CLI integration with the desktop app. For local runs, select the personal account and pass the stack's encrypted-state passphrase from its `Terraform Runner` item:

```sh
export OP_ACCOUNT="$(op --account my account get --format json | jq -r '.id')"
unset OP_CONNECT_HOST OP_CONNECT_TOKEN OP_SERVICE_ACCOUNT_TOKEN
export AWS_PROFILE=walnuts1018
stack=cloudflare
export TF_VAR_state_passphrase="$(op --account my item get "terraform-${stack}" --vault 'Terraform Runner' --fields state_passphrase --reveal)"
cd "terraform/stacks/$stack"
tofu init
tofu apply
```

Google stacks can use the authenticated gcloud user for local execution with `export GOOGLE_OAUTH_ACCESS_TOKEN="$(gcloud auth print-access-token)"`. This uses a short-lived token; the runner uses Workload Identity Federation instead.

For the `bootstrap` stack, read `state_passphrase` from `terraform-bootstrap-state` and `runner_ca_certificate` from `terraform-bootstrap-inputs`. For `google-cloud-auth`, read `state_passphrase`, `issuer_uri`, `jwks_json` and `billing_account_id` from `terraform-google-cloud-auth`. Use `op item get --reveal --format json` and `jq -r` to pass these values through `TF_VAR_*` environment variables; this avoids saving them in files and lets local applies run while kurumi is unavailable.

The `bootstrap`, `aws-identity` and `google-cloud-auth` states use the `bootstrap-rebuilt-v2`, `aws-identity-rebuilt-v2` and `google-cloud-auth-rebuilt` S3 keys. Previous encrypted state objects remain untouched at their existing keys for recovery. These foundation stacks are run locally because they provision the identities used by the runners or require AWS SSO administrator access.

The runner uses AWS Roles Anywhere and native provider credential chains. The bootstrap and google-cloud-auth stacks publish runner identity information to 1Password, which External Secrets synchronizes automatically.

## 1Password items

Items in the `Terraform Runner` vault use names based on their contents:

- `terraform-<stack>` is a Secure Note for that stack's `state_passphrase` and other stack-only inputs.
- `terraform-bootstrap-state` stores the bootstrap state encryption passphrase; `terraform-bootstrap-inputs` stores the public Runner CA certificate.
- `terraform-google-cloud-auth` stores the Google Cloud auth stack passphrase and non-secret provider configuration.
- `terraform-runner-connect` is a Secure Note for the Connect token used by OpenTofu runners. The token is scoped to the `Terraform Runner` and `kurumi` vaults.
- `terraform-<stack>-aws-identity` and `terraform-<stack>-wif` are generated AWS and Google Cloud runner credentials.
- `terraform-provider-seaweedfs-s3` is a Login item for the SeaweedFS S3 provider's username and password.

Application login items such as `terraform-oidc-<application>` belong in the `kurumi` vault because applications consume them directly. Keep application credentials separate from credentials used by the runner itself.
