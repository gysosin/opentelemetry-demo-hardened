# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:69e90282a0f83fcd7a8f3e94e93755f6d3e340280639c2bf6440522085c6ae90
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:a96ba3c8d5ffc646e1092c03d72000b5e2ccd9f6cda695d6342a0e31ce4d52ee
ARG ROOTFS_IMAGE=${BUILD_IMAGE}

FROM ${BUILD_IMAGE} AS builder

USER root
WORKDIR /app

# Dependencies go into a venv that is copied to the shell-less runtime image
# Some native deps (pyo3/maturin) do not support Python 3.15 yet, build them against the stable ABI
ENV PYO3_USE_ABI3_FORWARD_COMPATIBILITY=1
# --without-pip: the venv pip would ship a vendored, vulnerable setuptools (CVE-2025-47273); install with the builder pip
RUN python -m venv --without-pip /venv
ENV PATH="/venv/bin:$PATH"

COPY src/agent/requirements.txt src/agent/requirements-overrides.txt ./

# requirements-overrides.txt: cbor2 6.x (GHSA-p6xp-9h6j-r278) although openfeature-flagd-core 2.0.0 caps cbor2<6;
# flagd-core only calls cbor2.dumps(canonical=True), whose output is identical. Drop it once flagd-core allows cbor2 6.
RUN pip --python /venv/bin/python install --no-cache-dir --require-hashes -r requirements.txt && \
    pip --python /venv/bin/python install --no-cache-dir --require-hashes --no-deps -r requirements-overrides.txt

# -----------------------------------------------------------------------------

# Python from apk in a fresh root without sqlite-libs (nothing here imports sqlite3; the package database
# still lists every other package for scanners)
FROM ${ROOTFS_IMAGE} AS rootfs
USER root
COPY ./src/load-generator/prune_apk.py /prune_apk.py
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      python-3.15 glibc ld-linux ca-certificates-bundle wolfi-baselayout \
    && python /prune_apk.py /out sqlite-libs \
    && echo 'nonroot:x:65532:65532:nonroot:/home/nonroot:/usr/sbin/nologin' >> /out/etc/passwd \
    && echo 'nonroot:x:65532:' >> /out/etc/group \
    && install -d -o 65532 -g 65532 /out/home/nonroot \
    && rm -rf /out/var/cache/apk/*

FROM ${RUNTIME_IMAGE}
COPY --from=rootfs /out/ /

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/venv/bin:$PATH"
WORKDIR /app

COPY --from=builder /venv /venv

COPY src/agent/src src
COPY src/shared/tools.py src/agents
COPY src/agent/run.py .

ARG AGENT_PORT=8010
EXPOSE ${AGENT_PORT}

USER nonroot
ENTRYPOINT ["python", "run.py"]
