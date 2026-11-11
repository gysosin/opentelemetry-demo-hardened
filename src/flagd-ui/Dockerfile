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
#   - Ex: docker.io/hexpm/elixir:1.20.1-erlang-28.5-debian-trixie-20260610-slim
#
ARG BUILD_IMAGE=docker.io/hexpm/elixir:1.20.1-erlang-28.5-debian-trixie-20260610-slim@sha256:d80ab56d5f111c4285f20ea22ade8deafd00968f37722e7c8515070dfe86f98a
ARG RUNTIME_IMAGE=gcr.io/distroless/cc-debian13:debug-nonroot@sha256:c69d16acb50ae6ee26adfb0645467b507753c0eb91c389afad87914cd2ecf6de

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

# The release scripts need /bin/sh, hence the distroless "debug" variant (busybox).
# The bundled ERTS needs glibc OpenSSL 3 + libstdc++, which cc-debian13 provides;
# wolfi/Chainguard OpenSSL lacks SM4 and the Erlang crypto NIF fails to load.
# the release scripts use #!/bin/sh and coreutils; link busybox in
USER root
RUN ["/busybox/sh", "-c", "ln -s /busybox/sh /bin/sh && for a in basename dirname uname sed readlink cat; do ln -sf /busybox/busybox /bin/$a; done"]
USER nonroot

ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8
# distroless has no locale files; force UTF-8 file names in the VM
ENV ELIXIR_ERL_OPTIONS="+fnu"

# set runner ENV
ENV MIX_ENV="prod"

# Only copy the final release from the build stage
COPY --from=builder --chown=nonroot:root /app/_build/${MIX_ENV}/rel/flagd_ui /app/

# ERTS links libtinfo (ncurses), which distroless lacks; copy it from the build image (arch-neutral glob)
COPY --from=builder /usr/lib/*-linux-gnu/libtinfo.so.6* /opt/libtinfo/
ENV LD_LIBRARY_PATH=/opt/libtinfo

WORKDIR "/app"

ARG FLAGD_UI_PORT=4000
EXPOSE ${FLAGD_UI_PORT}

# If using an environment that doesn't automatically reap zombie processes, it is
# advised to add an init process such as tini via `apt-get install`
# above and adding an entrypoint. See https://github.com/krallin/tini for details
# ENTRYPOINT ["/tini", "--"]

ENTRYPOINT []
CMD ["/busybox/sh", "-c", "ulimit -n 65536 && exec /app/bin/server"]
