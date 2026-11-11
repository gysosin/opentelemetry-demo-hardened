# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# The runtime stays on a -dev image because Playwright's chromium needs system libraries,
# installed with apk (no shell/apk in the non-dev image).
ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:14cedd98a16366409aa2b50c427b9b31c57eb5d29ea1f503b13c7456011f727a
ARG RUNTIME_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:14cedd98a16366409aa2b50c427b9b31c57eb5d29ea1f503b13c7456011f727a

FROM ${BUILD_IMAGE} AS builder
USER root

# Some native deps (pyo3/maturin) do not support Python 3.15 yet, build them against the stable ABI
ENV PYO3_USE_ABI3_FORWARD_COMPATIBILITY=1
# --without-pip: the venv pip would ship a vendored, vulnerable setuptools (CVE-2025-47273); install with the builder pip
RUN python -m venv --without-pip /venv
ENV PATH="/venv/bin:$PATH"

COPY ./src/load-generator/requirements.txt .
RUN pip --python /venv/bin/python install --no-cache-dir --require-hashes -r requirements.txt

FROM ${RUNTIME_IMAGE}
USER root
WORKDIR /usr/src/app/
# Playwright downloads its own chromium, so keep only the shared libraries the apk chromium pulls in
# (pin them as explicit packages, then drop the apk chromium itself: its CVE fixes lag in the free repo)
RUN apk info | sort > /tmp/before \
    && apk add --no-cache chromium \
    && apk info | sort > /tmp/after \
    && apk add --no-cache $(comm -13 /tmp/before /tmp/after | grep -v '^chromium') \
    && apk del --no-cache chromium chromium-lang \
    && rm /tmp/before /tmp/after
COPY --from=builder /venv /venv
ENV PATH="/venv/bin:$PATH" \
    PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers
RUN playwright install chromium \
    && chmod -R a+rX /opt/pw-browsers
COPY ./src/load-generator/locustfile.py .
COPY ./src/load-generator/people.json .
USER nonroot
ENTRYPOINT ["locust", "--skip-log-setup"]
