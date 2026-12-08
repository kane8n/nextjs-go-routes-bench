export const dynamic = 'force-dynamic'

const SIEVE_LIMIT = 2_000_000

function countPrimes(limit: number): number {
  const composite = new Uint8Array(limit + 1)
  let count = 0
  for (let i = 2; i <= limit; i++) {
    if (composite[i] === 1) continue
    count++
    for (let j = i * i; j <= limit; j += i) composite[j] = 1
  }
  return count
}

export function GET(): Response {
  return Response.json({ limit: SIEVE_LIMIT, primes: countPrimes(SIEVE_LIMIT) })
}
