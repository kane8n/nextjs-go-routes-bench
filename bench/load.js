import http from 'k6/http'

const BASE_URL = __ENV.BASE_URL || 'http://localhost:3100'
const TARGET = __ENV.TARGET
const VUS = Number(__ENV.VUS || 1)
const DURATION = __ENV.DURATION || '10s'

export const options = {
  scenarios: {
    load: { executor: 'constant-vus', vus: VUS, duration: DURATION },
  },
  discardResponseBodies: true,
  summaryTrendStats: ['med', 'p(95)', 'p(99)', 'max'],
}

export default function () {
  http.get(`${BASE_URL}/api/${TARGET}`)
}

export function handleSummary(data) {
  const duration = data.metrics.http_req_duration.values
  const result = {
    target: TARGET,
    vus: VUS,
    rps: data.metrics.http_reqs.values.rate,
    requests: data.metrics.http_reqs.values.count,
    failedRate: data.metrics.http_req_failed.values.rate,
    p50: duration.med,
    p95: duration['p(95)'],
    p99: duration['p(99)'],
    max: duration.max,
  }
  return { stdout: `${JSON.stringify(result)}\n` }
}
