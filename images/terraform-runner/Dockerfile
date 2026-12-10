# syntax=docker/dockerfile:1
FROM ghcr.io/argoproj-labs/terraform-controller-for-argocd/runner:0.1.0 AS runner

FROM scratch AS helper-amd64
ADD --checksum=sha256:3553fdc515e5682541a9ebdd37031ec7f461169aa13ccbb6fbd5b7259644113d https://rolesanywhere.amazonaws.com/releases/1.8.6/X86_64/Linux/Amzn2023/aws_signing_helper /aws_signing_helper

FROM scratch AS helper-arm64
ADD --checksum=sha256:b8a1800a9f483674a376170e1eabc0796a4ad3b7ac048670de9346975e9925dc https://rolesanywhere.amazonaws.com/releases/1.8.6/Aarch64/Linux/Amzn2023/aws_signing_helper /aws_signing_helper

FROM helper-${TARGETARCH} AS helper
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git gnupg openssh-client tini && rm -rf /var/lib/apt/lists/* && groupadd -g 65532 runner && useradd -u 65532 -g 65532 -m -d /home/runner runner && mkdir -p /tmp/plugin-cache && chown 65532:65532 /tmp/plugin-cache
COPY --from=runner /usr/local/bin/runner /usr/local/bin/runner
COPY --from=runner /usr/local/bin/tofu /usr/local/bin/tofu
COPY --from=helper --chmod=0755 /aws_signing_helper /usr/local/bin/aws_signing_helper
ENV TF_PLUGIN_CACHE_DIR=/tmp/plugin-cache HOME=/home/runner
USER 65532:65532
WORKDIR /home/runner
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/runner"]
