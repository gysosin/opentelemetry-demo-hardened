# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0


ARG BUILD_IMAGE=cgr.dev/chainguard/php:latest-dev@sha256:01b44be87535e31045e0773e82d31aa6bcc2d3571accebb0adf3b2a6cbdfaf98
ARG RUNTIME_IMAGE=cgr.dev/chainguard/php:latest@sha256:b7a296d7ba256871d0e4fb0207097a2d136a9261164e7f3af361ee8c2e428f34

FROM ${BUILD_IMAGE} AS vendor

USER root

# Extensions come from Wolfi packages; they are copied into the shell-less runtime below
RUN apk add --no-cache composer \
    php-8.5-opentelemetry php-8.5-protobuf php-8.5-pcntl

WORKDIR /tmp/

COPY ./src/quote/composer.json composer.json

RUN composer install \
    --ignore-platform-reqs \
    --no-interaction \
    --no-plugins \
    --no-scripts \
    --no-dev \
    --prefer-dist

FROM ${RUNTIME_IMAGE}

COPY --from=vendor /usr/lib/php/modules/ctype.so /usr/lib/php/modules/opentelemetry.so /usr/lib/php/modules/protobuf.so /usr/lib/php/modules/pcntl.so /usr/lib/php/modules/
COPY --from=vendor /etc/php/conf.d/*ctype.ini /etc/php/conf.d/*opentelemetry.ini /etc/php/conf.d/*protobuf.ini /etc/php/conf.d/*pcntl.ini /etc/php/conf.d/

WORKDIR /var/www

COPY --from=vendor /tmp/vendor/ vendor/

COPY ./src/quote/app/ app/
COPY ./src/quote/public/ public/
COPY ./src/quote/src/ src/

ARG QUOTE_PORT=8090
EXPOSE ${QUOTE_PORT}

ENTRYPOINT ["php"]
CMD ["public/index.php"]
