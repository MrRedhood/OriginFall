extends RefCounted
## A Stone Age gameplay plan using the existing village general store visual.
## The older PBL-000075 construction definition, visual identity and history
## are unchanged. This is finite local distribution custody, not a second
## food ledger, currency system or household barter market.
const ID:="BLD-930002"
const VISUAL:="PBL-000075"
const PACK:="Priority_Retail_004.glb"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R2"}
const GEOMETRY:=["R0","R1","R2"]
const CAPACITY:=120
const LOT:=10
const MATERIALS:=["oak_branch","oak_log","cobble","river_pebble","river_gravel","alluvial_clay","common_reed_fiber","common_reed_culm","common_reed_thatch","dry_firewood"]
const FOOD:=["camp_fruit_nut_ration","camp_dried_wild_forage","hazelnut","chestnut","walnut","pine_nut","wild_apple","wild_pear","blackberry","raspberry","wild_strawberry","blueberry","bilberry","lingonberry","cloudberry","mulberry","wild_fig"]
const WATER:=["river_freshwater","stream_freshwater","lake_freshwater","rainwater","spring_water","well_water","potable_water"]
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if id!=ID:return {}
	return {"id":ID,"name":"Starter Market","era":"Stone Age","role":"storage","capacity":CAPACITY,"width_m":6.8,"depth_m":5.53,"site_width_m":7.0,"site_depth_m":6.0,"max_slope_deg":8,"site_rule":"drained","wear_per_day":5,"techs":[],"stages":[{"name":"Stone footings","labor_hours":12,"materials":{"cobble":12}},{"name":"Timber frame","labor_hours":24,"materials":{"oak_log":12}},{"name":"Roof and counter","labor_hours":16,"materials":{"common_reed_thatch":12,"alluvial_clay":6}}],"maintenance":{"oak_log":2,"common_reed_thatch":2},"workstation_tags":[],"notes":"Communal starter distribution: reserve and retrieve exact owned provisions and small material lots; no new stock or OriginCoin. Fixed footprint.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"source":"assets/qa/priority_retail_004_geometry.json","starter_market_visual":VISUAL}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	for d in base.records:
		if d.get("id")==ID:return base.duplicate(true) if d==definition(ID) else {}
	var out:=base.duplicate(false)
	out.records=base.records.duplicate()
	out.compatible_prefix_counts=base.get("compatible_prefix_counts",[]).duplicate()
	out.compatible_prefix_counts.append(base.records.size())
	out.records.append(definition(ID))
	return out
static func eligible(stock,id:String)->bool:
	return not stock.resource(id).is_empty() and (id in MATERIALS or id in FOOD or id in WATER)
static func profile(id:String)->Dictionary:
	if id!=ID:return {}
	return {"name":"Starter Market","category":"Building exterior","description":"Fixed 7 × 6 tile communal distribution counter. Existing village general store visual; not a new visual asset.","use":"Reserve and release exact owned food, water and small building-material lots. Before and after OriginCoin research, one willing idle adult can release whole lots to cover the next ration shortage; the ordinary ration owner consumes them once. No added fee, merchant wage or free goods; no passive living charge. Completed markets can receive compatible local cargo within 160 m via paid carriers and named work. Only non-ration materials may be shipped out manually; automatic outgoing routes and hauling away provisions are unavailable, preserving the local ration service.","find":"Drained level land near the settlement; within 160 m for local storage access.","acquire":"Available from Stone Age, no research required. Pay the normal three construction stages and maintenance.","status":"Operational finite local stock custody and bounded communal ration distribution in both barter and currency eras. Household barter transactions and prices are not implemented.","era":"Stone Age","source":"assets/qa/priority_retail_004_geometry.json","visual_asset_id":VISUAL}
