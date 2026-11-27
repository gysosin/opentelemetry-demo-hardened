# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0


ARG RUNTIME_IMAGE=docker.io/apache/kafka:4.3.2@sha256:852a0d49fc4e656b022e7f23785411802c9a088c78a7c5e39f33969de9c227a7

FROM ${RUNTIME_IMAGE}

USER root
ARG OTEL_JAVA_AGENT_VERSION

# Patch OS packages. gpg (only used while building the upstream image) is the sole user of sqlite-libs 3.53.4 (needs 3.54.1+), and
# Alpine 3.24 has no 3.54.1+, so drop both instead of shipping the vulnerable lib.
RUN apk upgrade --no-cache && apk del --no-cache gnupg

# The image's Temurin JRE lags on security releases: replace it with the newest Temurin 21 Alpine JRE.
ADD --checksum=sha256:72835f41a468ae949fc058f8ec6a73d303ca3e5ea165621e08aacb36bb537bba https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jre_x64_alpine-linux_hotspot_21.0.13.1_2.tar.gz /tmp/jre.tar.gz
RUN set -e; rm -rf /opt/java/openjdk; mkdir /opt/java/openjdk; \
    tar -xzf /tmp/jre.tar.gz -C /opt/java/openjdk --strip-components=1; rm /tmp/jre.tar.gz; /opt/java/openjdk/bin/java -version

