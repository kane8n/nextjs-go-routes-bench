export const dynamic = 'force-dynamic'

const DEFAULT_ITEM_COUNT = 1000
const MAX_ITEM_COUNT = 10_000
const UNIT_PRICE = 1.5

type Item = {
  id: number
  name: string
  price: number
  tags: string[]
}

function parseItemCount(request: Request): number {
  const raw = new URL(request.url).searchParams.get('n')
  if (raw === null) return DEFAULT_ITEM_COUNT
  const count = Number.parseInt(raw, 10)
  if (!Number.isInteger(count) || count < 1 || count > MAX_ITEM_COUNT) return DEFAULT_ITEM_COUNT
  return count
}

export function GET(request: Request): Response {
  const itemCount = parseItemCount(request)
  const items: Item[] = []
  for (let i = 0; i < itemCount; i++) {
    items.push({
      id: i,
      name: `item-${i}`,
      price: i * UNIT_PRICE,
      tags: ['next', 'bench', `tag-${i % 10}`],
    })
  }
  return Response.json({ items })
}
