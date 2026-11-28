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
| agent, chatbot, mcp | chainguard/python:latest-dev | chainguard/glibc-dynamic + python 3.15 via apk, no sqlite-libs (`ROOTFS_IMAGE`) |
| load-generator | chainguard/python:latest-dev | chainguard/glibc-dynamic + python 3.15 and Chromium's shared libraries via apk (no shell, no libxslt/LLVM/second python), `ROOTFS_IMAGE` |
| frontend, payment | node:26.13.0-slim | chainguard/glibc-dynamic + nodejs-26 via apk (no npm), `NODE_ROOTFS_IMAGE` |
| flagd-ui | hexpm/elixir:1.20.5-erlang-28.5.0.8 (debian trixie) | chainguard/glibc-dynamic (+ dash, coreutils, tcp probe) |
| telemetry-docs | chainguard/python:latest-dev | chainguard/glibc-dynamic + Wolfi nginx 1.31.8 + `ngx_otel_module` built from source (`NGINX_BUILD_IMAGE` wolfi-base) |
| image-provider | wolfi-base (builds `ngx_otel_module`) | chainguard/glibc-dynamic + Wolfi nginx 1.31.8 + `ngx_otel_module`; apk root, no Alpine (protobuf 36.2) |
| frontend-proxy | – | envoyproxy/envoy:v1.40.2 |
| kafka | – | apache/kafka:4.3.2 |
| opensearch | – | opensearchproject/opensearch:3.9.0 |
| jaeger, prometheus, flagd, firepit, grafana | chainguard/go:latest-dev | chainguard/static (see `src/hardened/README.md`) |

Exact digests are in each Dockerfile.

### Third-party images

- **postgres**: built locally from `src/hardened/postgres` (Wolfi postgresql-18 + contrib, same entrypoint as the Chainguard image, no sqlite-libs/libxslt; the contrib `xml2` extension is removed with them). **valkey**: `.env` `VALKEY_IMAGE` points at a Chainguard image. Change them there.
- **jaeger, prometheus, grafana, flagd, firepit, otel-collector-contrib**: upstream images still carry CVEs, so `.env` points at
  local builds from `src/hardened/<name>`. Each `.env` line has a comment with the upstream image.
- **otel-collector-contrib 0.165.0**: rebuilt from source in `src/hardened/otel-collector-contrib` (upstream image
  carries Go/alertmanager CVEs flagged by Xray). **ebpf-profiler 0.165.0**: upstream image scans clean; used as is.

## Keeping it clean

Base images are pinned by digest, so nothing changes until you re-pin. To pick up new security fixes
(for example the glibc fix once it is released):

```sh
src/hardened/refresh-digests.sh   # re-pins every base image to the newest digest of its tag
make build                        # rebuild
src/hardened/scan-all.sh          # fresh Trivy/Grype/OSV DBs: source lockfiles + every published image
```

New CVEs are published daily, so re-run `scan-all.sh` before every hand-off, not only after changes.

## Things to know if you swap base images

- **No shell in runtime images.** Health checks in the compose files call binaries directly
  (`valkey-cli`, `/bin/tcp-probe`, `/usr/bin/tcp-probe`, `/healthcheck`). If your base image has a shell you
  can switch them back to `CMD-SHELL`; if it has neither, keep the probe stages.
- **Postgres**: `src/postgresql/init.sql` (schema + product catalogue) is baked into the image at both
  `/var/lib/postgres/initdb` (Chainguard) and `/docker-entrypoint-initdb.d` (official), so no mount is needed.
  It only runs on an empty data directory: delete the old database volume to load a changed catalogue.
- **Memory limits**: raised where the rebuilt images were OOM-killed under load at upstream's limits
  (16 h run with the load generator): frontend-proxy 200M, payment 200M, currency 64M, checkout and shipping 80M,
  product-catalog 100M, astronomy-db 256M, accounting 256M, flagd-ui 300M, ad and fraud-detection 400M,
  kafka 1G, opensearch 2G.
- **accounting** runs with OTel .NET auto-instrumentation set via `ENV` (no `instrument.sh`, no shell).

## Known exceptions

- **frontend-tests** (`src/frontend/Dockerfile.cypress`, Cypress UI tests, not part of the running
  demo) still uses `cypress/included` with its bundled browser and Node: CRITICAL/HIGH findings remain.