# Replace vulnerable jars (jackson, jetty, jline, zstd-jni) with patched releases (matched by artifact name).
ARG MAVEN=https://repo1.maven.org/maven2
ADD --checksum=sha256:449798beb4c4ec26de9cc25b39ca2198036883fb905ca968cbef7136d19a25d9 ${MAVEN}/com/fasterxml/jackson/core/jackson-core/2.23.0/jackson-core-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:abd1edd2736c764da03fe6cb7a9de70d48dd0a198aed131604c564bff62f9cc1 ${MAVEN}/com/fasterxml/jackson/core/jackson-databind/2.23.0/jackson-databind-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:6a7eafc9ffcb190c4bb70c91618a5eaa371daf6672745f5fade524416548028e ${MAVEN}/com/fasterxml/jackson/dataformat/jackson-dataformat-csv/2.23.0/jackson-dataformat-csv-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:971bce7e65b63c7f78965c29aa35370143f01e21a420d02bb3cde32069360689 ${MAVEN}/com/fasterxml/jackson/dataformat/jackson-dataformat-yaml/2.23.0/jackson-dataformat-yaml-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:90388031bbcc4b732e994085d3c8e7dcd5543a5c455ae6ac52137ab0f05a663b ${MAVEN}/com/fasterxml/jackson/datatype/jackson-datatype-jdk8/2.23.0/jackson-datatype-jdk8-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:0e3b1954a57381519af24a57ed12a94d927fcedaac30b422c58654ee744fa204 ${MAVEN}/com/fasterxml/jackson/module/jackson-module-blackbird/2.23.0/jackson-module-blackbird-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:d44943e1d2b2399e362fa6ace4c263ef959b6d8bd91a871da9e860cf85fa1504 ${MAVEN}/com/fasterxml/jackson/module/jackson-module-jakarta-xmlbind-annotations/2.23.0/jackson-module-jakarta-xmlbind-annotations-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:e5b60c3088e0887b290ff9226394354589a1dad583743944b7f5538661056b4c ${MAVEN}/com/fasterxml/jackson/core/jackson-annotations/2.23/jackson-annotations-2.23.jar /tmp/jars/
ADD --checksum=sha256:095ef664d56e353d65a94dd43d576b6cc5ec7e5aeb0168b76e573b5bea967de6 ${MAVEN}/org/eclipse/jetty/jetty-alpn-client/12.0.41/jetty-alpn-client-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:e82b2dbe26c3524d2128baa6057bae94ecd1a567fb8af085579cf94de0e0beec ${MAVEN}/org/eclipse/jetty/jetty-client/12.0.41/jetty-client-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:34c7d495529ad3f771ea5097fd123635222a8eed87a142028aaf56d0b05e04f6 ${MAVEN}/org/eclipse/jetty/jetty-http/12.0.41/jetty-http-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:d1f5af592f5833facebd5799b88ec818a86feace9fe0b9093a7609c945f62cbc ${MAVEN}/org/eclipse/jetty/jetty-io/12.0.41/jetty-io-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:804e42eae8d309c4fcff5ffb0d13c874ecf8cda98f5ca86db11555f5f1f8422f ${MAVEN}/org/eclipse/jetty/jetty-security/12.0.41/jetty-security-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:23b8983fa92cc386ff509ad494f7ebe09c35c42487d1c119aadedadad9f41091 ${MAVEN}/org/eclipse/jetty/jetty-server/12.0.41/jetty-server-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:3255985c356ffbad5e77b1ca75c8dd03efc5c824db466ef8f4e62e1eefc77383 ${MAVEN}/org/eclipse/jetty/jetty-session/12.0.41/jetty-session-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:2f301ac9fb613ad21b6b4cc0d5659f4663ba953a779ed8abc670f84cb196775a ${MAVEN}/org/eclipse/jetty/jetty-util/12.0.41/jetty-util-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:02dff5b376e0b689ecbd02613c20ec7957186351c3f795ffad5a0ec557fc34a3 ${MAVEN}/org/eclipse/jetty/ee10/jetty-ee10-servlet/12.0.41/jetty-ee10-servlet-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:9dcb2131d6adcbb72e0396c5d583727537eb0f81de9bbca1059a62c59309391f ${MAVEN}/org/eclipse/jetty/ee10/jetty-ee10-servlets/12.0.41/jetty-ee10-servlets-12.0.41.jar /tmp/jars/
ADD --checksum=sha256:4e5bd308b578f52310d7a785f8d7ce0e6439590b4f31dfbd0b5d0a6dce088aa8 ${MAVEN}/org/jline/jline-native/4.6.0/jline-native-4.6.0.jar /tmp/jars/
ADD --checksum=sha256:badf5788cbfdea4e02f60f92d208367eb7af89083da2988f1babd61ea53dc955 ${MAVEN}/org/jline/jline-reader/4.6.0/jline-reader-4.6.0.jar /tmp/jars/
ADD --checksum=sha256:93d61fc5c5a9218636908b51c2e32c2c369d22b9422dfc749a9d35d2b412ee71 ${MAVEN}/org/jline/jline-terminal/4.6.0/jline-terminal-4.6.0.jar /tmp/jars/
ADD --checksum=sha256:2d03193dd02c4495be80b4aad571b78a9a21dd6e2cfeb63ae57451c53a9cd074 ${MAVEN}/com/github/luben/zstd-jni/1.5.7-26/zstd-jni-1.5.7-26.jar /tmp/jars/
ADD --checksum=sha256:f830f6128260c0b2cb9c7713f12c25231d04457aad0a185f499677d629e002d2 ${MAVEN}/com/fasterxml/jackson/jakarta/rs/jackson-jakarta-rs-base/2.23.0/jackson-jakarta-rs-base-2.23.0.jar /tmp/jars/
ADD --checksum=sha256:8ec4838aafce88aea853fbcf9f64ad255ab8ef9ebe2aec50a0ec92d9e091115d ${MAVEN}/com/fasterxml/jackson/jakarta/rs/jackson-jakarta-rs-json-provider/2.23.0/jackson-jakarta-rs-json-provider-2.23.0.jar /tmp/jars/
RUN set -e; cd /opt/kafka/libs; n=0; \
    for new in /tmp/jars/*.jar; do \
      b=$(basename "$new" .jar); name=${b%%-[0-9]*}; \
      for old in $name-[0-9]*.jar; do \
        [ -e "$old" ] && [ "$old" != "$b.jar" ] || continue; \
        rm "$old"; n=$((n+1)); \
      done; \
      install -m 644 -o appuser -g appuser "$new" .; \
    done; echo "replaced $n jars"; test "$n" -ge 20; rm -rf /tmp/jars

USER appuser

ADD --chown=appuser:appuser https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v$OTEL_JAVA_AGENT_VERSION/opentelemetry-javaagent.jar /tmp/opentelemetry-javaagent.jar

ENV KAFKA_CONTROLLER_LISTENER_NAMES=CONTROLLER
ENV KAFKA_LISTENER_SECURITY_PROTOCOL_MAP=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT
ENV KAFKA_GROUP_INITIAL_REBALANCE_DELAY_MS=0
ENV KAFKA_PROCESS_ROLES=controller,broker
ENV KAFKA_NODE_ID=1
ENV KAFKA_METADATA_LOG_SEGMENT_MS=15000
ENV KAFKA_METADATA_MAX_RETENTION_MS=60000
ENV KAFKA_METADATA_LOG_MAX_RECORD_BYTES_BETWEEN_SNAPSHOTS=2800
ENV KAFKA_AUTO_CREATE_TOPICS_ENABLE=true
ENV KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR=1
ENV KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR=1
ENV KAFKA_OPTS="-javaagent:/tmp/opentelemetry-javaagent.jar -Dotel.jmx.target.system=kafka-broker"
ENV CLUSTER_ID=ckjPoprWQzOf0-FuNkGfFQ
