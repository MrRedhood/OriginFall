extends RefCounted
## Independent expected runtime coordinates from the five pre-compaction stock
## specifications, not the mutable runtime binding registry.
const SPECS := ["city_prepared_dishes","city_prepared_dishes_rev11","city_apparel_stock","city_food_stock_rev12","city_ordinary_stock","city_household_stock"]
static func references()->Dictionary:
	var assets:Array[String]=[]
	for spec in SPECS:
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/"+spec+".json"))
		for aid in data.visuals.values():
			if aid!="APE-000034":
				assert(aid not in assets)
				assets.append(aid)
	assert(assets.size()==141)
	assets.sort()
	var out:Dictionary={}
	for i in assets.size():
		var pack:="city_stock_compact_%03d.png"% (floori(float(i)/64.0)+1)
		var cell:=i%64
		out[assets[i]]={"pack":pack,"rect":Rect2((cell%8)*128,floori(float(cell)/8.0)*128,128,128)}
	return out
