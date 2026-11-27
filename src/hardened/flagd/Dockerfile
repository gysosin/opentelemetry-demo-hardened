# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# flagd rebuilt from the release tag with the newest Go toolchain and bumped modules.
ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:636f4705d07bbacc1cc9c7abde2fd42caa3ec85103556a9743e2b2db0809bd3b
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:599c3cd7597b84aa149c4282beecc8c6d4e1cb5c95dc8d982e70cd0a2a9147a2

FROM ${BUILD_IMAGE} AS builder
ARG FLAGD_VERSION=v0.18.2
# tags can move; the build fails unless the tag still points at this commit
ARG FLAGD_COMMIT=71490eb4de5cc590de53ffbda99813ff41b8366c
# Modules flagged by the scanner, bumped to the fixed releases.
ARG GO_BUMPS="golang.org/x/net@v0.62.0 github.com/go-jose/go-jose/v4@v4.1.6 github.com/klauspost/compress@v1.20.2"
WORKDIR /src
RUN git clone --depth 1 --branch flagd/${FLAGD_VERSION} https://github.com/open-feature/flagd.git . \
 && test "$(git rev-parse HEAD)" = "${FLAGD_COMMIT}"
# Upstream builds flagd inside a go.work with ./core, which makes Go record the main module as (devel) and
# scanners (OSV) then match every past flagd advisory. Build the flagd module alone (GOWORK=off) against the
# released core module (FLAGD_CORE_VERSION, the release the workspace holds), from a one-commit repo rooted at
# the module and tagged with the release version, so Go build info carries `mod .../flagd vX.Y.Z`
# (Go only stamps the VCS tag for a module at the repository root).
ARG FLAGD_CORE_VERSION=v0.19.2
RUN cp -r flagd /mod && cd /mod && export GOWORK=off \
 && go get github.com/open-feature/flagd/core@${FLAGD_CORE_VERSION} ${GO_BUMPS} && go mod tidy \
 && git init -q && git add -A \
 && git -c user.email=build@localhost -c user.name=build commit -qm "flagd ${FLAGD_VERSION}" \
 && git tag ${FLAGD_VERSION} \
 && CGO_ENABLED=0 go build -buildvcs=true -trimpath -ldflags "-s -w -X main.version=${FLAGD_VERSION}" -o /flagd-build . \
 && go version -m /flagd-build | grep -q "mod.*flagd/flagd.*${FLAGD_VERSION}"

FROM ${RUNTIME_IMAGE}
COPY --from=builder /flagd-build /flagd-build
USER 65532:65532
ENTRYPOINT ["/flagd-build"]
