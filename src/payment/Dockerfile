# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=docker.io/library/node:26.13.0-slim@sha256:5adad64f9a1fca2d51972caa65983634c8a774eb300d72b20f7f2a0f60368072
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:a96ba3c8d5ffc646e1092c03d72000b5e2ccd9f6cda695d6342a0e31ce4d52ee
ARG NODE_ROOTFS_IMAGE=cgr.dev/chainguard/node:latest-dev@sha256:6b4750c1dcc90d5d7f56fa7c3b0dcb4cc46702f2764ae388c0e7d2ccf8f56f02
ARG OTEL_AGENT_IMAGE=ghcr.io/open-telemetry/opentelemetry-operator/autoinstrumentation-nodejs:0.82.0-3@sha256:609216a9e468279bd41b56829c1fd5e73cb29b5b1002ed95921bf59da854e09a

FROM ${OTEL_AGENT_IMAGE} AS otelagent

# -----------------------------------------------------------------------------

FROM ${BUILD_IMAGE} AS builder

WORKDIR /usr/src/app/

COPY ./src/payment/package.json package.json
COPY ./src/payment/package-lock.json package-lock.json

RUN npm ci --omit=dev

# -----------------------------------------------------------------------------

# Node runtime without npm/node-gyp (build-only tools with open advisories): install just nodejs and its
# libraries into a fresh root with apk, so the package database still lists every library for scanners.
FROM ${NODE_ROOTFS_IMAGE} AS node-rootfs
USER root
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      nodejs-26 glibc ld-linux ca-certificates-bundle wolfi-baselayout && rm -rf /out/var/cache/apk/*

FROM ${RUNTIME_IMAGE}
COPY --from=node-rootfs /out/ /
ENTRYPOINT ["/usr/bin/node"]

WORKDIR /usr/src/app/

COPY --from=builder /usr/src/app/node_modules/ node_modules/

# Path and NODE_OPTIONS value match what the OpenTelemetry Operator injects, so a
# statically built image and an operator-injected pod behave identically. Changing
# either breaks that equivalence.
COPY --from=otelagent /autoinstrumentation /otel-auto-instrumentation-nodejs

COPY ./pb/demo.proto demo.proto

COPY ./src/payment/charge.js charge.js
COPY ./src/payment/index.js index.js
COPY ./src/payment/logger.js logger.js

ARG PAYMENT_PORT=50051
EXPOSE ${PAYMENT_PORT}

ENV NODE_OPTIONS="--require /otel-auto-instrumentation-nodejs/autoinstrumentation.js"

CMD ["index.js"]
