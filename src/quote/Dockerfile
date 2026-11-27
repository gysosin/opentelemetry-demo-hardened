# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0


ARG BUILD_IMAGE=cgr.dev/chainguard/php:latest-dev@sha256:04cba86b54d0ef4c9417a484b46798ffa5b89fd260da6defd0da487f94b87086
ARG RUNTIME_IMAGE=cgr.dev/chainguard/php:latest@sha256:7636b4e0ba0170585a592fe5ee81fe086d6f0a544e667c23c53ce9c34e2e233e

FROM ${BUILD_IMAGE} AS vendor

USER root

# Extensions come from Wolfi packages; they are copied into the shell-less runtime below
RUN apk add --no-cache composer \
    php-8.6-opentelemetry php-8.6-protobuf php-8.6-pcntl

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
