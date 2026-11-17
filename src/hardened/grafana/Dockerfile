# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Grafana without rebuilding the JS: the official release image supplies /usr/share/grafana
# (frontend and conf). The grafana server binary is rebuilt from the release tag with the newest Go
# toolchain and bumped modules (SERVER_GO_BUMPS), as are the prebuilt Go backends of the bundled catalog plugins:
#  - the two plugins the demo provisions (prometheus, jaeger) are rebuilt from their release tag
#    with the newest Go toolchain and bumped modules (rebuilt plugins are unsigned: MANIFEST.txt is
#    dropped and only those two ids are allowed to load unsigned);
#  - grafana-opensearch-datasource is baked in at build time (no runtime GF_INSTALL_PLUGINS download), same treatment;
#  - the other flagged bundled plugins are removed (REMOVE_BUNDLED_PLUGINS).
ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:9cbc2d08823a882efcd6702d85dba08831efbb8d2de4fe8cc20bae62294ea5fb
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:fc42af33e643f20d08baf03cddcc1c02ba57052dfb02edb0d79f3fc47bcea8d9
ARG UPSTREAM_IMAGE=docker.io/grafana/grafana:13.3.1@sha256:0615ec4fbd4072004b7d86b46ded63013a74b7d6eb1119273dd89e8fa25c13cf

FROM ${UPSTREAM_IMAGE} AS upstream

FROM ${BUILD_IMAGE} AS server
ARG GRAFANA_VERSION=13.3.1
# tags can move; the build fails unless the tag still points at this commit
ARG GRAFANA_COMMIT=5db6ba887630c7fa12e5bfd063f2fa854025468c
ARG SERVER_GO_BUMPS="golang.org/x/net@v0.62.0 github.com/andybalholm/brotli@v1.3.0 github.com/apache/thrift@v0.25.0 github.com/jackc/pgx/v5@v5.13.0 github.com/go-asn1-ber/asn1-ber@v1.5.8"
WORKDIR /src
RUN git clone --depth 1 --branch v${GRAFANA_VERSION} https://github.com/grafana/grafana.git . \
 && test "$(git rev-parse HEAD)" = "${GRAFANA_COMMIT}"
# go.work with ~80 modules: go get bumps the root module inside the workspace
RUN go get ${SERVER_GO_BUMPS}
RUN CGO_ENABLED=0 go build -buildvcs=false -trimpath \
      -ldflags "-X main.version=${GRAFANA_VERSION} -X main.commit=${GRAFANA_COMMIT} -X main.buildBranch=v${GRAFANA_VERSION} -X main.buildstamp=$(git log -1 --format=%ct)" \
      -o /out/grafana ./pkg/cmd/grafana

FROM ${BUILD_IMAGE} AS builder
ARG GRAFANA_VERSION=13.3.1
ARG PROMETHEUS_DS_VERSION=v13.2.5
# tags can move; the build fails unless the tag still points at this commit
ARG PROMETHEUS_DS_COMMIT=477c763fc43025630388ad21f9cff2ea526de9f2
ARG JAEGER_DS_VERSION=v13.0.8
# tags can move; the build fails unless the tag still points at this commit
ARG JAEGER_DS_COMMIT=7bf6c164d58b6e5d6793ac35957f4cd4d2a9236d
ARG OPENSEARCH_DS_VERSION=v2.34.6
# tags can move; the build fails unless the tag still points at this commit
ARG OPENSEARCH_DS_COMMIT=3894edb0cdae6cfb914bec4eed5bbef87978f18a
ARG GO_BUMPS="golang.org/x/net@v0.62.0 github.com/klauspost/compress@v1.20.2"
ARG REMOVE_BUNDLED_PLUGINS="cloudwatch elasticsearch grafana-postgresql-datasource grafana-pyroscope-datasource influxdb loki mssql mysql opentsdb stackdriver tempo zipkin"

WORKDIR /src/prometheus
RUN git clone --depth 1 --branch ${PROMETHEUS_DS_VERSION} https://github.com/grafana/grafana-prometheus-datasource.git . \
 && test "$(git rev-parse HEAD)" = "${PROMETHEUS_DS_COMMIT}" \
 && go get ${GO_BUMPS} && go mod tidy \
 && CGO_ENABLED=0 go build -trimpath -o /out/gpx_grafana-prometheus-datasource_linux_amd64 ./pkg
