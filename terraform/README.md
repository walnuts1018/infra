# Terraform stacks

Burrito and local OpenTofu use the same stack HCL, S3 state, encryption passphrase and state lock. No repository-specific wrapper or Kubernetes access is needed for local execution.

Configure your AWS profile for state access and the AWS provider, Google Application Default Credentials (for Google stacks), and the 1Password desktop integration (set `OP_ACCOUNT` to your account). Alternatively, the 1Password provider supports its native service account environment variable. The existing stack encryption passphrase belongs in an ignored `local.auto.tfvars` file (`state_passphrase`, or `bootstrap_state_passphrase` for bootstrap). Include any other stack-specific input variables there as needed.

```sh
cd terraform/stacks/cloudflare
tofu init
tofu plan
tofu apply
```

The runner uses AWS Roles Anywhere and native provider credential chains. The bootstrap and google-cloud-auth stacks publish runner identity information to 1Password, which External Secrets synchronizes automatically.
