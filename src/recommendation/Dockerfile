# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/jdk:latest-dev@sha256:f036aad506ed5706eea3da6d865bebff6835d653200146413839fa44c37989fe
ARG RUNTIME_IMAGE=cgr.dev/chainguard/jre:latest@sha256:f497aca131c1c508967051af16c8f8b404efa174d9064235fa8862ae4877dc5e
ARG HEALTH_PROBE_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:f450a170b9601bb864ba86e5d3418eb8009434378f2b0565a8eb5c82774f4b51

FROM --platform=${BUILDPLATFORM} ${BUILD_IMAGE} AS builder
USER root
WORKDIR /usr/src/app/

COPY ./src/recommendation/gradlew* ./src/recommendation/settings.gradle* ./src/recommendation/build.gradle ./
COPY ./src/recommendation/gradle ./gradle

RUN chmod +x ./gradlew
RUN ./gradlew --no-daemon downloadRepos

COPY ./src/recommendation/src ./src
COPY ./pb/ ./proto
RUN ./gradlew --no-daemon bootJar -PprotoSourceDir=./proto

# -----------------------------------------------------------------------------

# TCP health probe (same check as upstream's bash /dev/tcp); the hardened JRE has no shell.
FROM ${HEALTH_PROBE_IMAGE} AS tcp-probe
WORKDIR /src
RUN printf '%s\n' 'package main' 'import ("net";"os";"time")' \
      'func main(){c,err:=net.DialTimeout("tcp",os.Args[1],3*time.Second);if err!=nil{os.Exit(1)};c.Close()}' > main.go && \
    go mod init tcpprobe && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /tcp-probe .

FROM ${RUNTIME_IMAGE}
COPY --from=tcp-probe /tcp-probe /bin/tcp-probe

WORKDIR /usr/src/app/

COPY --from=builder /usr/src/app/build/libs/recommendation.jar ./recommendation.jar
ENV JAVA_TOOL_OPTIONS="-Xmx300m -XX:+ExitOnOutOfMemoryError"

ARG RECOMMENDATION_PORT=9001
EXPOSE ${RECOMMENDATION_PORT}
ENTRYPOINT [ "java", "-jar", "recommendation.jar" ]
