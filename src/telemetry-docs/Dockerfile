# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Two-stage build: Generate service-centric Markdown with Weaver, then serve with mkdocs

ARG WEAVER_IMAGE=docker.io/otel/weaver:v0.28.0@sha256:5857bb81d8cc7ed608cdcae37c4b459eb020f21dd4acade35f7933cd6762fbcc
ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:9f76d277ca81d3079eb3be24c742de3b6598f032fc9943fed6951ff99e581d02
# The runtime needs a shell (envsubst) and the nginx otel module, so it is the newest patched nginx-unprivileged alpine-otel
ARG RUNTIME_IMAGE=docker.io/nginxinc/nginx-unprivileged:alpine-otel@sha256:d3c3765065f95ae1b98396275d445b687a1a0611561505afa584335359209213

# Stage 1: Generate Markdown files from telemetry schema using Weaver
FROM ${WEAVER_IMAGE} AS registry-builder

WORKDIR /home/weaver

# Copy the telemetry schema and templates, owned by the running user
COPY --chown=weaver:weaver telemetry-schema ./telemetry-schema
COPY --chown=weaver:weaver src/telemetry-docs/templates ./templates

RUN /weaver/weaver registry generate \
    --registry=./telemetry-schema \
    --templates=./templates \
    markdown \
    ./docs

RUN /weaver/weaver registry package \
    --registry=./telemetry-schema \
    --resolved-schema-uri=https://opentelemetry.io/schemas/1.40.0 \
    --output=./docs/schema \
    --v2

# Stage 2: Build static site
FROM ${BUILD_IMAGE} AS site-builder

USER root

WORKDIR /app

COPY src/telemetry-docs/requirements.txt /app/requirements.txt

RUN pip install --no-cache-dir --require-hashes -r requirements.txt

COPY src/telemetry-docs/mkdocs.yml /app/mkdocs-base.yml
COPY --from=registry-builder /home/weaver/docs /app/docs

RUN mv /app/docs/mkdocs.yml /app/mkdocs.yml && \
    mkdocs build --clean

# Stage 3: Serve with nginx (tiny!)
FROM ${RUNTIME_IMAGE}

# Pull in Alpine security fixes newer than the base image
USER root
# Alpine has no libxml2 >= 2.15.4; nothing here uses xslt/njs (the only libxml2 users), so remove them
RUN apk upgrade --no-cache && apk del --no-cache nginx-module-xslt nginx-module-njs libxslt libxml2
USER 101

COPY --from=site-builder /app/site /static
COPY src/telemetry-docs/nginx.conf.template /nginx.conf.template

ARG TELEMETRY_DOCS_PORT=8000
EXPOSE ${TELEMETRY_DOCS_PORT}

STOPSIGNAL SIGQUIT

# Start nginx
CMD ["/bin/sh" , "-c" , "envsubst '$OTEL_COLLECTOR_HOST $OTEL_COLLECTOR_PORT_GRPC $OTEL_SERVICE_NAME $TELEMETRY_DOCS_PORT' < /nginx.conf.template > /etc/nginx/nginx.conf && exec nginx -g 'daemon off;'"]