WORKDIR /src/jaeger
RUN git clone --depth 1 --branch ${JAEGER_DS_VERSION} https://github.com/grafana/grafana-jaeger-datasource.git . \
 && test "$(git rev-parse HEAD)" = "${JAEGER_DS_COMMIT}" \
 && go get ${GO_BUMPS} && go mod tidy \
 && CGO_ENABLED=0 go build -trimpath -o /out/gpx_grafana-jaeger-datasource_linux_amd64 ./pkg

# grafana-opensearch-datasource (what GF_INSTALL_PLUGINS installs): catalog zip for the frontend, Go backend rebuilt.
WORKDIR /src/opensearch
RUN apk add --no-cache unzip \
 && git clone --depth 1 --branch ${OPENSEARCH_DS_VERSION} https://github.com/grafana/opensearch-datasource.git . \
 && test "$(git rev-parse HEAD)" = "${OPENSEARCH_DS_COMMIT}" \
 && go get ${GO_BUMPS} && go mod tidy \
 && CGO_ENABLED=0 go build -trimpath -o /out/gpx_opensearch-datasource_linux_amd64 ./pkg
ADD --checksum=sha256:ec5f02d3000366a2f093081c69123d5a4702d0a284f0bd439a8b70da731ae6aa \
    "https://grafana.com/api/plugins/grafana-opensearch-datasource/versions/2.34.6/download?os=linux&arch=amd64" /tmp/opensearch-ds.zip

COPY --from=upstream /usr/share/grafana /rootfs/usr/share/grafana
COPY --from=upstream /etc/grafana /rootfs/etc/grafana
COPY --from=server /out/grafana /rootfs/usr/share/grafana/bin/grafana
RUN set -e; B=/rootfs/usr/share/grafana/data/plugins-bundled; \
    for p in ${REMOVE_BUNDLED_PLUGINS}; do rm -rf $B/$p; done; \
    install -m 755 /out/gpx_grafana-prometheus-datasource_linux_amd64 $B/prometheus/; \
    install -m 755 /out/gpx_grafana-jaeger-datasource_linux_amd64 $B/jaeger/; \
    rm -f $B/prometheus/MANIFEST.txt $B/jaeger/MANIFEST.txt; \
    mkdir -p /rootfs/var/lib/grafana/plugins /rootfs/var/log/grafana; \
    unzip -q /tmp/opensearch-ds.zip -d /rootfs/var/lib/grafana/plugins; \
    O=/rootfs/var/lib/grafana/plugins/grafana-opensearch-datasource; \
    rm -f $O/gpx_* $O/MANIFEST.txt; install -m 755 /out/gpx_opensearch-datasource_linux_amd64 $O/; \
    chmod -R a+rwX /rootfs/var/lib/grafana /rootfs/var/log/grafana /rootfs/usr/share/grafana/data /rootfs/usr/share/grafana/.aws /rootfs/etc/grafana/provisioning

FROM ${RUNTIME_IMAGE}
COPY --from=builder --chown=472:0 /rootfs/ /
ENV PATH=/usr/share/grafana/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    GF_PATHS_CONFIG=/etc/grafana/grafana.ini \
    GF_PATHS_DATA=/var/lib/grafana \
    GF_PATHS_HOME=/usr/share/grafana \
    GF_PATHS_LOGS=/var/log/grafana \
    GF_PATHS_PLUGINS=/var/lib/grafana/plugins \
    GF_PATHS_PROVISIONING=/etc/grafana/provisioning \
    GF_PLUGINS_ALLOW_LOADING_UNSIGNED_PLUGINS=prometheus,jaeger,grafana-prometheus-datasource,grafana-jaeger-datasource,grafana-opensearch-datasource \
    HOME=/usr/share/grafana
WORKDIR /usr/share/grafana
EXPOSE 3000
USER 472:0
# run.sh (a shell script) is replaced by the same grafana server command line
ENTRYPOINT ["/usr/share/grafana/bin/grafana", "server", "--homepath=/usr/share/grafana", "--config=/etc/grafana/grafana.ini", "--packaging=docker", "cfg:default.log.mode=console", "cfg:default.paths.data=/var/lib/grafana", "cfg:default.paths.logs=/var/log/grafana", "cfg:default.paths.plugins=/var/lib/grafana/plugins", "cfg:default.paths.provisioning=/etc/grafana/provisioning"]
