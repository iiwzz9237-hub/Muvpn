#!/bin/sh
set -eu
umask 077
UUID=${UUID:-}
PORT=${PORT:-10000}
case "$PORT" in *[!0-9]*|0*) exit 1;; esac
[ "$PORT" -le 65535 ] || exit 1
[ "${#UUID}" = 36 ] && printf '%s\n' "$UUID" | grep -Eq '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' || { echo "Invalid UUID" >&2; exit 1; }
file=$(mktemp /tmp/config.XXXXXXXX.json)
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
