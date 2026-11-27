# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

# Keep this tag aligned with src/grafana/provisioning/datasources/opensearch.yaml.
ARG RUNTIME_IMAGE=docker.io/opensearchproject/opensearch:3.9.0@sha256:3bf4fe26aeb9f7b03c0ebcb1302bb24e855ee6b89fd926d26a71a83ef6f7e076

FROM ${RUNTIME_IMAGE}

USER 0

# Patch OS packages
RUN yum update -y --releasever=latest && yum clean all && rm -rf /var/cache/yum
# The bundled pip/setuptools wheels (only used by python's ensurepip/venv) are old and flagged by OSV; opensearch never uses them.
RUN rm -f /usr/share/python3-wheels/*.whl

# The bundled JDK lags on security releases: replace it with the same major from Eclipse Temurin.
ADD --checksum=sha256:760f91b22c3efc9bd1b64ff950598231be82928cc807e30691a0e7a2995a62c0 https://github.com/adoptium/temurin25-binaries/releases/download/jdk-25.0.5.1%2B2/OpenJDK25U-jdk_x64_linux_hotspot_25.0.5.1_2.tar.gz /tmp/jdk.tar.gz
RUN set -e; cd /usr/share/opensearch; owner=$(stat -c %u:%g jdk); rm -rf jdk; mkdir jdk; \
    tar -xzf /tmp/jdk.tar.gz -C jdk --strip-components=1; chown -R "$owner" jdk; rm /tmp/jdk.tar.gz; jdk/bin/java -version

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
# jackson 3.x stays on 3.2.4: OpenSearch 3.9 subclasses jackson-core 3 internals and 3.3.0 breaks it (NoSuchMethodError in YamlXContent)
ADD --checksum=sha256:c4cec3792390a2bbe6020d59be52160fd38d15de0f00dc52702eb91128c695a5 ${MAVEN}/com/alibaba/druid/1.2.28/druid-1.2.28.jar /tmp/jars/
ADD --checksum=sha256:449798beb4c4ec26de9cc25b39ca2198036883fb905ca968cbef7136d19a25d9 ${MAVEN}/com/fasterxml/jackson/core/jackson-core/2.23.0/jackson-core-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:abd1edd2736c764da03fe6cb7a9de70d48dd0a198aed131604c564bff62f9cc1 ${MAVEN}/com/fasterxml/jackson/core/jackson-databind/2.23.0/jackson-databind-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:7259c1efb600193cd6d10cc598e50f35477b5889c266d238965d466d762e4edf ${MAVEN}/com/fasterxml/jackson/dataformat/jackson-dataformat-cbor/2.23.0/jackson-dataformat-cbor-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:971bce7e65b63c7f78965c29aa35370143f01e21a420d02bb3cde32069360689 ${MAVEN}/com/fasterxml/jackson/dataformat/jackson-dataformat-yaml/2.23.0/jackson-dataformat-yaml-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:f348f4de49644afa0ccbff6b018709a5f0f1468c76852e4217051890a0b8528c ${MAVEN}/com/fasterxml/jackson/datatype/jackson-datatype-jsr310/2.23.0/jackson-datatype-jsr310-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:2d03193dd02c4495be80b4aad571b78a9a21dd6e2cfeb63ae57451c53a9cd074 ${MAVEN}/com/github/luben/zstd-jni/1.5.7-26/zstd-jni-1.5.7-26.jar /tmp/jars/
ADD --checksum=sha256:b530942257fb935f8b2cfaa5f8eb5bd59c555fd8e8d01b8ce98912e077ea606c ${MAVEN}/com/google/guava/guava/33.7.2-jre/guava-33.7.2-jre.jar /tmp/jars/
ADD --checksum=sha256:dd3e8a13a2d669bf84fb8d834de35ce4875f27157698d206241ec8488aadcaf7 ${MAVEN}/org/antlr/antlr4-runtime/4.13.2/antlr4-runtime-4.13.2.jar /tmp/jars/
ADD --checksum=sha256:d3ca2f34492909aec7b3ee745ca941f68928b37a3ce075493aa0a463eb50343f ${MAVEN}/org/apache/calcite/avatica/avatica-core/1.29.0/avatica-core-1.29.0.jar /tmp/jars/
ADD --checksum=sha256:9d6e4f9aca37bc3d527bde29efd67dd9ea8f11fc69e78d07fd8af071caf8558c ${MAVEN}/org/apache/calcite/avatica/avatica-metrics/1.29.0/avatica-metrics-1.29.0.jar /tmp/jars/
ADD --checksum=sha256:494b9f5fccf008042d5a72c5bf00629b144c0ba7362a9864cbb02234c9772651 ${MAVEN}/tools/jackson/core/jackson-core/3.2.4/jackson-core-3.2.4.jar /tmp/jars/
ADD --checksum=sha256:c4af37223d5024f1294a5450598b01b65f30c53d9e906f02c3955ba1fb14a67d ${MAVEN}/tools/jackson/core/jackson-databind/3.2.4/jackson-databind-3.2.4.jar /tmp/jars/
ADD --checksum=sha256:52b392e464e4bfb9c4a109c86fb5721ba0cdece95b74da4f487b16c7c28f2f32 ${MAVEN}/tools/jackson/dataformat/jackson-dataformat-cbor/3.2.4/jackson-dataformat-cbor-3.2.4.jar /tmp/jars/
ADD --checksum=sha256:39c4ccb3933aa6739d76591ef4496347bc21c1f47165a0ad7e6536de38deabee ${MAVEN}/tools/jackson/dataformat/jackson-dataformat-smile/3.2.4/jackson-dataformat-smile-3.2.4.jar /tmp/jars/
ADD --checksum=sha256:b5edac76d73f983dee7bc929557aa68c38424b9a3b851caf8a382aaca67a9f32 ${MAVEN}/tools/jackson/dataformat/jackson-dataformat-yaml/3.2.4/jackson-dataformat-yaml-3.2.4.jar /tmp/jars/
ADD --checksum=sha256:e5b60c3088e0887b290ff9226394354589a1dad583743944b7f5538661056b4c ${MAVEN}/com/fasterxml/jackson/core/jackson-annotations/2.23/jackson-annotations-2.23.jar /tmp/jars/
RUN set -e; cd /usr/share/opensearch; n=0; \
    for new in /tmp/jars/*.jar; do \
      b=$(basename "$new" .jar); name=${b%%-[0-9]*}; ver=${b#"$name"-}; major=${ver%%.*}; \
      for old in lib/$name-$major.*.jar modules/*/$name-$major.*.jar plugins/*/$name-$major.*.jar; do \
        [ -e "$old" ] && [ "$(basename "$old")" != "$b.jar" ] || continue; \
        cp "$new" "$(dirname "$old")/" && chown --reference="$old" "$(dirname "$old")/$b.jar" && rm "$old"; n=$((n+1)); \
      done; \
    done; echo "replaced $n jars"; test "$n" -ge 20; rm -rf /tmp/jars
# org.json uses date versions, so it is swapped explicitly (opensearch-sql plugin)
ADD --checksum=sha256:7dd2de1533e766e2b6c07d8194da85145ad313a167a4760050f5c9b6839604fe ${MAVEN}/org/json/json/20260814/json-20260814.jar /tmp/json-20260814.jar
RUN set -e; cd /usr/share/opensearch/plugins/opensearch-sql; old=$(ls json-2*.jar); \
    cp /tmp/json-20260814.jar . && chown --reference="$old" json-20260814.jar && rm "$old" /tmp/json-20260814.jar

# Keep only these essential plugins:
# - opensearch-security (authentication/authorization) - already disabled via env var
# - opensearch-index-management (index lifecycle management)
# - opensearch-sql (SQL query support for Grafana PPL queries)
# - opensearch-job-scheduler (task scheduling)

USER 1000
