# Hardened build of the OpenTelemetry Demo

This fork rebuilds every demo image so it scans with **0 CRITICAL and 0 HIGH** (Trivy), using
hardened base images (Chainguard, Google distroless) pinned by digest. App behaviour, ports and
OpenTelemetry instrumentation are unchanged.

## Run it

```sh
make start            # or: docker compose up --force-recreate --remove-orphans --detach
```

`make build` / `docker compose build` builds every image from this repo (nothing vulnerable is pulled).

## Build with your own (company) base images

Every Dockerfile takes the base images as build args, declared before the first `FROM`:

| Arg | Used for |
|---|---|
| `BUILD_IMAGE` | compile / dependency stage |
| `RUNTIME_IMAGE` | final image |
| `HEALTH_PROBE_IMAGE` | (ad, recommendation) Go stage that builds the tiny TCP health probe |

Swap them per service, no code changes:

```sh
docker compose build \
  --build-arg BUILD_IMAGE=registry.example.com/jdk:21-dev \
  --build-arg RUNTIME_IMAGE=registry.example.com/jre:21 \
  ad recommendation
```

Pass the args for one language group at a time (Java images need Java bases, Go images Go bases...).

| Service(s) | Default BUILD_IMAGE | Default RUNTIME_IMAGE |
|---|---|---|
| ad, recommendation | chainguard/jdk:latest-dev | chainguard/jre |
| fraud-detection | gradle:9.8.2-jdk17 | chainguard/jre |
| accounting, cart | chainguard/dotnet-sdk:latest-dev | chainguard/aspnet-runtime |
| checkout, product-catalog, opamp-server | chainguard/go:latest-dev | chainguard/static |
| currency | chainguard/gcc-glibc:latest-dev | chainguard/glibc-dynamic |
| shipping | rust:1.99.1 | chainguard/glibc-dynamic |
| quote | chainguard/php:latest-dev | chainguard/php |
| email | chainguard/ruby:latest-dev | chainguard/ruby |
| agent, chatbot, mcp | chainguard/python:latest-dev | chainguard/python |
| load-generator | chainguard/python:latest-dev | chainguard/python:latest-dev (needs a shell for Playwright) |
| frontend, payment | node:26.13.0-slim | distroless/nodejs24-debian13:nonroot |
| flagd-ui | hexpm/elixir:1.20.1-erlang-28.5 (debian trixie) | distroless/cc-debian13:debug-nonroot |
| telemetry-docs | chainguard/python:latest-dev | nginx-unprivileged:alpine-otel |
| image-provider | – | nginx-unprivileged:1.31.7-alpine3.24-otel |
| frontend-proxy | – | envoyproxy/envoy:v1.40.2 |
| kafka | – | apache/kafka:4.3.2 |
| opensearch | – | opensearchproject/opensearch:3.9.0 |
| jaeger, prometheus, flagd, firepit, grafana | chainguard/go:latest-dev | chainguard/static (see `src/hardened/README.md`) |

Exact digests are in each Dockerfile.

### Third-party images

- **postgres, valkey**: `.env` (`POSTGRES_IMAGE`, `VALKEY_IMAGE`) point at Chainguard images. Change them there.
- **jaeger, prometheus, grafana, flagd, firepit**: upstream images still carry CVEs, so `.env` points at
  local builds from `src/hardened/<name>`. Each `.env` line has a comment with the upstream image.
- **otel-collector (contrib, ebpf-profiler) 0.165.0**: upstream image already scans clean; used as is.

## Things to know if you swap base images

- **No shell in runtime images.** Health checks in the compose files call binaries directly
  (`valkey-cli`, `/bin/tcp-probe`, `/healthcheck`, `/busybox/nc`). If your base image has a shell you
  can switch them back to `CMD-SHELL`; if it has neither, keep the probe stages.
- **Postgres**: Chainguard runs `/var/lib/postgres/initdb` scripts; compose mounts `init.sql` there and
  at the official path, so both images work.
- **Memory limits**: checkout, product-catalog, shipping (20→40M), flagd-ui (200→300M), ad and
  fraud-detection (300→400M) and opensearch (1G→1.5G) were raised; the rebuilt images were OOM-killed
  at upstream's limits.
- **accounting** runs with OTel .NET auto-instrumentation set via `ENV` (no `instrument.sh`, no shell).

## Known exceptions

- **frontend-tests** (`src/frontend/Dockerfile.cypress`, Cypress UI tests, not part of the running
  demo) still uses `cypress/included` with its bundled browser and Node: CRITICAL/HIGH findings remain.
- **image-provider, frontend-proxy** scan 0/0 but use the official nginx / envoy images (patched at
  build), not a hardened base.
- **react-native-app** (not a container): `Gemfile.lock` activesupport HIGH, blocked by cocoapods (`< 8`).
- Jaeger 2.23 answers 404 on the legacy `/api/services` endpoint with this config (the official image
  does the same), so Grafana's Jaeger datasource health check fails; the Jaeger UI and v3 API work.
- Grafana's OpenSearch datasource health reports "Index not found: otel-logs-*" until logs arrive
  (same as stock).

## Scan results (Trivy, CRITICAL+HIGH, including unfixed findings)

| | Images | CRITICAL | HIGH |
|---|---|---|---|
| Upstream 3.1.0 images (before) | 32 scanned | 61 | 1640 |
| This repo (after) | 34 (all services, postgres, valkey, collector, ebpf-profiler, firepit, jaeger, prometheus, grafana, flagd, opensearch, kafka) | **0** | **0** |
| frontend-tests (exception above) | 1 | remaining | remaining |

Full stack verified running: all containers healthy with no restarts, shop home/products/cart return 200,
orders flow through Kafka to accounting and fraud-detection, traces from 22 services in Jaeger, metrics from
25 services in Prometheus, Grafana up, chatbot up.
