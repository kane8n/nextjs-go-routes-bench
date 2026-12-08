// Usage: node bench/summarize.mjs bench/results/<label>.jsonl
import { readFileSync } from 'node:fs'

const median = (values) => {
  const sorted = [...values].sort((a, b) => a - b)
  return sorted[Math.floor(sorted.length / 2)]
}

const rows = readFileSync(process.argv[2], 'utf8')
  .split('\n')
  .filter(Boolean)
  .map((line) => JSON.parse(line))

const groups = new Map()
for (const row of rows) {
  const key = `${row.target}|${row.vus}`
  groups.set(key, [...(groups.get(key) ?? []), row])
}

console.log('| endpoint | 同時接続 | RPS | p50 (ms) | p95 (ms) | p99 (ms) | エラー率 |')
console.log('| --- | ---: | ---: | ---: | ---: | ---: | ---: |')
for (const [key, runs] of groups) {
  const [target, vus] = key.split('|')
  const pick = (field) => median(runs.map((run) => run[field]))
  console.log(
    `| ${target} | ${vus} | ${Math.round(pick('rps')).toLocaleString()} | ` +
      `${pick('p50').toFixed(2)} | ${pick('p95').toFixed(2)} | ${pick('p99').toFixed(2)} | ` +
      `${(Math.max(...runs.map((run) => run.failedRate)) * 100).toFixed(2)}% |`
  )
}
