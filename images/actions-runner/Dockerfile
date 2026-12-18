# syntax=docker/dockerfile:1
FROM ghcr.io/falcondev-oss/actions-runner:2.339.0@sha256:5c1f597587c308bd4a2f2106e9e5eb54c2747baf58dfd3b40241fb94c8034de4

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
