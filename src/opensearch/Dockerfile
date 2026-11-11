# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Keep this tag aligned with src/grafana/provisioning/datasources/opensearch.yaml.
ARG RUNTIME_IMAGE=docker.io/opensearchproject/opensearch:3.9.0@sha256:3b55f6b6249cfdb92b52ee59adc8a266203ba9ef9f5d82544fad6f1af2f3609e

FROM ${RUNTIME_IMAGE}

USER 0

# Patch OS packages
RUN yum update -y --releasever=latest && yum clean all && rm -rf /var/cache/yum

# Remove plugins in dependency order - remove dependent plugins first
# These plugins are not needed for basic log storage and retrieval in the demo
RUN /usr/share/opensearch/bin/opensearch-plugin remove opensearch-security-analytics && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-alerting && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-anomaly-detection && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-asynchronous-search && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-cross-cluster-replication && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-custom-codecs && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-flow-framework && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-geospatial && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-neural-search && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-knn && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-ltr && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-skills && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-ml && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-notifications && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-notifications-core && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-observability && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-performance-analyzer && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-reports-scheduler && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-search-relevance && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-system-templates && \
    /usr/share/opensearch/bin/opensearch-plugin remove opensearch-ubi && \
    /usr/share/opensearch/bin/opensearch-plugin remove query-insights

# The security plugin is disabled in the demo (DISABLE_SECURITY_PLUGIN=true) and ships a shaded opensaml fat jar
# with vulnerable jackson/guava that cannot be swapped, so remove it (the entrypoint only disables it when present).
RUN /usr/share/opensearch/bin/opensearch-plugin remove opensearch-security

# Replace the remaining vulnerable jars with patched releases of the same line (matched by artifact name + major version).
ARG MAVEN=https://repo1.maven.org/maven2
ADD --checksum=sha256:8a501126a385b25841915d839508f8a66e2a0dbc8a6709d055ef3b3e852b094c ${MAVEN}/com/fasterxml/jackson/core/jackson-core/2.22.3/jackson-core-2.22.3.jar /tmp/jars/
ADD --checksum=sha256:556db5439e206114346043f68d200497dc96a0bca62a360a81784092ebd0e0a9 ${MAVEN}/com/fasterxml/jackson/core/jackson-databind/2.22.3/jackson-databind-2.22.3.jar /tmp/jars/
ADD --checksum=sha256:a0c17e7e665a5e95c82f5fb45c0fec2ae3dc556c80f0016452c9c84cd23f3817 ${MAVEN}/tools/jackson/core/jackson-core/3.2.3/jackson-core-3.2.3.jar /tmp/jars/
ADD --checksum=sha256:235b72436af983857e44efa42449f4f0a2c571e69d6c5d9dd1253ae7d192dcf2 ${MAVEN}/tools/jackson/core/jackson-databind/3.2.3/jackson-databind-3.2.3.jar /tmp/jars/
ADD --checksum=sha256:b530942257fb935f8b2cfaa5f8eb5bd59c555fd8e8d01b8ce98912e077ea606c ${MAVEN}/com/google/guava/guava/33.7.2-jre/guava-33.7.2-jre.jar /tmp/jars/
RUN set -e; cd /usr/share/opensearch; n=0; \
    for new in /tmp/jars/*.jar; do \
      b=$(basename "$new" .jar); name=${b%%-[0-9]*}; ver=${b#"$name"-}; major=${ver%%.*}; \
      for old in lib/$name-$major.*.jar modules/*/$name-$major.*.jar plugins/*/$name-$major.*.jar; do \
        [ -e "$old" ] && [ "$(basename "$old")" != "$b.jar" ] || continue; \
        cp "$new" "$(dirname "$old")/" && chown --reference="$old" "$(dirname "$old")/$b.jar" && rm "$old"; n=$((n+1)); \
      done; \
    done; echo "replaced $n jars"; test "$n" -ge 8; rm -rf /tmp/jars

# Keep only these essential plugins:
# - opensearch-security (authentication/authorization) - already disabled via env var
# - opensearch-index-management (index lifecycle management)
# - opensearch-sql (SQL query support for Grafana PPL queries)
# - opensearch-job-scheduler (task scheduling)

USER 1000
