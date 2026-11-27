# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Runtime is chainguard/glibc-dynamic plus only python and the shared libraries Playwright's chromium links
# (installed with apk into a fresh root so the package database still lists every library for scanners).
ARG BUILD_IMAGE=cgr.dev/chainguard/python:latest-dev@sha256:69e90282a0f83fcd7a8f3e94e93755f6d3e340280639c2bf6440522085c6ae90
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:a96ba3c8d5ffc646e1092c03d72000b5e2ccd9f6cda695d6342a0e31ce4d52ee
ARG ROOTFS_IMAGE=${BUILD_IMAGE}

FROM ${BUILD_IMAGE} AS builder
USER root

# Some native deps (pyo3/maturin) do not support Python 3.15 yet, build them against the stable ABI
ENV PYO3_USE_ABI3_FORWARD_COMPATIBILITY=1
# --without-pip: the venv pip would ship a vendored, vulnerable setuptools (CVE-2025-47273); install with the builder pip
RUN python -m venv --without-pip /venv
ENV PATH="/venv/bin:$PATH"

COPY ./src/load-generator/requirements.txt .
RUN pip --python /venv/bin/python install --no-cache-dir --require-hashes -r requirements.txt
# Playwright downloads its own chromium (the apk chromium's CVE fixes lag in the free repo)
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers
# Playwright's bundled node lags on security fixes: after installing chromium, point the driver at Wolfi's nodejs (runtime apk root)
RUN playwright install chromium && chmod -R a+rX /opt/pw-browsers \
    && ln -sf /usr/bin/node "$(python -c 'import os,playwright;print(os.path.dirname(playwright.__file__))')/driver/node"

FROM ${ROOTFS_IMAGE} AS rootfs
USER root
COPY ./src/load-generator/prune_apk.py /prune_apk.py
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      python-3.15 nodejs-26 glibc ld-linux ca-certificates-bundle wolfi-baselayout \
      alsa-lib at-spi2-core avahi-libs cairo cups-libs dbus-libs font-opensans fontconfig freetype fribidi \
      glib harfbuzz libatk-1.0 libatk-bridge-2.0 libdrm libexpat1 libnspr libnss libx11 libxcb libxcomposite \
      libxdamage libxext libxfixes libxkbcommon libxrandr mesa-gbm pango libudev \
    # apk dependencies drag in a second python (script dep of at-spi2-core), pip wheel and LLVM/mesa GPU drivers (headless
    # chromium renders in software). sqlite-libs stays: chromium's NSS aborts at start without libsqlite3. Drop them (files and database entries); the other packages stay in the database.
    && python /prune_apk.py /out python-3.13-base py3-pip-wheel mesa-libgallium libLLVM-23 \
    # wolfi-baselayout has no nonroot user: add it (chainguard's uid/gid and home, chromium needs a writable HOME)
    && echo 'nonroot:x:65532:65532:nonroot:/home/nonroot:/usr/sbin/nologin' >> /out/etc/passwd \
    && echo 'nonroot:x:65532:' >> /out/etc/group \
    && install -d -o 65532 -g 65532 /out/home/nonroot \
    && rm -rf /out/var/cache/apk/*

FROM ${RUNTIME_IMAGE}
COPY --from=rootfs /out/ /
WORKDIR /usr/src/app/
COPY --from=builder /venv /venv
ENV PATH="/venv/bin:$PATH" \
    PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers
COPY --from=builder /opt/pw-browsers /opt/pw-browsers
COPY ./src/load-generator/locustfile.py .
COPY ./src/load-generator/people.json .
USER nonroot
ENTRYPOINT ["locust", "--skip-log-setup"]
