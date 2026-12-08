#!/usr/bin/env bash
# Usage: bench/run.sh <label>   (server must already be running on BASE_URL)
set -euo pipefail

LABEL="${1:?label is required}"
ROUNDS="${ROUNDS:-3}"
WARMUP_DURATION="${WARMUP_DURATION:-3s}"
MEASURE_DURATION="${MEASURE_DURATION:-10s}"
read -ra TARGETS <<< "${TARGETS:-ts/hello go/hello ts/json go/json ts/cpu go/cpu}"
read -ra CONCURRENCIES <<< "${CONCURRENCIES:-1 64}"

cd "$(dirname "$0")"
mkdir -p results
RAW="results/${LABEL}.jsonl"
CPU="results/${LABEL}.cpu.tsv"
: > "$RAW"
printf 'round\ttarget\tvus\tnode_cpu_s\tgo_cpu_s\tswitchyard_cpu_s\n' > "$CPU"

# Cumulative CPU seconds per server process: "<node> <go> <switchyard>".
cpu_snapshot() {
  ps -Ao time,command | awk '
    $2 ~ /next-server/       { split($1, t, ":"); cpu["node"] += t[1] * 60 + t[2] }
    $2 ~ /\.next\/server\/go-routes-/       { split($1, t, ":"); cpu["go"] += t[1] * 60 + t[2] }
    $2 ~ /bin\/switchyard-darwin/ { split($1, t, ":"); cpu["switchyard"] += t[1] * 60 + t[2] }
    END { printf "%.2f %.2f %.2f", cpu["node"], cpu["go"], cpu["switchyard"] }'
}

for round in $(seq 1 "$ROUNDS"); do
  for target in "${TARGETS[@]}"; do
    for vus in "${CONCURRENCIES[@]}"; do
      TARGET="$target" VUS="$vus" DURATION="$WARMUP_DURATION" \
        k6 run --quiet --no-usage-report load.js > /dev/null
      read -r node_before go_before switchyard_before <<< "$(cpu_snapshot)"
      TARGET="$target" VUS="$vus" DURATION="$MEASURE_DURATION" \
        k6 run --quiet --no-usage-report load.js | tee -a "$RAW"
      read -r node_after go_after switchyard_after <<< "$(cpu_snapshot)"
      awk -v round="$round" -v target="$target" -v vus="$vus" \
        -v node="$node_before $node_after" -v go="$go_before $go_after" \
        -v switchyard="$switchyard_before $switchyard_after" 'BEGIN {
          split(node, n, " "); split(go, g, " "); split(switchyard, s, " ")
          printf "%s\t%s\t%s\t%.2f\t%.2f\t%.2f\n", round, target, vus, n[2] - n[1], g[2] - g[1], s[2] - s[1]
        }' >> "$CPU"
    done
  done
done

ps -Ao rss,command | grep -E 'next-server|\.next/server/go-routes-|bin/switchyard-darwin' | grep -v grep \
  | awk '{printf "%.0f MB  %s %s\n", $1/1024, $2, $3}' > "results/${LABEL}.rss.txt"
cat "results/${LABEL}.rss.txt"
