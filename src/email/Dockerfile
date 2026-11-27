# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/ruby:latest-dev@sha256:a90f73ee05e47148e49ce3d9993443e5077cef090c56c93396c54c57045461b1
ARG RUNTIME_IMAGE=cgr.dev/chainguard/ruby:latest@sha256:0ff55afff5e7b88774ed428e144c4269c5e851977246926f44ea5b9cdac1f4ae

FROM ${BUILD_IMAGE} AS builder

ENV BUNDLE_PATH=/bundle
WORKDIR /email_server

COPY ./src/email/Gemfile Gemfile
COPY ./src/email/Gemfile.lock Gemfile.lock

USER root
RUN bundle install && chown -R nonroot:nonroot /bundle

FROM ${RUNTIME_IMAGE}

COPY --from=builder /bundle/ /bundle/

WORKDIR /email_server

COPY ./src/email/views/ views/

COPY ./src/email/Gemfile Gemfile
COPY ./src/email/Gemfile.lock Gemfile.lock
COPY ./src/email/email_server.rb email_server.rb

ARG EMAIL_PORT=6060
EXPOSE ${EMAIL_PORT}
# the hardened runtime has no bundler: resolve the bundled gems through GEM_PATH
ENV GEM_PATH=/bundle/ruby/4.0.0:/usr/lib/ruby/gems/4.0.0
ENTRYPOINT ["ruby", "email_server.rb"]
