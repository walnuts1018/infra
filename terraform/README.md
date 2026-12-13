# Local OpenTofu

Local runs use the same encrypted S3 state as Burrito and do not depend on kurumi. Authenticate to AWS with the `walnuts1018` profile and use the personal 1Password account:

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

For Google Cloud stacks, provide a short-lived token from the authenticated gcloud account:

```sh
export GOOGLE_OAUTH_ACCESS_TOKEN="$(gcloud auth print-access-token)"
```

The remaining local-only inputs are read from these `Terraform Runner` items with `op item get --reveal --format json`:

- `bootstrap`: `state_passphrase` from `terraform-bootstrap-state` and `runner_ca_certificate` from `terraform-bootstrap-inputs`.
- `google-cloud-auth`: `state_passphrase`, `issuer_uri`, `jwks_json` and `billing_account_id` from `terraform-google-cloud-auth`.
- `zitadel`: `zitadel_google_idp_client_secret` from `terraform-zitadel`.

The `bootstrap`, `aws-identity` and `google-cloud-auth` stacks are run locally because they configure runner identities or require AWS SSO administrator access.
