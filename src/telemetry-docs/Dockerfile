# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Two-stage build: Generate service-centric Markdown with Weaver, then serve with mkdocs

ARG WEAVER_IMAGE=docker.io/otel/weaver:v0.28.0@sha256:5857bb81d8cc7ed608cdcae37c4b459eb020f21dd4acade35f7933cd6762fbcc
ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:9f76d277ca81d3079eb3be24c742de3b6598f032fc9943fed6951ff99e581d02
ARG NGINX_BUILD_IMAGE=cgr.dev/chainguard/wolfi-base:latest@sha256:ae9575b121f5776e2f04e192064bc2c5665af9d1c425d620dc773aca31698712
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:cb7aa4681bef604e99ad3fb6fb365330a3ca24fcee56df0b60b27ac4983409eb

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

# Stage 3: nginx with the OTel module on Wolfi (no Alpine)
# Wolfi has no nginx OTel module package: build ngx_otel_module from the pinned nginx-otel commit against Wolfi's
# nginx source (same version and --with-compat as the Wolfi nginx binary), grpc, protobuf and opentelemetry-cpp.
FROM ${NGINX_BUILD_IMAGE} AS module-builder
USER root
RUN apk add --no-cache build-base cmake git linux-headers pcre2-dev zlib-dev openssl-dev perl \
      nginx-mainline-src grpc-dev protobuf-dev protobuf-static systemd-dev abseil-cpp-dev opentelemetry-cpp-dev c-ares-dev re2-dev
RUN git clone https://github.com/nginxinc/nginx-otel /nginx-otel \
    && git -C /nginx-otel checkout --quiet e3b6c98b1556e4c82cec39acc7be91a62449fa84 \
    && test "$(git -C /nginx-otel rev-parse HEAD)" = e3b6c98b1556e4c82cec39acc7be91a62449fa84 \
    && git clone https://github.com/open-telemetry/opentelemetry-proto /otel-proto \
    && git -C /otel-proto checkout --quiet a8951735f7801e8adfaec5c0ace9262771cfec6e \
    && test "$(git -C /otel-proto rev-parse HEAD)" = a8951735f7801e8adfaec5c0ace9262771cfec6e
WORKDIR /usr/src/nginx
RUN ./auto/configure --with-compat --with-threads --with-file-aio --with-http_ssl_module --with-http_v2_module \
      --with-http_realip_module --with-http_addition_module --with-http_sub_module --with-http_flv_module \
      --with-http_mp4_module --with-http_gunzip_module --with-http_gzip_static_module --with-http_auth_request_module \
      --with-http_random_index_module --with-http_secure_link_module --with-http_degradation_module \
      --with-http_slice_module --with-http_stub_status_module >/dev/null
RUN cmake -S /nginx-otel -B /build -DCMAKE_BUILD_TYPE=Release -DNGX_OTEL_NGINX_BUILD_DIR=/usr/src/nginx/objs \
      -DNGX_OTEL_GRPC=package -DNGX_OTEL_SDK=package -DNGX_OTEL_PROTO_DIR=/otel-proto \
    && cmake --build /build -j"$(nproc)" && strip /build/ngx_otel_module.so

# nginx, the module's runtime libraries, bash (config templating, health-check probe via /dev/tcp) and envsubst in a fresh root with apk,
# so the package database still lists every library for scanners.
FROM ${NGINX_BUILD_IMAGE} AS rootfs
USER root
COPY ./src/load-generator/prune_apk.py /prune_apk.py
RUN apk add --no-cache python-3.13
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      nginx-mainline nginx-mainline-mime-types bash gettext-envsubst grpc-1.85 libopentelemetry-cpp1 \
      glibc ld-linux ca-certificates-bundle wolfi-baselayout \
    # libopentelemetry-cpp1 drags in curl (the OTLP/HTTP exporter, unused: the module exports over gRPC), its kerberos/ldap/sqlite
    # stack; drop them (files and database entries) so scanners do not flag libraries the module never loads
    && python3 /prune_apk.py /out libcurl-openssl4 heimdal-libs cyrus-sasl-heimdal-libs krb5-libs krb5-conf libldap-2.6 \
         sqlite-libs libnghttp2-14 nghttp3 ngtcp2 libpsl libidn2 libunistring \
         libverto lmdb gdbm keyutils-libs libcom_err openssl-3.6-libcrypto openssl-3.6-libssl \
    # wolfi-baselayout has no nonroot user: add it (chainguard's uid/gid), nginx temp dirs must be writable
    && echo 'nonroot:x:65532:65532:nonroot:/home/nonroot:/usr/sbin/nologin' >> /out/etc/passwd \
    && echo 'nonroot:x:65532:' >> /out/etc/group \
    && install -d -o 65532 -g 65532 /out/var/lib/nginx/tmp /out/home/nonroot \
    && rm -rf /out/var/cache/apk/*
COPY --from=module-builder /build/ngx_otel_module.so /out/usr/lib/nginx/modules/ngx_otel_module.so

FROM ${RUNTIME_IMAGE}
COPY --from=rootfs /out/ /
USER nonroot

COPY --from=site-builder /app/site /static
COPY src/telemetry-docs/nginx.conf.template /nginx.conf.template

ARG TELEMETRY_DOCS_PORT=8000
EXPOSE ${TELEMETRY_DOCS_PORT}

STOPSIGNAL SIGQUIT

# Start nginx
CMD ["/bin/bash", "-c", "envsubst '$OTEL_COLLECTOR_HOST $OTEL_COLLECTOR_PORT_GRPC $OTEL_SERVICE_NAME $TELEMETRY_DOCS_PORT' < /nginx.conf.template > /tmp/nginx.conf && exec nginx -e /dev/stderr -c /tmp/nginx.conf -g 'daemon off;'"]
