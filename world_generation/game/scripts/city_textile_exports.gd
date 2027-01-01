extends RefCounted
## Exact produced-only civilian textile exports. External merchant inventory
## starts at zero and increases only after a confirmed real owned-goods sale.
## No buyback, grant, passive restock, tax or additional wallet.
const PRICES:={
  "bark_dyed_linen_cloth": 5,
  "finished_linen_cloth": 4,
  "bark_dyed_hemp_cloth": 5,
  "finished_hemp_cloth": 4,
  "bark_dyed_cotton_cloth": 5,
  "finished_cotton_cloth": 4,
  "bark_dyed_wool_cloth": 5,
  "finished_wool_cloth": 4,
  "bark_dyed_jute_cloth": 5,
  "finished_jute_cloth": 4,
  "bark_dyed_ramie_cloth": 5,
  "finished_ramie_cloth": 4,
  "bark_dyed_nettle_cloth": 5,
  "finished_nettle_cloth": 4,
  "bark_dyed_bamboo_cloth": 5,
  "finished_bamboo_cloth": 4,
  "woven_wool_rug": 8
}
static func has(id:String)->bool:return PRICES.has(id)
static func price(id:String)->int:return int(PRICES.get(id,0))
static func ids()->Array:return PRICES.keys()
