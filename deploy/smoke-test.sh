#!/usr/bin/env bash
# Run an image the way the infra role does (read-only, no capabilities) and use it like a client would:
# open an MCP session under the public host name, search Geizhals live, and check a foreign Host is refused.
#
#   deploy/smoke-test.sh <image>
set -euo pipefail

image=$1
host=geizhals-mcp.example
url=http://127.0.0.1:8000/mcp

docker run -d --name smoke -p 127.0.0.1:8000:8000 -e MCP_ALLOWED_HOSTS=$host \
  --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges:true "$image" >/dev/null
trap 'docker logs smoke; docker rm -f smoke >/dev/null' EXIT

for _ in $(seq 30); do
  [ "$(docker inspect -f '{{.State.Health.Status}}' smoke)" = healthy ] && break
  sleep 1
done
[ "$(docker inspect -f '{{.State.Health.Status}}' smoke)" = healthy ] || { echo "never became healthy"; exit 1; }

rpc() {
  curl -sS -H "Host: $host" -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
    ${session:+-H "mcp-session-id: $session"} "$@" "$url"
}

session=$(rpc -o /dev/null -D - -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{
  "protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"smoke-test","version":"1"}}}' \
  | tr -d '\r' | awk -F': ' 'tolower($1)=="mcp-session-id"{print $2}')
[ -n "$session" ] || { echo "initialize returned no session"; exit 1; }
rpc -o /dev/null -d '{"jsonrpc":"2.0","method":"notifications/initialized"}'

result=$(rpc -d '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{
  "name":"search_geizhals","arguments":{"query":"rtx 5070","rows":1}}}')
echo "$result"
grep -q 'best_price' <<<"$result" || { echo "search returned no priced hit"; exit 1; }

status=$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: evil.example' -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"ping"}' "$url")
[ "$status" = 421 ] || { echo "foreign Host got $status, expected 421"; exit 1; }

echo "smoke test passed"
