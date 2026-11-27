# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# PostgreSQL 18 like cgr.dev/chainguard/postgres (same Wolfi packages, same OCI entrypoint, PGDATA, user and initdb dir),
# built into a fresh apk root so the package database still lists every file for scanners, minus sqlite-libs and
# libxslt/libexslt (only the contrib xml2 extension needs them; the demo uses pg_stat_statements only).
# Build from the repo root: docker build -f src/hardened/postgres/Dockerfile -t <tag> .
ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:69e90282a0f83fcd7a8f3e94e93755f6d3e340280639c2bf6440522085c6ae90
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:a96ba3c8d5ffc646e1092c03d72000b5e2ccd9f6cda695d6342a0e31ce4d52ee
ARG ROOTFS_IMAGE=${BUILD_IMAGE}

FROM ${ROOTFS_IMAGE} AS rootfs
USER root
COPY ./src/load-generator/prune_apk.py /prune_apk.py
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      postgresql-18 postgresql-18-client postgresql-18-contrib postgresql-18-oci-entrypoint \
      libxml2-16 libldap-2.7 libLLVM-19 openssl-4.0-libcrypto openssl-4.0-libssl \
      wolfi-baselayout glibc glibc-locale-en ld-linux ca-certificates-bundle busybox bash gosu tzdata \
    && python /prune_apk.py /out sqlite-libs libxslt \
    && rm -f /out/usr/lib/postgresql18/xml2.so /out/usr/share/postgresql18/extension/xml2* \
    && echo 'postgres:x:70:70:PostgreSQL:/home/postgres:/bin/sh' >> /out/etc/passwd \
    && echo 'postgres:x:70:' >> /out/etc/group \
    && install -d -m 700 -o 70 -g 70 /out/home/postgres \
    && install -d -m 777 -o 70 -g 70 /out/var/lib/postgresql /out/var/run/postgresql \
    && install -d /out/var/lib/postgres/initdb \
    && rm -rf /out/var/cache/apk/*

FROM ${RUNTIME_IMAGE}
COPY --from=rootfs /out/ /
# Demo schema and product catalogue are part of the image (official and Chainguard init dirs), so no mount is needed.
COPY ./src/postgresql/init.sql /docker-entrypoint-initdb.d/init.sql
COPY ./src/postgresql/init.sql /var/lib/postgres/initdb/init.sql
ENV PGDATA=/var/lib/postgresql/data \
    SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    LANG=en_US.UTF-8
USER 0
WORKDIR /home/postgres
EXPOSE 5432
ENTRYPOINT ["/usr/bin/docker-entrypoint.sh", "postgres"]
