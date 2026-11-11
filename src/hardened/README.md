# Hardened upstream images

Rebuilds of third-party images used by the demo so they scan with 0 CRITICAL/HIGH.
Every Dockerfile takes `BUILD_IMAGE` / `RUNTIME_IMAGE` build args (digest-pinned Chainguard defaults), `<NAME>_VERSION` (upstream release tag) and `GO_BUMPS` (Go modules bumped to fixed versions).
Build: `docker build -f src/hardened/<name>/Dockerfile -t <tag> src/hardened/<name>` (context only needs the Dockerfile).

- prometheus: v3.16.0 from source, release web-UI tarball embedded (builtinassets), static runtime, user 65534.
- jaeger: v2.23.0 from source, jaeger-ui release assets via `make build-ui`, static runtime, user 10001.
- flagd: v0.18.2 from source (go.work with ./core), static runtime, user 65532.
- firepit: v0.3.0 from source, static runtime, user 65532.
- grafana: grafana-opensearch-datasource v2.34.6 baked in (backend rebuilt, no runtime install); official 13.3.1 image supplies frontend + server binary (scans clean); prometheus/jaeger bundled plugin backends rebuilt from source (unsigned, allowed by id), other flagged bundled plugins removed (`REMOVE_BUNDLED_PLUGINS`); static runtime, user 472, `grafana server` entrypoint replaces run.sh.
- opensearch (src/opensearch), kafka (src/kafka), frontend-tests (src/frontend/Dockerfile.cypress) keep their own Dockerfiles.
