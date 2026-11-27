# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/dotnet-sdk:latest-dev@sha256:620ecbabfaffbc05eeed3870c4bd177e9313f5cab4766404486602a3ad25d884
ARG RUNTIME_IMAGE=cgr.dev/chainguard/aspnet-runtime:latest@sha256:3ae0eddd2cadf2ac521705463cef53de51f5fbe15b805250707701f66344fdb8

FROM --platform=${BUILDPLATFORM} ${BUILD_IMAGE} AS builder
ARG TARGETARCH
ARG BUILD_CONFIGURATION=Release
USER root
WORKDIR /src
COPY ["/src/accounting/", "Accounting/"]
COPY ["/pb/demo.proto", "Accounting/src/protos/demo.proto"]
RUN dotnet restore "./Accounting/Accounting.csproj" -r linux-$TARGETARCH
WORKDIR "/src/Accounting"

RUN dotnet build "./Accounting.csproj" -r linux-$TARGETARCH -c $BUILD_CONFIGURATION -o /app/build

# -----------------------------------------------------------------------------

FROM builder AS publish
ARG TARGETARCH
ARG BUILD_CONFIGURATION=Release
RUN dotnet publish "./Accounting.csproj" -r linux-$TARGETARCH -c $BUILD_CONFIGURATION -o /app/publish /p:UseAppHost=false \
 && mkdir -p /var/log/opentelemetry/dotnet

# -----------------------------------------------------------------------------

FROM ${RUNTIME_IMAGE}
WORKDIR /app
COPY --from=publish /app/publish .
# Runtime image has no shell, so instrument.sh cannot run: its environment is set here instead.
COPY --from=publish --chown=65532:65532 /var/log/opentelemetry /var/log/opentelemetry

ENV CORECLR_PROFILER_PATH=/app/OpenTelemetry.AutoInstrumentation.Native.so \
    OTEL_DOTNET_AUTO_REDIRECT_ENABLED=false \
    ASPNETCORE_HOSTINGSTARTUPASSEMBLIES=OpenTelemetry.AutoInstrumentation.AspNetCoreBootstrapper \
    CORECLR_ENABLE_PROFILING=1 \
    CORECLR_PROFILER="{918728DD-259F-4A6A-AC2B-B85E1B658318}" \
    DOTNET_STARTUP_HOOKS=/app/OpenTelemetry.AutoInstrumentation.StartupHook.dll \
    OTEL_DOTNET_AUTO_HOME=/app \
    OTEL_DOTNET_AUTO_RULE_ENGINE_ENABLED=false \
    OTEL_DOTNET_AUTO_TRACES_ADDITIONAL_SOURCES=Accounting.Consumer

ENTRYPOINT ["dotnet", "Accounting.dll"]
