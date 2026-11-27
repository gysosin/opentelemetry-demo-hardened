# Mirror the hardened images to your own registry (e.g. Artifactory)

The pre-built images are in a public registry (no login needed to pull). Set `SRC` to that registry path.
Every image scans with 0 CRITICAL / 0 HIGH (Trivy). Source: this repo, see HARDENED.md.

## 1. Copy all images

Set `TARGET` to your registry path, log in to it (`docker login <your-registry>`), then run:

```sh
SRC=<source-registry>/otel-demo-hardened   # <- where the images were published
TARGET=artifactory.example.com/docker-local/otel-demo-hardened   # <- change this

for t in accounting ad agent cart chatbot checkout currency email firepit flagd flagd-ui \
         fraud-detection frontend frontend-proxy grafana image-provider jaeger kafka \
         load-generator mcp opamp-server opensearch payment product-catalog prometheus \
         quote recommendation shipping telemetry-docs \
         postgres valkey otel-collector-contrib otel-collector-ebpf-profiler; do
  docker pull "$SRC:hardened-$t" &&
  docker tag  "$SRC:hardened-$t" "$TARGET:hardened-$t" &&
  docker push "$TARGET:hardened-$t" || echo "FAILED: $t"
done
```

(With `skopeo` or `crane` you can copy without pulling locally:
`skopeo copy docker://$SRC:hardened-$t docker://$TARGET:hardened-$t`.)

Check: every line pushed, no `FAILED:` lines.

## 2. Run the demo from your registry

Clone this repo and put these lines in `.env.override` (loaded after `.env` by `make`; replace `TARGET` with your path):

```sh
IMAGE_NAME=TARGET
DEMO_VERSION=hardened
POSTGRES_IMAGE=TARGET:hardened-postgres
VALKEY_IMAGE=TARGET:hardened-valkey
COLLECTOR_CONTRIB_IMAGE=TARGET:hardened-otel-collector-contrib
COLLECTOR_EBPF_PROFILER_IMAGE=TARGET:hardened-otel-collector-ebpf-profiler
```

Then start it without building:

```sh
make start
```

(Plain compose: `docker compose --env-file .env --env-file .env.override up -d --no-build`.)

Open <http://localhost:8080> (shop), `/jaeger/ui`, `/grafana`.

## Stena Line build (branch `stenaline`)

Same images, published with the tag prefix `stenaline-` instead of `hardened-`
(frontend, image-provider, ad and load-generator are rebuilt with the Stena Line skin;
the rest are identical to `hardened-*`). Run the copy loop in section 1 with
`stenaline-$t` in place of `hardened-$t`, then use `DEMO_VERSION=stenaline` and the
`stenaline-` tags in `.env.override`. Products come from `src/postgresql/init.sql`
(Stena Line routes, EUR); every service reports `client.name=stenaline`.

## Not included

- `frontend-tests` (Cypress UI tests, not part of the running demo) still has CRITICAL/HIGH findings;
  it is not published.
- To rebuild on your own base images instead of mirroring, see HARDENED.md.
