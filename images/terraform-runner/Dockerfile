# syntax=docker/dockerfile:1
FROM ghcr.io/argoproj-labs/terraform-controller-for-argocd/runner:0.1.0@sha256:0ce9702006fb389f2acab616c0408e9a94eb746fffeafe1660e6f4fc5f50aa60 AS runner

FROM public.ecr.aws/rolesanywhere/credential-helper:latest@sha256:0dcc7f1bc7630d3bea5c80b9073ac1e6df8da32d5c1ee5b57b2bae5314647ebf AS helper
FROM debian:bookworm-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git gnupg openssh-client tini && rm -rf /var/lib/apt/lists/* && groupadd -g 65532 runner && useradd -u 65532 -g 65532 -m -d /home/runner runner && mkdir -p /tmp/plugin-cache && chown 65532:65532 /tmp/plugin-cache
COPY --from=runner /usr/local/bin/runner /usr/local/bin/runner
COPY --from=runner /usr/local/bin/tofu /usr/local/bin/tofu
COPY --from=helper /usr/local/bin/aws_signing_helper /usr/local/bin/aws_signing_helper
RUN aws_signing_helper version
ENV TF_PLUGIN_CACHE_DIR=/tmp/plugin-cache HOME=/home/runner
USER 65532:65532
WORKDIR /home/runner
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/runner"]
