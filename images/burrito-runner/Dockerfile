# syntax=docker/dockerfile:1
FROM ghcr.io/opentofu/opentofu:1.13.1-minimal@sha256:dfbc3f0a8bed0adfa2cf49ff418f158afe24080eea6d6e748db8799fc4553db6 AS opentofu
FROM ghcr.io/padok-team/burrito:v0.16.0@sha256:bdb88d91221809f8cdf796c7cd8704ac14b2c63e829ca92ede1ffa604d8a94b1 AS burrito
FROM public.ecr.aws/rolesanywhere/credential-helper:latest@sha256:0dcc7f1bc7630d3bea5c80b9073ac1e6df8da32d5c1ee5b57b2bae5314647ebf AS helper
FROM debian:bookworm-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git gnupg openssh-client && rm -rf /var/lib/apt/lists/* && groupadd -g 65532 burrito && useradd -u 65532 -g 65532 -m -d /home/burrito burrito && mkdir -p /runner/bin /home/burrito/.ssh && chown -R 65532:65532 /runner /home/burrito
COPY --from=burrito /usr/local/bin/burrito /usr/local/bin/burrito
COPY --from=helper /usr/local/bin/aws_signing_helper /usr/local/bin/aws_signing_helper
RUN aws_signing_helper version
ENV HOME=/home/burrito
USER 65532:65532
WORKDIR /home/burrito
RUN --mount=type=bind,from=opentofu,source=/usr/local/bin,target=/opt/tofu \
    version=$(/opt/tofu/tofu version | sed -n '1s/^OpenTofu v//p') && \
    test -n "$version" && install -D /opt/tofu/tofu "/runner/bin/OpenTofu/$version/tofu"
ENTRYPOINT ["burrito"]
