# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:14cedd98a16366409aa2b50c427b9b31c57eb5d29ea1f503b13c7456011f727a
ARG RUNTIME_IMAGE=cgr.dev/chainguard/python:latest@sha256:e5322b9d32064a645225b8b2419f11127bcf2d8b9927f9514f0acee1e1d25751

FROM ${BUILD_IMAGE} AS builder

USER root
WORKDIR /app

# Dependencies go into a venv that is copied to the shell-less runtime image
# Some native deps (pyo3/maturin) do not support Python 3.15 yet, build them against the stable ABI
ENV PYO3_USE_ABI3_FORWARD_COMPATIBILITY=1
# --without-pip: the venv pip would ship a vendored, vulnerable setuptools (CVE-2025-47273); install with the builder pip
RUN python -m venv --without-pip /venv
ENV PATH="/venv/bin:$PATH"

COPY src/agent/requirements.txt .

RUN pip --python /venv/bin/python install --no-cache-dir --require-hashes -r requirements.txt

# -----------------------------------------------------------------------------

FROM ${RUNTIME_IMAGE}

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

ENTRYPOINT ["python", "run.py"]
