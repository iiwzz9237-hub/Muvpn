#!/bin/sh
set -eu
umask 077
UUID=${UUID:-}
PORT=${PORT:-10000}
case "$PORT" in *[!0-9]*|0*) exit 1;; esac
[ "$PORT" -le 65535 ] || exit 1
fail() { echo "$1" >&2; exit 1; }
[ -n "$UUID" ] || fail "UUID_MISSING: set UUID in service Environment"
UUID=$(printf '%s' "$UUID" | tr -d '[:space:]' | sed -e 's/^UUID=//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'$/\1/")
case "$UUID" in
  vless://*) fail "UUID_LINK: paste only the ID" ;;
  *[!0-9a-fA-F-]*) fail "UUID_CHAR: use ASCII hex digits and hyphens only" ;;
esac
hex=$(printf '%s' "$UUID" | tr -d '-')
[ "${#hex}" = 32 ] || fail "UUID_LENGTH: expected 32 hex digits, got ${#hex}"
UUID=$(printf '%s\n' "$hex" | sed -E 's/^(.{8})(.{4})(.{4})(.{4})(.{12})$/\1-\2-\3-\4-\5/')
[ "${#UUID}" = 36 ] || fail "UUID_FORMAT"
echo "UUID_OK"
file="$(mktemp -d /tmp/xray.XXXXXX)/config.json"
cat > "$file" <<JSON
{
 "log":{"loglevel":"error","access":"none"},
 "inbounds":[{"listen":"0.0.0.0","port":$PORT,"protocol":"vless",
   "settings":{"clients":[{"id":"$UUID"}],"decryption":"none"},
   "streamSettings":{"network":"ws","wsSettings":{"path":"/ws"}}}],
 "outbounds":[{"protocol":"freedom","settings":{"domainStrategy":"UseIPv4"}},
              {"protocol":"blackhole","tag":"deny"}],
 "routing":{"domainStrategy":"IPOnDemand","rules":[
 {"type":"field","port":"25,465,587","outboundTag":"deny"},
 {"type":"field","ip":["0.0.0.0/8","10.0.0.0/8","100.64.0.0/10","127.0.0.0/8","169.254.0.0/16","172.16.0.0/12","192.168.0.0/16","224.0.0.0/3","::/128","::1/128","fc00::/7","fe80::/10","ff00::/8"],"outboundTag":"deny"}]}
}
JSON
unset UUID
exec xray run -c "$file"
