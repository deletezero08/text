#!/bin/sh
# Render the configuration from environment variables, then run the service.
set -eu
umask 077

: "${UUID:?UUID env required}"
: "${WSPATH:=/api}"
: "${PORT:=8080}"

if [ "${#UUID}" -ne 36 ] || ! printf '%s\n' "$UUID" | grep -Eq '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'; then
    echo 'UUID must be a canonical UUID.' >&2
    exit 1
fi
case "$WSPATH" in
    /*) ;;
    *) echo 'WSPATH must start with /.' >&2; exit 1 ;;
esac
case "$PORT" in
    ''|*[!0-9]*) echo 'PORT must be an integer between 1 and 65535.' >&2; exit 1 ;;
esac
if [ "${#PORT}" -gt 5 ] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
    echo 'PORT must be an integer between 1 and 65535.' >&2
    exit 1
fi

config=/usr/local/etc/node/config.json
# Set permissions before writing secrets, including when the file already exists.
: > "$config"
chmod 600 "$config"
jq --arg uuid "$UUID" --arg path "$WSPATH" --arg port "$PORT" \
    '.inbounds[0].settings.clients[0].id = $uuid |
     .inbounds[0].streamSettings.wsSettings.path = $path |
     .inbounds[0].port = ($port | tonumber)' \
    /usr/local/etc/node/config.template.json > "$config"
exec /usr/local/bin/core run -config "$config"
