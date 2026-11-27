# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

ARG BUILD_IMAGE=cgr.dev/chainguard/go:latest-dev@sha256:636f4705d07bbacc1cc9c7abde2fd42caa3ec85103556a9743e2b2db0809bd3b
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest@sha256:599c3cd7597b84aa149c4282beecc8c6d4e1cb5c95dc8d982e70cd0a2a9147a2

FROM ${BUILD_IMAGE} AS builder

ARG OPAMP_GO_REF

WORKDIR /src/opamp-go
RUN git init && \
    git remote add origin https://github.com/open-telemetry/opamp-go.git && \
    git fetch --depth 1 origin ${OPAMP_GO_REF} && \
    git checkout FETCH_HEAD

RUN sed -i 's|href="/"|href="/opamp/"|g' internal/examples/html/html/agent.html && \
    awk ' \
      /Additional Configuration:/ { skip = "td"; next } \
      /<form action="\/rotate_client_cert"/ { skip = "form"; next } \
      /<h3>OpAMP Connection Settings<\/h3>/ { skip = "form"; next } \
      /<h3>Custom Messages<\/h3>/ { exit } \
      skip == "td" && /<\/td>/ { skip = ""; next } \
      skip == "form" && /<\/form>/ { skip = ""; next } \
      skip == "" { print } \
    ' internal/examples/html/html/agent.html > /tmp/agent.html && \
    mv /tmp/agent.html internal/examples/html/html/agent.html && \
    sed -i 's|"/agent?instanceid=|"/opamp/agent?instanceid=|g' \
      internal/examples/server/uisrv/ui.go

WORKDIR /src/opamp-go/internal/examples
RUN go get go.opentelemetry.io/otel@v1.47.0 go.opentelemetry.io/otel/sdk@v1.47.0 && go mod tidy && \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /opamp-server ./server
# Tiny HTTP health probe: the hardened runtime has no shell or wget.
WORKDIR /src/healthcheck
RUN printf '%s\n' 'package main' 'import ("net/http";"os";"time")' \
      'func main(){c:=http.Client{Timeout:3*time.Second};r,err:=c.Get(os.Args[1]);if err!=nil||r.StatusCode>=400{os.Exit(1)}}' > main.go && \
    go mod init healthcheck && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /healthcheck .

FROM ${RUNTIME_IMAGE}

COPY --from=builder /opamp-server /opamp-server
COPY --from=builder /healthcheck /healthcheck

EXPOSE 4320
EXPOSE 4321

ENTRYPOINT ["/opamp-server"]
