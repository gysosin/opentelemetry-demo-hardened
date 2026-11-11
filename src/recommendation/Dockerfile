# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/jdk:latest-dev@sha256:f036aad506ed5706eea3da6d865bebff6835d653200146413839fa44c37989fe
ARG RUNTIME_IMAGE=cgr.dev/chainguard/jre:latest@sha256:f497aca131c1c508967051af16c8f8b404efa174d9064235fa8862ae4877dc5e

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

FROM ${RUNTIME_IMAGE}

WORKDIR /usr/src/app/

COPY --from=builder /usr/src/app/build/libs/recommendation.jar ./recommendation.jar
ENV JAVA_TOOL_OPTIONS="-Xmx300m -XX:+ExitOnOutOfMemoryError"

ARG RECOMMENDATION_PORT=9001
EXPOSE ${RECOMMENDATION_PORT}
ENTRYPOINT [ "java", "-jar", "recommendation.jar" ]
