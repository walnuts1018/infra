# syntax=docker/dockerfile:1
FROM ghcr.io/falcondev-oss/actions-runner:2.338.2@sha256:45492c3e7f1490f1607282283dfee5c41d61728ca1d13b46f06b80ada585fd7a

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    curl \
    git \
    libatomic1 \
    pkg-config \
    sudo \
    zstd \
    && rm -rf /var/lib/apt/lists/*

USER runner