- **frontend-proxy** scans 0/0 but uses the official envoy image (patched at build), not a hardened base.
- **Scanner findings that remain (Trivy 0/0 on every image), checked 12-Nov-2026:**
  - `gradio` CVE-2024-1540 (Prisma, chatbot): command injection in a GitHub Actions workflow
    (`deploy+test-visual.yml`) of the gradio repository, not code in the installed package. False positive.
  - Wolfi `glibc-2.44-r16` CVE-2026-84243 (gettext `LANGUAGE` path handling, no glibc release fixes it yet):
    Grype flagged it earlier on 12-Nov, its database update the same day no longer matches it on any image.
  - `sqlite` CVE-2026-119586 (OSV via Chainguard advisories, quote and load-generator): command injection in the
    `sqlite3` **CLI** `.recover`; the image ships only `sqlite-libs`, no CLI. Not applicable. The Wolfi `php`
    binary links `libsqlite3.so.0` (php fails to start without it) and Chromium's NSS needs it in load-generator,
    so it stays there until SQLite ships a fixed release. agent, mcp, chatbot and postgres no longer carry sqlite.
  - flagd is built module-alone (`GOWORK=off`, released core v0.19.2, tagged repo) so Go build info shows
    `mod .../flagd v0.18.2`; OSV no longer matches old flagd advisories.
  - grafana (OSV): its main module is built in workspace mode, so Go records it as `(devel)` and OSV matches every
    past grafana advisory. Real version v13.3.1 (newer than all fixed versions). False positive; it cannot be
    stamped: Go builds of module `github.com/grafana/grafana` (no `/v13` suffix) cannot carry a v13 tag, they
    stamp a `v0.0.0-<date>-<sha>` pseudo-version instead.
  - image-provider and telemetry-docs build `ngx_otel_module` (nginx-otel e3b6c98, pinned) against Wolfi's nginx
    source, grpc, protobuf and opentelemetry-cpp (Wolfi has no module package), so they no longer carry Alpine
    protobuf 31.1 (CVE-2026-8994). Runtime has bash (config templating, `/dev/tcp` health probe) instead of wget:
    Wolfi wget pulls curl, kerberos and sqlite-libs (OSV findings). `nginx -c /tmp/nginx.conf`, config rendered there.
  - flagd/grafana OSV leftovers: `aws-sdk-go` v1 GO-2022-0635/0646 (no severity,
    no fix: v1 is end-of-life) and `golang.org/x/crypto` GO-2026-5932 (no severity, fix only on master).
- **flagd-ui** runtime copies libcrypto.so.3, zlib and zstd from the Debian build image: Wolfi OpenSSL lacks
  the SM4 symbols the bundled Erlang crypto NIF needs.
- **react-native-app** (not a container): `Gemfile.lock` activesupport HIGH, blocked by cocoapods (`< 8`).
- Jaeger 2.23 answers 404 on the legacy `/api/services` endpoint with this config (the official image
  does the same), so Grafana's Jaeger datasource health check fails; the Jaeger UI and v3 API work.
- Grafana's OpenSearch datasource health reports "Index not found: otel-logs-*" until logs arrive
  (same as stock).

## Scan results (CRITICAL+HIGH, including unfixed findings, 12-Nov-2026 databases)

Before: upstream 3.1.0 images, Trivy: 61 CRITICAL / 1640 HIGH (32 images). After, per image:

| Image | Trivy C/H | Grype C/H | OSV C/H |
|---|---|---|---|
| accounting, ad, agent, cart, chatbot, checkout, currency, email, firepit, flagd, flagd-ui, fraud-detection, frontend, frontend-proxy, image-provider, jaeger, kafka, mcp, opamp-server, opensearch, otel-collector-contrib, otel-collector-ebpf-profiler, payment, postgres, product-catalog, prometheus, recommendation, shipping, telemetry-docs, valkey (30) | 0/0 | 0/0 | 0/0 |
| grafana | 0/0 | 0/0 | 2/10 — `(devel)` false positive, see above |
| quote, load-generator | 0/0 | 0/0 | 0/2 — sqlite CLI-only CVE, CLI not shipped |
| frontend-tests (Cypress, not part of the demo) | not fixed | | |

Scanners: Trivy, Grype (Anchore), OSV-Scanner (Google). JFrog Xray (the original report) flagged none of the
remaining items above; re-run it on the published images to confirm.

Full stack verified running: all containers healthy with no restarts, shop home/products/cart return 200,
orders flow through Kafka to accounting and fraud-detection, traces from 22 services in Jaeger, metrics from
25 services in Prometheus, Grafana up, chatbot up.
