#!/usr/bin/env bash
# Always use a unique Compose project and the tracked example settings.
set -euo pipefail
cd "$(dirname "$0")/.."
unset POSTGRES_VOLUME POSTGRES_DB POSTGRES_USER POSTGRES_PASSWORD
export POSTGRES_PORT=0
project="zi-db-check-$(date +%s)-$$-$RANDOM"
dc=(docker compose -p "$project" --env-file .env.example -f docker-compose.yml)
"${dc[@]}" config --quiet
# Refuse cleanup if a future Compose change points at a persistent volume.
"${dc[@]}" config --format json | python3 -c '
import json, sys
config = json.load(sys.stdin)
volume = config["volumes"]["postgres_data"]
if volume.get("external") or volume["name"] != sys.argv[1] + "_postgres_data":
    sys.exit("Expected a unique test volume")
if config["services"]["postgres"]["ports"][0]["host_ip"] != "127.0.0.1":
    sys.exit("Local database must bind to loopback")
' "$project"
trap '"${dc[@]}" down --volumes' EXIT
sql() {
  "${dc[@]}" exec -T postgres psql -X -U zi_app -d zi_app -v ON_ERROR_STOP=1 -Atc "$1"
}
"${dc[@]}" up -d --wait --wait-timeout 90 postgres
sql 'CREATE TABLE probe(id integer); INSERT INTO probe VALUES (42)'
"${dc[@]}" up -d --force-recreate --wait --wait-timeout 90 postgres
[[ $(sql 'SELECT id FROM probe') == 42 ]]
echo 'PostgreSQL retained the test row after container replacement.'
