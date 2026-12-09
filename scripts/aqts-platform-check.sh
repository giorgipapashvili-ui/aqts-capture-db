#!/usr/bin/env bash
set -euo pipefail

DOMAIN="${AQTS_DOMAIN:-https://alprojects.duckdns.org}"
FEDERATION="${AQTS_FEDERATION_URL:-https://ais-pre-5emxcvqvyja44phtm4k5u5-772081991248.europe-west2.run.app}"
COMPOSE_ENV="${AQTS_ENV_FILE:-}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -z "$COMPOSE_ENV" ]]; then
  if [[ -f "$ROOT/.env" ]]; then
    COMPOSE_ENV="$ROOT/.env"
  else
    COMPOSE_ENV="$ROOT/.env.example"
  fi
fi

status() {
  local method="$1"
  local url="$2"
  local code content_type
  local response_headers
  response_headers="$(mktemp)"
  if [[ "$method" == "POST" ]]; then
    code="$(curl --silent --show-error --max-time 20 -X "$method" \
      -H 'Content-Type: application/json' --data "$3" \
      -D "$response_headers" -o /dev/null -w '%{http_code}' "$url" 2>/dev/null || true)"
  else
    code="$(curl --silent --show-error --max-time 20 -X "$method" \
      -D "$response_headers" -o /dev/null -w '%{http_code}' "$url" 2>/dev/null || true)"
  fi
  content_type="$(awk 'BEGIN{IGNORECASE=1} /^Content-Type:/ {gsub("\r",""); sub(/^[^:]*:[[:space:]]*/,""); print; exit}' "$response_headers")"
  rm -f "$response_headers"
  printf '%-5s %-55s %s %s\n' "$method" "$url" "${code:-000}" "${content_type:-}"
}

echo "AQTS platform readiness"
echo "Domain: $DOMAIN"
echo "Federation: $FEDERATION"
echo

echo "IDE configuration"
python3 - "$ROOT" <<'PY'
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
configs = [
    ("VS Code", root / ".vscode/mcp.json", "servers", "url"),
    ("Theia", root / ".theia/settings.json", "ai-features.mcp.mcpServers", "serverUrl"),
]
for label, path, outer, url_key in configs:
    if not path.is_file():
        print(f"  {label}: MISSING {path.relative_to(root)}")
        continue
    data = json.loads(path.read_text(encoding="utf-8"))
    servers = data[outer]
    server = servers["aqts-mediator"]
    url = server[url_key]
    if url != "https://alprojects.duckdns.org/mcp":
        raise SystemExit(f"  {label}: unexpected MCP URL {url}")
    if label == "Theia" and not server.get("oauth", {}).get("enabled"):
        raise SystemExit("  Theia: OAuth is not enabled")
    print(f"  {label}: OK ({url}, OAuth managed by IDE)")
PY

echo
echo "OAuth discovery"
python3 - "$DOMAIN" <<'PY'
import json
import sys
import urllib.request

base = sys.argv[1].rstrip("/")
for path, required in (
    ("/.well-known/oauth-protected-resource", ("resource", "authorization_servers")),
    ("/.well-known/oauth-authorization-server", ("issuer", "authorization_endpoint", "token_endpoint")),
):
    url = base + path
    try:
        with urllib.request.urlopen(url, timeout=20) as response:
            data = json.loads(response.read().decode("utf-8"))
            missing = [key for key in required if key not in data]
            if missing:
                print(f"  FAIL {path}: missing required metadata fields")
                raise SystemExit(1)
            print(f"  OK   {path}: valid OAuth metadata")
    except Exception as error:
        print(f"  FAIL {path}: {type(error).__name__}")
        raise SystemExit(1)
PY

echo
echo "Unauthenticated MCP transport (401 is expected until the IDE signs in)"
status POST "$DOMAIN/mcp" '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"aqts-readiness-check","version":"1.0"}}}'

echo
echo "Federation control-plane routes (404 means unavailable on the current deployment)"
status GET "$DOMAIN/all-chat-control.json"
status GET "$FEDERATION/all-chat-control.json"
status GET "$FEDERATION/api/health"
status GET "$FEDERATION/worker_exchange"
status GET "$FEDERATION/api/ports"
status GET "$DOMAIN/api/aqts-domain/mesh/challenge"

echo
echo "Local Compose validation ($COMPOSE_ENV)"
if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  docker compose --env-file "$COMPOSE_ENV" -f "$ROOT/docker-compose.yml" config --quiet
  echo "  OK Compose file and selected environment are valid"
else
  echo "  SKIP Docker Compose is unavailable"
fi

echo
echo "No credentials were sent, saved, or printed by this check."
