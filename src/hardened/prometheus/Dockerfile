# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Prometheus rebuilt from the release tag with the newest Go toolchain and bumped modules.
# The web UI is not rebuilt: the release's prebuilt prometheus-web-ui tarball is embedded (builtinassets).
ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:636f4705d07bbacc1cc9c7abde2fd42caa3ec85103556a9743e2b2db0809bd3b
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:599c3cd7597b84aa149c4282beecc8c6d4e1cb5c95dc8d982e70cd0a2a9147a2

FROM ${BUILD_IMAGE} AS builder
ARG PROMETHEUS_VERSION=v3.16.0
# tags can move; the build fails unless the tag still points at this commit
ARG PROMETHEUS_COMMIT=e2e28adeee2c5883d000fc82aca6008cfbf7e96d
ARG GO_BUMPS="golang.org/x/net@v0.62.0 github.com/prometheus/alertmanager@v0.35.0"
WORKDIR /src
RUN git clone --depth 1 --branch ${PROMETHEUS_VERSION} https://github.com/prometheus/prometheus.git . \
 && test "$(git rev-parse HEAD)" = "${PROMETHEUS_COMMIT}"
ADD --checksum=sha256:000a45231f6dd22a5703218aad3ee11da125c8a44d1824a27670416c07531001 \
    https://github.com/prometheus/prometheus/releases/download/v3.16.0/prometheus-web-ui-3.16.0.tar.gz /tmp/web-ui.tar.gz
RUN apk add --no-cache bash && mkdir /tmp/ui && tar -xzf /tmp/web-ui.tar.gz -C /tmp/ui \
 && SKIP_UI_BUILD=1 PREBUILT_ASSETS_STATIC_DIR=/tmp/ui/static make assets-compress
RUN go get ${GO_BUMPS} && go mod tidy
RUN CGO_ENABLED=0 go build -trimpath -tags netgo,builtinassets \
      -ldflags "-s -w -X github.com/prometheus/common/version.Version=${PROMETHEUS_VERSION#v}" \
      -o /out/prometheus ./cmd/prometheus \
 && CGO_ENABLED=0 go build -trimpath -tags netgo -ldflags "-s -w" -o /out/promtool ./cmd/promtool \
 && mkdir -p /out/prometheus-data

FROM ${RUNTIME_IMAGE}
COPY --from=builder /out/prometheus /out/promtool /bin/
COPY --from=builder /src/documentation/examples/prometheus.yml /etc/prometheus/prometheus.yml
COPY --from=builder --chown=65534:65534 /out/prometheus-data /prometheus
USER 65534:65534
EXPOSE 9090
VOLUME /prometheus
WORKDIR /prometheus
ENTRYPOINT ["/bin/prometheus"]
CMD ["--config.file=/etc/prometheus/prometheus.yml", "--storage.tsdb.path=/prometheus"]
