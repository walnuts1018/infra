# Terraform stacks

The Terraform Controller runs OpenTofu in Kubernetes. Local OpenTofu commands render the same stack configuration from Jsonnet, use the same S3 state backend, and load variables from the referenced Kubernetes Secrets.

Set `AWS_PROFILE` to an AWS profile that can read and write the state bucket, then run commands through `scripts/terraform-local`:

```sh
AWS_PROFILE=infra-bootstrap scripts/terraform-local cloudflare init
AWS_PROFILE=infra-bootstrap scripts/terraform-local cloudflare plan
AWS_PROFILE=infra-bootstrap scripts/terraform-local cloudflare apply
```

The helper injects the backend configuration for the command, loads the stack's configured variables without printing their values, and removes the generated backend file when the command exits. `tofu apply` keeps its normal interactive approval prompt. The S3 backend lock prevents local commands and the Terraform Controller from applying the same state at the same time.

The helper needs `kubectl` access to the selected stack's referenced Secrets. It uses OpenTofu and Jsonnet from `mise.toml`. Choose an AWS profile with only the S3 state permissions required for the stack when one is available; `infra-bootstrap` is shown as an example profile.
