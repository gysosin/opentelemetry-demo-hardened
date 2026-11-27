# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Upstream envoy binary (links only glibc) on a hardened glibc base; the Ubuntu layer of the official image is dropped.
ARG ENVOY_IMAGE=envoyproxy/envoy:v1.40.2@sha256:8de97e654644827d62afdbf7e1d3dc9fee01a8690d410dd1c63a30dc6b6cecbb
ARG ROOTFS_IMAGE=cgr.dev/chainguard/wolfi-base:latest@sha256:4cf5932a0f95a88af352f77e4efa67480cab0e1f7a48f0eddca3cce003a7c0fb
ARG HEALTH_PROBE_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:636f4705d07bbacc1cc9c7abde2fd42caa3ec85103556a9743e2b2db0809bd3b
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:a96ba3c8d5ffc646e1092c03d72000b5e2ccd9f6cda695d6342a0e31ce4d52ee

FROM ${ENVOY_IMAGE} AS envoy

# sh + envsubst for the config template, installed into a fresh root so the apk database lists them.
FROM ${ROOTFS_IMAGE} AS rootfs
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      busybox gettext glibc ld-linux ca-certificates-bundle wolfi-baselayout && rm -rf /out/var/cache/apk/*

# TCP health probe (same check as upstream's bash /dev/tcp).
FROM ${HEALTH_PROBE_IMAGE} AS tcp-probe
WORKDIR /src
RUN printf '%s\n' 'package main' 'import ("net";"os";"time")' \
      'func main(){c,err:=net.DialTimeout("tcp",os.Args[1],3*time.Second);if err!=nil{os.Exit(1)};c.Close()}' > main.go && \
    go mod init tcpprobe && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /tcp-probe .

FROM ${RUNTIME_IMAGE}
COPY --from=rootfs /out/ /
COPY --from=envoy /usr/local/bin/envoy /usr/local/bin/envoy
COPY --from=tcp-probe /tcp-probe /usr/bin/tcp-probe

WORKDIR /home/envoy
COPY ./src/frontend-proxy/envoy.tmpl.yaml envoy.tmpl.yaml

ARG ENVOY_PORT=8080
ARG ENVOY_ADMIN_PORT=10000
EXPOSE ${ENVOY_PORT}
EXPOSE ${ENVOY_ADMIN_PORT}

USER 65532
ENTRYPOINT ["/bin/sh", "-c", "envsubst < envoy.tmpl.yaml > /tmp/envoy.yaml && exec envoy -c /tmp/envoy.yaml"]
