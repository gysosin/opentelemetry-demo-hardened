# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# firepit rebuilt from the release tag with the newest Go toolchain and bumped modules.
ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:9cbc2d08823a882efcd6702d85dba08831efbb8d2de4fe8cc20bae62294ea5fb
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:fc42af33e643f20d08baf03cddcc1c02ba57052dfb02edb0d79f3fc47bcea8d9

FROM ${BUILD_IMAGE} AS builder
ARG FIREPIT_VERSION=v0.3.0
# tags can move; the build fails unless the tag still points at this commit
ARG FIREPIT_COMMIT=12a89a5e852cccc1e8fada08929831cda575bc75
ARG GO_BUMPS="golang.org/x/net@v0.62.0"
RUN apk add --no-cache curl
WORKDIR /src
RUN git clone --depth 1 --branch ${FIREPIT_VERSION} https://github.com/florianl/firepit.git . \
 && test "$(git rev-parse HEAD)" = "${FIREPIT_COMMIT}"
RUN go get ${GO_BUMPS} && go mod tidy
# make generate downloads the d3 web assets that are embedded in the binary
RUN make generate && CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o /firepit ./cmd/firepit

FROM ${RUNTIME_IMAGE}
WORKDIR /app
COPY --from=builder /firepit /app/firepit
USER 65532:65532
EXPOSE 4317 4318 8080
CMD ["./firepit"]
