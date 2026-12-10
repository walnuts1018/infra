# syntax=docker/dockerfile:1
FROM ghcr.io/argoproj-labs/terraform-controller-for-argocd/runner:0.1.0 AS runner

FROM public.ecr.aws/rolesanywhere/credential-helper:latest AS helper
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git gnupg openssh-client tini && rm -rf /var/lib/apt/lists/* && groupadd -g 65532 runner && useradd -u 65532 -g 65532 -m -d /home/runner runner && mkdir -p /tmp/plugin-cache && chown 65532:65532 /tmp/plugin-cache
COPY --from=runner /usr/local/bin/runner /usr/local/bin/runner
COPY --from=runner /usr/local/bin/tofu /usr/local/bin/tofu
COPY --from=helper /usr/local/bin/aws_signing_helper /usr/local/bin/aws_signing_helper
RUN aws_signing_helper version
ENV TF_PLUGIN_CACHE_DIR=/tmp/plugin-cache HOME=/home/runner
USER 65532:65532
WORKDIR /home/runner
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/runner"]
