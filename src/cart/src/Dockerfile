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

ARG BUILD_IMAGE=cgr.dev/chainguard/dotnet-sdk:latest-dev@sha256:3df4b36970671ef8acad2281e68f20518c01fb731d3bfcb8ed56480215d15a3a
ARG RUNTIME_IMAGE=cgr.dev/chainguard/aspnet-runtime:latest@sha256:5b9697925335d7ca7503afd1f222066b8ffb6498a6f1f48a70ba6dca6dfd8f41
ARG HEALTH_PROBE_BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:9cbc2d08823a882efcd6702d85dba08831efbb8d2de4fe8cc20bae62294ea5fb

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
