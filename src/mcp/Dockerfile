# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:14cedd98a16366409aa2b50c427b9b31c57eb5d29ea1f503b13c7456011f727a
ARG RUNTIME_IMAGE=cgr.dev/chainguard/python:latest@sha256:e5322b9d32064a645225b8b2419f11127bcf2d8b9927f9514f0acee1e1d25751

FROM ${BUILD_IMAGE} AS builder

USER root
WORKDIR /app

# Dependencies go into a venv that is copied to the shell-less runtime image
# --without-pip: the venv pip would ship a vendored, vulnerable setuptools (CVE-2025-47273); install with the builder pip
RUN python -m venv --without-pip /venv
ENV PATH="/venv/bin:$PATH"

COPY src/mcp/requirements.txt .

RUN pip --python /venv/bin/python install --no-cache-dir --require-hashes -r requirements.txt

# -----------------------------------------------------------------------------

FROM ${RUNTIME_IMAGE}

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/venv/bin:$PATH"
WORKDIR /app

COPY --from=builder /venv /venv

COPY src/mcp/src src
COPY src/shared/tools.py src/mcp_server
COPY src/mcp/run.py .

ARG MCP_PORT=8011
EXPOSE ${MCP_PORT}

ENTRYPOINT ["python", "run.py"]
