# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0
# Copyright 2021 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

ARG BUILD_IMAGE=cgr.dev/chainguard/dotnet-sdk:latest-dev@sha256:620ecbabfaffbc05eeed3870c4bd177e9313f5cab4766404486602a3ad25d884
ARG RUNTIME_IMAGE=cgr.dev/chainguard/aspnet-runtime:latest@sha256:3ae0eddd2cadf2ac521705463cef53de51f5fbe15b805250707701f66344fdb8
ARG HEALTH_PROBE_BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:636f4705d07bbacc1cc9c7abde2fd42caa3ec85103556a9743e2b2db0809bd3b

FROM --platform=$BUILDPLATFORM ${BUILD_IMAGE} AS base
USER root
ARG TARGETARCH

WORKDIR /usr/src/app/

COPY ./src/cart/ ./
COPY ./pb/ ./pb/

RUN dotnet restore ./tests/cart.tests.csproj -r linux-$TARGETARCH

FROM base AS test

RUN dotnet test ./tests/cart.tests.csproj --no-restore --configuration Release \
  && touch /tmp/cart-tests-passed

FROM base AS builder

# BuildKit skips unused stages, so depend on the test marker to require tests before building the release.
COPY --from=test /tmp/cart-tests-passed /tmp/cart-tests-passed

RUN dotnet publish ./src/cart.csproj -r linux-$TARGETARCH --no-restore -o /cart

# -----------------------------------------------------------------------------

# Built from source with a current Go toolchain so the probe carries no stdlib/x-net CVEs.
FROM ${HEALTH_PROBE_BUILD_IMAGE} AS grpc-health-probe
RUN GOBIN=/out CGO_ENABLED=0 go install github.com/grpc-ecosystem/grpc-health-probe@v0.4.62

FROM ${RUNTIME_IMAGE}

WORKDIR /usr/src/app/
COPY --from=builder /cart/ ./
COPY --from=grpc-health-probe /out/grpc-health-probe /bin/grpc_health_probe

ENV DOTNET_HOSTBUILDER__RELOADCONFIGONCHANGE=false

ARG CART_PORT=7070
EXPOSE ${CART_PORT}
ENTRYPOINT [ "./cart" ]
