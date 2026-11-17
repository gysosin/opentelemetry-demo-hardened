# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Find eligible builder and runner images on Docker Hub. We use Ubuntu/Debian
# instead of Alpine to avoid DNS resolution issues in production.
#
# https://hub.docker.com/r/hexpm/elixir/tags?name=ubuntu
# https://hub.docker.com/_/ubuntu/tags
#
# This file is based on these images:
#
#   - https://hub.docker.com/r/hexpm/elixir/tags - for the build image
#   - https://hub.docker.com/_/debian/tags?name=bookworm-20250610-slim - for the release image
#   - https://pkgs.org/ - resource for finding needed packages
#   - Ex: docker.io/hexpm/elixir:1.20.5-erlang-28.5.0.8-debian-trixie-20261104-slim
#
ARG BUILD_IMAGE=docker.io/hexpm/elixir:1.20.5-erlang-28.5.0.8-debian-trixie-20261104-slim@sha256:26e960d196dcd1f77e2be65e1c82ff8c22e3a688dc7efeb590484d767c5b1930
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:cb7aa4681bef604e99ad3fb6fb365330a3ca24fcee56df0b60b27ac4983409eb
ARG HEALTH_PROBE_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:9cbc2d08823a882efcd6702d85dba08831efbb8d2de4fe8cc20bae62294ea5fb
ARG APK_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest-dev@sha256:1163d1e59aca3fa5cf73c23d5af2f25f88925ceac20dedf9bbd109372628b167

# TCP health probe (same check as upstream's bash /dev/tcp).
FROM ${HEALTH_PROBE_IMAGE} AS tcp-probe
WORKDIR /src
RUN printf '%s\n' 'package main' 'import ("net";"os";"time")' \
      'func main(){c,err:=net.DialTimeout("tcp",os.Args[1],3*time.Second);if err!=nil{os.Exit(1)};c.Close()}' > main.go && \
    go mod init tcpprobe && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /tcp-probe .

# Shell and utilities for the release scripts, installed with apk into a fresh root (no busybox): dash is /bin/sh,
# coreutils/sed/grep/gawk cover dirname, cut, date, dd, od, sed, grep and awk. The apk db is kept so scanners see every package.
FROM ${APK_IMAGE} AS shell-rootfs
USER root
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      dash coreutils sed grep gawk glibc ld-linux wolfi-baselayout && rm -rf /out/var/cache/apk/* \
    && ln -sf dash /out/usr/bin/sh
COPY --from=tcp-probe /tcp-probe /out/usr/bin/tcp-probe

FROM ${BUILD_IMAGE} AS base

# install build dependencies
RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential git \
  && rm -rf /var/lib/apt/lists/*

# prepare build dir
WORKDIR /app

# install hex + rebar
RUN mix local.hex --force \
  && mix local.rebar --force

FROM base AS test

# set test ENV
ENV MIX_ENV="test"

COPY ./src/flagd-ui/mix.exs ./src/flagd-ui/mix.lock ./
RUN mix deps.get --only $MIX_ENV

COPY ./src/flagd/demo.flagd.json ../flagd/demo.flagd.json
COPY ./src/flagd-ui/config config
COPY ./src/flagd-ui/priv priv
COPY ./src/flagd-ui/lib lib
COPY ./src/flagd-ui/test test

RUN mix test \
  && touch /tmp/flagd-ui-tests-passed

FROM base AS builder

# set build ENV
ENV MIX_ENV="prod"

# BuildKit skips unused stages, so depend on the test marker to require tests before building the release.
COPY --from=test /tmp/flagd-ui-tests-passed /tmp/flagd-ui-tests-passed

# install mix dependencies
COPY ./src/flagd-ui/mix.exs ./src/flagd-ui/mix.lock ./
RUN mix deps.get --only $MIX_ENV
RUN mkdir config

# copy compile-time config files before we compile dependencies
# to ensure any relevant config change will trigger the dependencies
# to be re-compiled.
COPY ./src/flagd-ui/config/config.exs ./src/flagd-ui/config/${MIX_ENV}.exs ./src/flagd-ui/config/runtime.exs config/
RUN mix deps.compile

RUN mix assets.setup

COPY ./src/flagd-ui/priv priv

COPY ./src/flagd-ui/lib lib

COPY ./src/flagd-ui/assets assets

# compile assets
RUN mix assets.deploy

# Compile the release
RUN mix compile

COPY ./src/flagd-ui/rel rel
RUN mix release

# start a new build stage so that the final image will only contain
# the compiled release and other runtime necessities
FROM ${RUNTIME_IMAGE} AS final

# The release scripts need /bin/sh and a few utilities: dash + coreutils etc. (no busybox)
COPY --from=shell-rootfs /out/ /
USER 65532

ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8
# no locale files in the runtime image; force UTF-8 file names in the VM
ENV ELIXIR_ERL_OPTIONS="+fnu"

# set runner ENV
ENV MIX_ENV="prod"

# Only copy the final release from the build stage
COPY --from=builder --chown=65532:0 /app/_build/${MIX_ENV}/rel/flagd_ui /app/

# ERTS links libtinfo (ncurses), which distroless lacks; copy it from the build image (arch-neutral glob)
COPY --from=builder /usr/lib/*-linux-gnu/libtinfo.so.6* /opt/libtinfo/
# The Erlang crypto NIF needs OpenSSL 3 with SM4; Wolfi's OpenSSL lacks EVP_sm4_*, so use the build image's (Debian) libcrypto (+ zlib, zstd)
COPY --from=builder /usr/lib/*-linux-gnu/libcrypto.so.3 /usr/lib/*-linux-gnu/libz.so.1* /usr/lib/*-linux-gnu/libzstd.so.1* /opt/libtinfo/
ENV LD_LIBRARY_PATH=/opt/libtinfo

WORKDIR "/app"

ARG FLAGD_UI_PORT=4000
EXPOSE ${FLAGD_UI_PORT}

# If using an environment that doesn't automatically reap zombie processes, it is
# advised to add an init process such as tini via `apt-get install`
# above and adding an entrypoint. See https://github.com/krallin/tini for details
# ENTRYPOINT ["/tini", "--"]

ENTRYPOINT []
# open-files limit (65536) is set by compose `ulimits`, so no shell wrapper is needed
CMD ["/app/bin/server"]
