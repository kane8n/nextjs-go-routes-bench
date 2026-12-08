#!/usr/bin/env bash
# Runs every benchmark configuration in sequence, starting and stopping the server for each.
# Usage: bench/all.sh   (run `pnpm build` first)
set -euo pipefail

cd "$(dirname "$0")/.."

PORT="${PORT:-3300}"
export BASE_URL="http://localhost:${PORT}"
SWITCHYARD_BINARY="$PWD/bench/bin/switchyard-darwin-arm64"
NEXT_BIN="$PWD/node_modules/next/dist/bin/next"
READY_TIMEOUT_SECONDS=30
STOP_TIMEOUT_SECONDS=10
SERVER_PROCESS_PATTERN='next-server|\.next/server/go-routes-|bin/switchyard-darwin'
ALL_TARGETS="ts/hello go/hello ts/json?n=14 go/json?n=14 ts/json?n=135 go/json?n=135 ts/json go/json ts/cpu go/cpu"
GO_TARGETS="go/hello go/json?n=14 go/json?n=135 go/json go/cpu"

if pgrep -f "$SERVER_PROCESS_PATTERN" > /dev/null; then
  echo "another Next.js server is running; stop it first (CPU and RSS are sampled by process name)" >&2
  exit 1
fi

mkdir -p bench/results

# run_config <label> <targets> <command...>
run_config() {
  local label="$1" targets="$2"
  shift 2
  local log="bench/results/${label}.server.log"

  echo "=== ${label}"
  PORT="$PORT" "$@" > "$log" 2>&1 &
  local server_pid=$!

  local waited=0
  until grep -q 'Ready' "$log"; do
    if ! kill -0 "$server_pid" 2> /dev/null || [ "$waited" -ge $((READY_TIMEOUT_SECONDS * 2)) ]; then
      echo "server failed to start; see ${log}" >&2
      kill "$server_pid" 2> /dev/null || true
      exit 1
    fi
    sleep 0.5
    waited=$((waited + 1))
  done

  k6 run --quiet --no-usage-report bench/smoke.js > "bench/results/${label}.smoke.txt" 2>&1
  TARGETS="$targets" bench/run.sh "$label"

  kill "$server_pid"
  wait "$server_pid" 2> /dev/null || true
  local stop_waited=0
  while pgrep -f "$SERVER_PROCESS_PATTERN" > /dev/null; do
    if [ "$stop_waited" -ge $((STOP_TIMEOUT_SECONDS * 2)) ]; then
      pkill -f "$SERVER_PROCESS_PATTERN" || true
    fi
    sleep 0.5
    stop_waited=$((stop_waited + 1))
  done
}

run_config node-front-v2 "$ALL_TARGETS" \
  node "$NEXT_BIN" start
run_config switchyard-v2 "$ALL_TARGETS" \
  env __NEXT_EXPERIMENTAL_SWITCHYARD_BINARY="$SWITCHYARD_BINARY" node "$NEXT_BIN" start --experimental-new-server
run_config node-front-gomaxprocs1 "$GO_TARGETS" \
  env GOMAXPROCS=1 node "$NEXT_BIN" start

echo "=== all done"
