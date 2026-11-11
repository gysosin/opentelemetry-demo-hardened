# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# flagd rebuilt from the release tag with the newest Go toolchain and bumped modules.
ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:f450a170b9601bb864ba86e5d3418eb8009434378f2b0565a8eb5c82774f4b51
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:fc42af33e643f20d08baf03cddcc1c02ba57052dfb02edb0d79f3fc47bcea8d9

FROM ${BUILD_IMAGE} AS builder
ARG FLAGD_VERSION=v0.18.2
# tags can move; the build fails unless the tag still points at this commit
ARG FLAGD_COMMIT=71490eb4de5cc590de53ffbda99813ff41b8366c
# Modules flagged by the scanner, bumped to the fixed releases.
ARG GO_BUMPS="golang.org/x/net@v0.62.0 github.com/go-jose/go-jose/v4@v4.1.6"
WORKDIR /src
RUN git clone --depth 1 --branch flagd/${FLAGD_VERSION} https://github.com/open-feature/flagd.git . \
 && test "$(git rev-parse HEAD)" = "${FLAGD_COMMIT}"
# Upstream builds flagd inside a go.work with ./core (the module alone does not build).
RUN go work init ./core ./flagd && cd flagd && GOWORK=off go get ${GO_BUMPS}
RUN CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -X main.version=${FLAGD_VERSION}" -o /flagd-build ./flagd/main.go

FROM ${RUNTIME_IMAGE}
COPY --from=builder /flagd-build /flagd-build
USER 65532:65532
ENTRYPOINT ["/flagd-build"]
