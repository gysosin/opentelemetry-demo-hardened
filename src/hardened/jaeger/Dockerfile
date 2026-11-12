# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Jaeger v2 rebuilt from the release tag with the newest Go toolchain and bumped modules.
# The UI is not rebuilt from source: make build-ui downloads the prebuilt jaeger-ui release assets.
ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:9cbc2d08823a882efcd6702d85dba08831efbb8d2de4fe8cc20bae62294ea5fb
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:fc42af33e643f20d08baf03cddcc1c02ba57052dfb02edb0d79f3fc47bcea8d9

FROM ${BUILD_IMAGE} AS builder
ARG JAEGER_VERSION=v2.23.0
# tags can move; the build fails unless the tag still points at this commit
ARG JAEGER_COMMIT=d723f91447f29a345c288f37eb8d1ce7807bc0be
ARG GO_BUMPS="golang.org/x/net@v0.62.0 github.com/andybalholm/brotli@v1.3.0"
RUN apk add --no-cache curl jq bash
WORKDIR /src
RUN git clone --branch ${JAEGER_VERSION} --recurse-submodules https://github.com/jaegertracing/jaeger.git . \
 && test "$(git rev-parse HEAD)" = "${JAEGER_COMMIT}"
RUN make build-ui
RUN go get ${GO_BUMPS} && go mod tidy
RUN CGO_ENABLED=0 go build -trimpath \
      -ldflags "-s -w -X github.com/jaegertracing/jaeger/internal/version.commitSHA=$(git rev-parse HEAD) -X github.com/jaegertracing/jaeger/internal/version.latestVersion=${JAEGER_VERSION}" \
      -o /out/jaeger-linux ./cmd/jaeger

FROM ${RUNTIME_IMAGE}
ENV JAEGER_LISTEN_HOST=0.0.0.0
COPY --from=builder /out/jaeger-linux /cmd/jaeger/jaeger-linux
COPY --from=builder /src/cmd/jaeger/sampling-strategies.json /cmd/jaeger/sampling-strategies.json
EXPOSE 5778 5779 4317 4318 14268 14250 9411 16686 13132 13133
VOLUME ["/tmp"]
ENTRYPOINT ["/cmd/jaeger/jaeger-linux"]
USER 10001:10001
