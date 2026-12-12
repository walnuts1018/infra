# Terraform stacks

The Burrito runner executes OpenTofu in Kubernetes. Local OpenTofu commands use the same S3 backend declared in HCL and load variables from the Burrito Jsonnet configuration and referenced Kubernetes Secrets.

Set `AWS_PROFILE` to an AWS profile that can read and write the state bucket, then run commands through `scripts/terraform-local`:

```sh
AWS_PROFILE=infra-bootstrap scripts/terraform-local cloudflare init -reconfigure
AWS_PROFILE=infra-bootstrap scripts/terraform-local cloudflare plan
AWS_PROFILE=infra-bootstrap scripts/terraform-local cloudflare apply
```

The helper loads the stack's configured variables without printing their values. `tofu apply` keeps its normal interactive approval prompt. The S3 backend lock prevents local commands and Burrito from applying the same state at the same time.

The helper needs `kubectl` access to the selected stack's referenced Secrets. It uses OpenTofu and Jsonnet from `mise.toml`. Choose an AWS profile with only the S3 state permissions required for the stack when one is available; `infra-bootstrap` is shown as an example profile.
