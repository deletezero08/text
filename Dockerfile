# Official linux/amd64 release, pinned for reproducible builds.
ARG CORE_VERSION=v26.11.9

FROM alpine:latest AS fetch
ARG CORE_VERSION
ARG TARGETARCH
RUN test "${TARGETARCH:-amd64}" = amd64 || \
    { echo 'This image requires linux/amd64 (linux-64 release).' >&2; exit 1; }
RUN apk add --no-cache curl unzip ca-certificates && \
    release_url="https://github.com/XTLS/Xray-core/releases/download/${CORE_VERSION}" && \
    curl -fsSL --retry 3 -o /tmp/core.zip "${release_url}/Xray-linux-64.zip" && \
    curl -fsSL --retry 3 -o /tmp/core.zip.dgst "${release_url}/Xray-linux-64.zip.dgst" && \
    digest="$(awk '/^SHA(2-)?256[[:space:](=:]/ { sub(/.*=[[:space:]]*/, ""); gsub(/[[:space:]]/, ""); print; exit }' /tmp/core.zip.dgst)" && \
    test "${#digest}" -eq 64 && \
    case "$digest" in *[!a-fA-F0-9]*) exit 1 ;; esac && \
    printf '%s  /tmp/core.zip\n' "$digest" | sha256sum -c - && \
    mkdir -p /out && \
    unzip /tmp/core.zip xray geoip.dat geosite.dat -d /out && \
    mv /out/xray /out/core && chmod 755 /out/core

FROM alpine:latest
RUN apk add --no-cache jq ca-certificates
COPY --from=fetch /out/core /usr/local/bin/core
COPY --from=fetch /out/geoip.dat /usr/local/bin/geoip.dat
COPY --from=fetch /out/geosite.dat /usr/local/bin/geosite.dat
COPY config.template.json /usr/local/etc/node/config.template.json
COPY entrypoint.sh /entrypoint.sh
RUN chmod 755 /entrypoint.sh

# PaaS platforms can override PORT at runtime.
ENV PORT=8080
EXPOSE 8080
ENTRYPOINT ["/entrypoint.sh"]
