#!/usr/bin/env bash
# Re-pin every digest-pinned base image (Dockerfiles + .env) to the newest digest of its tag.
# Run from the repo root, then rebuild (`make build`) and re-scan. Needs docker buildx.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
files=$(git ls-files 'src/**Dockerfile*' .env)
# image references of the form <name>:<tag>@sha256:<64 hex>
refs=$(grep -hoE '[a-z0-9./_-]+:[A-Za-z0-9._-]+@sha256:[0-9a-f]{64}' $files | sed 's/@sha256.*//' | sort -u)
for ref in $refs; do
  new=$(docker buildx imagetools inspect "$ref" --format '{{json .Manifest.Digest}}' | tr -d '"') || { echo "skip $ref"; continue; }
  # replace <ref>@sha256:<any digest> with <ref>@<new digest>
  sed -i -E "s#${ref//./\\.}@sha256:[0-9a-f]{64}#${ref}@${new}#g" $files
  echo "$ref -> $new"
done
git diff --stat
