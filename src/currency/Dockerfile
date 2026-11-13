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

ARG BUILD_IMAGE=cgr.dev/chainguard/gcc-glibc:latest-dev@sha256:0d4a9840598d5dc21914069b8a065784166e67c858ab480a8499a36e47b86e02
ARG RUNTIME_IMAGE=cgr.dev/chainguard/glibc-dynamic:latest@sha256:cb7aa4681bef604e99ad3fb6fb365330a3ca24fcee56df0b60b27ac4983409eb
ARG HEALTH_PROBE_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:9cbc2d08823a882efcd6702d85dba08831efbb8d2de4fe8cc20bae62294ea5fb

FROM ${BUILD_IMAGE} AS builder

USER root

RUN apk add --no-cache git cmake make linux-headers grpc-dev protobuf-dev systemd-dev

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

# Libraries the binary needs: Wolfi-packaged ones are listed in /pkgs.txt (installed below with apk so the
# package database records them for scanners); the rest (opentelemetry-cpp built above) are copied as files.
RUN touch /pkgs.txt && mkdir -p /out/usr/local/bin \
    && cp /usr/local/bin/currency /out/usr/local/bin/ \
    && export LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64 \
    && LD_TRACE_LOADED_OBJECTS=1 /lib64/ld-linux-x86-64.so.2 /usr/local/bin/currency | awk '/=> \//{print $3}' | grep -Ev '/(libc|libm|libdl|libpthread|librt|libresolv|ld-linux[^/]*)\.so' | while read -r l; do \
         o=$(apk info --who-owns "$(readlink -f "$l")" 2>/dev/null | sed -n 's/.* is owned by //p'); \
         if [ -n "$o" ]; then echo "$o" | sed -E 's/-[0-9][^-]*-r[0-9]+$//' >> /pkgs.txt; \
         else mkdir -p "/out$(dirname "$l")" && cp -L "$l" "/out$l"; fi; done \
    && sort -u -o /pkgs.txt /pkgs.txt && cat /pkgs.txt

FROM ${BUILD_IMAGE} AS rootfs
USER root
COPY --from=builder /pkgs.txt /pkgs.txt
RUN apk add --no-cache --root /out --initdb --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
      $(cat /pkgs.txt) glibc ld-linux ca-certificates-bundle wolfi-baselayout && rm -rf /out/var/cache/apk/*

# TCP health probe (same check as upstream's nc -z); the runtime image has no shell or busybox.
FROM ${HEALTH_PROBE_IMAGE} AS tcp-probe
WORKDIR /src
RUN printf '%s\n' 'package main' 'import ("net";"os";"time")' \
      'func main(){c,err:=net.DialTimeout("tcp",os.Args[1],3*time.Second);if err!=nil{os.Exit(1)};c.Close()}' > main.go && \
    go mod init tcpprobe && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /tcp-probe .

FROM ${RUNTIME_IMAGE} AS release

COPY --from=rootfs /out/ /
COPY --from=builder /out/ /
COPY --from=tcp-probe /tcp-probe /usr/bin/tcp-probe

ARG CURRENCY_PORT=7001
EXPOSE ${CURRENCY_PORT}

ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64

# no shell: the binary reads CURRENCY_PORT itself
ENTRYPOINT ["/usr/local/bin/currency"]
