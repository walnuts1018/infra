# Local OpenTofu

Use Burrito to plan and apply Terraform changes by default. Run OpenTofu locally only when Burrito is unavailable or being bootstrapped, or when a documented stack requires access that Burrito does not have. Do not apply a stack locally merely because its Burrito run is delayed or needs investigation.

The local procedure below is for those exceptions. Local runs use the same encrypted S3 state as Burrito and do not depend on kurumi. Authenticate to AWS with the `walnuts1018` profile and use the personal 1Password account:

```sh
export OP_ACCOUNT="$(op --account my account get --format json | jq -r '.id')"
unset OP_CONNECT_HOST OP_CONNECT_TOKEN OP_SERVICE_ACCOUNT_TOKEN
export AWS_PROFILE=walnuts1018
stack=cloudflare
op_field() {
  op --account my item get "$1" --vault 'Terraform Runner' --format json --reveal |
    jq -r --arg label "$2" '.fields[] | select(.label == $label) | .value'
}
state_item="terraform-${stack}"
if [ "$stack" = bootstrap ]; then state_item=terraform-bootstrap-state; fi
export TF_VAR_state_passphrase="$(op_field "$state_item" state_passphrase)"
cd "terraform/stacks/$stack"
if [ "$stack" = bootstrap ]; then
  export TF_VAR_runner_ca_certificate="$(op_field terraform-bootstrap-inputs runner_ca_certificate)"
fi
if [ "$stack" = google-cloud-auth ]; then
  export TF_VAR_issuer_uri="$(op_field terraform-google-cloud-auth issuer_uri)"
  export TF_VAR_jwks_json="$(op_field terraform-google-cloud-auth jwks_json)"
  export TF_VAR_billing_account_id="$(op_field terraform-google-cloud-auth billing_account_id)"
fi
if [ "$stack" = zitadel ]; then
  export TF_VAR_zitadel_google_idp_client_secret="$(op_field terraform-zitadel zitadel_google_idp_client_secret)"
fi
if [ "$stack" = google-cloud ] || [ "$stack" = google-cloud-auth ]; then
  export GOOGLE_OAUTH_ACCESS_TOKEN="$(gcloud auth print-access-token)"
fi
tofu init
tofu apply
```

The bootstrap CA certificate and Google Cloud JWKS are multiline values, so the script reads them from JSON output through `jq` instead of using `op item get --fields`.

The `bootstrap`, `aws-identity` and `google-cloud-auth` stacks are documented exceptions because they configure runner identities or require AWS SSO administrator access. Use Burrito for other stacks unless it is unavailable or being bootstrapped.
