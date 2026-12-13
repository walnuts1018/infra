# ZITADEL stack

This stack manages ZITADEL configuration, including the Google identity provider used by `auth.walnuts.dev`.

## Google OAuth client secret rotation

Add a second client secret to the `auth.walnuts.dev` OAuth client in the `walnuts-dev-498009` Google Cloud project. Store the new value in the `zitadel_google_idp_client_secret` field of the `terraform-zitadel` Secure Note in the Terraform Runner vault. Keep the previous Google client secret active until this stack has applied the new value and Google sign-in has been verified, then revoke the previous secret in Google Auth Platform.

When kurumi is unavailable, apply the stack locally with the personal 1Password account and AWS SSO credentials:

```sh
export OP_ACCOUNT="$(op --account my account get --format json | jq -r '.id')"
unset OP_CONNECT_HOST OP_CONNECT_TOKEN OP_SERVICE_ACCOUNT_TOKEN
export AWS_PROFILE=walnuts1018
export TF_VAR_state_passphrase="$(op --account my item get terraform-zitadel --vault 'Terraform Runner' --fields state_passphrase --reveal)"
export TF_VAR_zitadel_google_idp_client_secret="$(op --account my item get terraform-zitadel --vault 'Terraform Runner' --fields zitadel_google_idp_client_secret --reveal)"
mise exec -- tofu -chdir=terraform/stacks/zitadel apply
```
