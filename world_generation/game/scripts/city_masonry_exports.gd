extends RefCounted
## Exact finished goods from genuine civilian masonry/ceramic/recovery jobs.
## The same finite merchant, zero opening stock, sale-only; no generic
## construction substitutes, free stock, buyback or tax income.
const PRICES:={
  "stoneware_brick_stock": 3,
  "stoneware_tile_stock": 3,
  "porcelain_brick_stock": 5,
  "porcelain_tile_stock": 5,
  "refractory_brick_stock": 3,
  "refractory_tile_stock": 3,
  "lime_stabilized_brick_stock": 3,
  "lime_stabilized_tile_stock": 3,
  "gypsum_block_stock": 3,
  "gypsum_tile_stock": 3,
  "gypsum_wall_panel_stock": 4,
  "concrete_brick_stock": 3,
  "concrete_tile_stock": 3,
  "concrete_pipe_stock": 4,
  "glass_bottle_stock": 4,
  "adobe_tile_stock": 2,
  "recycled_concrete_component_stock": 2,
  "recycled_glass_bottle_stock": 4
}
static func has(id:String)->bool:return PRICES.has(id)
static func price(id:String)->int:return int(PRICES.get(id,0))
static func ids()->Array:return PRICES.keys()
