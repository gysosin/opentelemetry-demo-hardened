# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0
# Copyright 2023 The OpenTelemetry Authors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

ARG BUILD_IMAGE=cgr.dev/chainguard/gcc-glibc:latest-dev@sha256:2b7b059748514c0492b7d33cd87704fc02ea444c99c2d11d403c0c3e308a2fae
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:cb7aa4681bef604e99ad3fb6fb365330a3ca24fcee56df0b60b27ac4983409eb

FROM ${BUILD_IMAGE} AS builder

USER root

RUN apk add --no-cache git cmake make linux-headers netcat-openbsd grpc-dev protobuf-dev systemd-dev

# Wolfi's protobuf cmake config references static archives the -dev package doesn't ship: stub the missing ones
RUN grep -ho '_PREFIX}/lib/[^" )]*\.a' /usr/lib64/cmake/protobuf/*.cmake | sed 's#_PREFIX}#/usr#' | sort -u | while read -r f; do [ -e "$f" ] || ar rc "$f"; done

ARG OPENTELEMETRY_CPP_VERSION

RUN git clone --depth 1 --branch v${OPENTELEMETRY_CPP_VERSION} https://github.com/open-telemetry/opentelemetry-cpp \
    && cd opentelemetry-cpp/ \
    && mkdir build \
    && cd build \
    && cmake .. -DCMAKE_CXX_STANDARD=17 -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
          -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
          -DWITH_BENCHMARK=OFF -DWITH_FUNC_TESTS=OFF \
          -DWITH_EXAMPLES=OFF -DWITH_OTLP_GRPC=ON \
    && make -j$(nproc || sysctl -n hw.ncpu || echo 1) install && cd ../..

WORKDIR /currency

COPY ./src/currency/build/ build/
COPY ./src/currency/proto/ proto/
COPY ./src/currency/src/ src/

COPY ./src/currency/genproto/CMakeLists.txt genproto/CMakeLists.txt
COPY ./src/currency/CMakeLists.txt CMakeLists.txt

COPY ./pb/demo.proto proto/demo.proto

# drop the checked-in gencode so it is regenerated with this image's protoc
RUN rm -rf build/generated && mkdir -p build && cd build \
    && cmake .. \
    && make -j$(nproc || sysctl -n hw.ncpu || echo 1) install

# Collect the shared libraries the binary needs (the runtime image only has libc),
# plus busybox (sh) and nc for the compose healthcheck (nc) and the port-expanding entrypoint
RUN mkdir -p /out/usr/local/bin /out/usr/bin \
    && cp /usr/local/bin/currency /out/usr/local/bin/ \
    && export LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64 \
    && for b in /usr/local/bin/currency /usr/bin/busybox /usr/bin/nc; do LD_TRACE_LOADED_OBJECTS=1 /lib64/ld-linux-x86-64.so.2 $b; done | awk '/=> \//{print $3}' | grep -Ev '/(libc|libm|libdl|libpthread|librt|libresolv|ld-linux[^/]*)\.so' | while read -r l; do \
         mkdir -p "/out$(dirname "$l")" && cp -L "$l" "/out$l"; done \
    && cp /usr/bin/busybox /out/usr/bin/busybox \
    && cp /usr/bin/nc /out/usr/bin/nc && ln -s busybox /out/usr/bin/sh

FROM ${RUNTIME_IMAGE} AS release

COPY --from=builder /out/ /

ARG CURRENCY_PORT=7001
EXPOSE ${CURRENCY_PORT}

ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64

ENTRYPOINT ["/bin/sh", "-c", "exec /usr/local/bin/currency \"${CURRENCY_PORT}\""]
