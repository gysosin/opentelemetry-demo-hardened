# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/jdk:latest-dev@sha256:03b9cce44cdb9aa554f2d39386ef4600b6c7abf2920cb481cae3873b4b49336b
ARG RUNTIME_IMAGE=cgr.dev/chainguard/jre:latest@sha256:1173cd7ad3db14b6755d6d86daf7118abedff96d6efd95b9f4d7793a4d38ec9a
ARG HEALTH_PROBE_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:636f4705d07bbacc1cc9c7abde2fd42caa3ec85103556a9743e2b2db0809bd3b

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
