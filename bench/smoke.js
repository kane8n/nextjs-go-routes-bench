import http from 'k6/http'
import { check } from 'k6'

const BASE_URL = __ENV.BASE_URL || 'http://localhost:3100'
const PATHS = [
  'ts/hello',
  'go/hello',
  'ts/json',
  'go/json',
  'ts/json?n=14',
  'go/json?n=14',
  'ts/json?n=135',
  'go/json?n=135',
  'ts/cpu',
  'go/cpu',
  'go/info',
]
const BODY_PREVIEW_LENGTH = 120

export const options = { vus: 1, iterations: 1 }

export default function () {
  for (const path of PATHS) {
    const res = http.get(`${BASE_URL}/api/${path}`)
    check(res, { [`${path} is 200`]: (r) => r.status === 200 })
    console.log(
      `${path} status=${res.status} bytes=${res.body.length} ` +
        `type=${res.headers['Content-Type']} encoding=${res.headers['Content-Encoding']} ` +
        `body=${res.body.slice(0, BODY_PREVIEW_LENGTH)}`
    )
  }
}
