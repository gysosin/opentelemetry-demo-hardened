#!/usr/bin/env bash
# Re-scan everything with today's vulnerability databases (new CVEs appear daily):
#  1. OSV-Scanner over every dependency lockfile in the repo (pip, npm, go, gradle, nuget, bundler, composer, cargo)
#  2. every published image with Trivy, Grype and OSV-Scanner, CRITICAL+HIGH incl. unfixed
# Usage: src/hardened/scan-all.sh [registry/repo]   (e.g. registry.example.com/otel-demo-hardened)
# Output: one line per image + source findings; full reports in ./scan-out/
set -u
cd "$(dirname "$0")/../.."
REPO=${1:?usage: scan-all.sh <registry/repo>}
OUT=$PWD/scan-out; mkdir -p "$OUT"
TAGS="accounting ad agent cart chatbot checkout currency email firepit flagd flagd-ui fraud-detection frontend
 frontend-proxy grafana image-provider jaeger kafka load-generator mcp opamp-server opensearch payment product-catalog
 prometheus quote recommendation shipping telemetry-docs postgres valkey otel-collector-contrib otel-collector-ebpf-profiler"

docker run --rm -v trivycache:/root/.cache aquasec/trivy:latest image --download-db-only -q
docker run --rm -v grypedb:/grypedb -e GRYPE_DB_CACHE_DIR=/grypedb anchore/grype:latest db update >/dev/null 2>&1
docker pull -q ghcr.io/google/osv-scanner:latest >/dev/null

echo "== source lockfiles (OSV, High/Critical = CVSS >= 7)"
docker run --rm -v "$PWD":/src:ro ghcr.io/google/osv-scanner:latest scan source -r /src --format json > "$OUT/source.osv.json" 2>/dev/null
python3 - "$OUT/source.osv.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1])); n=0
for r in d.get("results",[]):
  for p in r.get("packages",[]):
    for g in p.get("groups",[]):
      s=g.get("max_severity") or ""
      if s and float(s)>=7:
        n+=1; print(f'  {r["source"]["path"].replace("/src/","")}: {p["package"]["name"]} {p["package"]["version"]} {",".join(g["ids"][:2])} {s}')
print(f"  source findings >=7.0: {n}")
PY

echo "== images (critical/high per scanner)"
for t in $TAGS; do
  i=$REPO:hardened-$t
  docker pull -q "$i" >/dev/null || { echo "$t PULL_FAILED"; continue; }
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivycache:/root/.cache aquasec/trivy:latest image --image-src docker --skip-db-update --scanners vuln --severity CRITICAL,HIGH -f json -q "$i" > "$OUT/$t.trivy.json" 2>/dev/null
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v grypedb:/grypedb -e GRYPE_DB_CACHE_DIR=/grypedb -e GRYPE_DB_AUTO_UPDATE=false anchore/grype:latest "$i" -o json > "$OUT/$t.grype.json" 2>/dev/null
  docker save "$i" -o "$OUT/$t.tar" && docker run --rm -v "$OUT/$t.tar":/i.tar ghcr.io/google/osv-scanner:latest scan image --archive /i.tar --format json > "$OUT/$t.osv.json" 2>/dev/null; rm -f "$OUT/$t.tar"
  python3 - "$OUT" "$t" <<'PY'
import json,sys
o,t=sys.argv[1],sys.argv[2]
def load(f):
  try: return json.load(open(f"{o}/{t}.{f}.json"))
  except Exception: return None
tr,gr,ov=load("trivy"),load("grype"),load("osv")
items=[]
if tr: items+=[("trivy",v["Severity"],v["PkgName"],v["InstalledVersion"],v["VulnerabilityID"]) for r in tr.get("Results",[]) for v in (r.get("Vulnerabilities") or [])]
if gr: items+=[("grype",m["vulnerability"]["severity"].upper(),m["artifact"]["name"],m["artifact"]["version"],m["vulnerability"]["id"]) for m in gr.get("matches",[]) if m["vulnerability"]["severity"] in ("Critical","High")]
if ov:
  for r in ov.get("results",[]):
    for p in r.get("packages",[]):
      for g in p.get("groups",[]):
        s=g.get("max_severity") or ""
        if s and float(s)>=7: items.append(("osv","CRITICAL" if float(s)>=9 else "HIGH",p["package"]["name"],p["package"]["version"],g["ids"][0]))
miss=[n for n,x in (("trivy",tr),("grype",gr),("osv",ov)) if x is None]
print(f"{t:30s} {len(items):3d} finding(s)" + (f"  SCAN_FAILED:{','.join(miss)}" if miss else ""))
for it in sorted(set(items)): print("    ",*it)
PY
  docker rmi "$i" >/dev/null 2>&1
done
