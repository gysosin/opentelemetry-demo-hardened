# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/ruby:latest-dev@sha256:782523cf9ef4b083e1365651fcd578eba0ce6df8a33f454d8d60a7c61238524a
ARG RUNTIME_IMAGE=cgr.dev/chainguard/ruby:latest@sha256:b37d7a8228febf6ea887872def1eaa4f2157730055c49ec35b055e37ab9ebdc3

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
