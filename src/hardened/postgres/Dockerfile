# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# PostgreSQL 18 like cgr.dev/chainguard/postgres (same Wolfi packages, same OCI entrypoint, PGDATA, user and initdb dir),
# built into a fresh apk root so the package database still lists every file for scanners, minus sqlite-libs and
# libxslt/libexslt (only the contrib xml2 extension needs them; the demo uses pg_stat_statements only).
# Build from the repo root: docker build -f src/hardened/postgres/Dockerfile -t <tag> .
ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:9f76d277ca81d3079eb3be24c742de3b6598f032fc9943fed6951ff99e581d02
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:cb7aa4681bef604e99ad3fb6fb365330a3ca24fcee56df0b60b27ac4983409eb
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
ENV PGDATA=/var/lib/postgresql/data \
    SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    LANG=en_US.UTF-8
USER 0
WORKDIR /home/postgres
EXPOSE 5432
ENTRYPOINT ["/usr/bin/docker-entrypoint.sh", "postgres"]
