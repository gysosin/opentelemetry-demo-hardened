# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# otelcol-contrib rebuilt with the OpenTelemetry Collector Builder (ocb) from the upstream release manifest,
# on the newest Go toolchain and with bumped modules (the prebuilt upstream image bundles an old alertmanager and Go).
ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:636f4705d07bbacc1cc9c7abde2fd42caa3ec85103556a9743e2b2db0809bd3b
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:599c3cd7597b84aa149c4282beecc8c6d4e1cb5c95dc8d982e70cd0a2a9147a2

FROM ${BUILD_IMAGE} AS builder
ARG OTELCOL_VERSION=0.165.0
# tags can move; the build fails unless the tag still points at this commit
ARG RELEASES_COMMIT=b9425f263115f328bc3bd4e65b825101b499f144
ARG GO_BUMPS="github.com/prometheus/alertmanager@v0.35.0 github.com/andybalholm/brotli@v1.3.0 github.com/jackc/pgx/v5@v5.13.0"
RUN apk add --no-cache curl bash
WORKDIR /src
RUN git clone --depth 1 --branch v${OTELCOL_VERSION} https://github.com/open-telemetry/opentelemetry-collector-releases.git . \
 && test "$(git rev-parse HEAD)" = "${RELEASES_COMMIT}"
# OBI source (checksum-verified by the upstream script) is required by the manifest's replace.
RUN ./scripts/prepare-obi.sh otelcol-contrib
RUN CGO_ENABLED=0 go install -trimpath -ldflags="-s -w" go.opentelemetry.io/collector/cmd/builder@v${OTELCOL_VERSION}
WORKDIR /src/distributions/otelcol-contrib
RUN "$(go env GOPATH)/bin/builder" --skip-compilation --config manifest.yaml
WORKDIR /src/distributions/otelcol-contrib/_build
RUN go get ${GO_BUMPS} && go mod tidy
RUN CGO_ENABLED=0 go build -trimpath -tags grpcnotrace -ldflags "-s -w" -o /otelcol-contrib .

FROM ${RUNTIME_IMAGE}
COPY --from=builder /otelcol-contrib /otelcol-contrib
COPY --from=builder /src/distributions/otelcol-contrib/config.yaml /etc/otelcol-contrib/config.yaml
USER 10001:10001
ENTRYPOINT ["/otelcol-contrib"]
CMD ["--config", "/etc/otelcol-contrib/config.yaml"]
EXPOSE 4317 4318 55679
