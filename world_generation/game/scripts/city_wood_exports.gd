extends RefCounted
## Exact finished civilian wood/paper stock for the same finite merchant.
## No opening merchant stock, raw log proxy, buyback, passive restock or taxes.
const PRICES:={"plywood":4,"bamboo_panel_stock":4,"willow_panel_stock":4,"wood_pellet_stock":2,"cork_panel_stock":4,"printed_book_stock":8}
static func has(id:String)->bool:return PRICES.has(id)
static func price(id:String)->int:return int(PRICES.get(id,0))
static func ids()->Array:return PRICES.keys()
