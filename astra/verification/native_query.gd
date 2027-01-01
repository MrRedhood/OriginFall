extends RefCounted
## Query boundary for an optional host-provided read lease. No native cell is
## interpreted as a V2 metre, and no native inventory enters independent stock.
const Citizens=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const Goods=preload("res://game/scripts/originai_resource_view.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const FEATURES:=["citizen_page","settlement_goods"]
const PAGE_LIMIT:=3

static func read(bridge,world_key:String,day:int,settlement:String,scenario:int)->Dictionary:
	if bridge==null or not bridge.has_method("read_lease") or not bridge.has_method("page") or not bridge.has_method("settlement_stock"):return {}
	var lease:Variant=bridge.read_lease()
	if lease is Dictionary:lease=lease.duplicate(true)
	if not lease is Dictionary or lease.get("abi")!=Goods.ABI_VERSION or lease.get("idle")!=true or lease.get("world_key")!=world_key or lease.get("day")!=day or lease.get("scenario")!=scenario:return {}
	if not lease.get("features") is Array or not lease.get("revision") is int or lease.revision<0:return {}
	for feature in FEATURES:
		if feature not in lease.features:return {}
	var cursor:=0
	var seen:Dictionary={}
	var people:Array=[]
	var missing:Array=[]
	for i in PAGE_LIMIT:
		var raw:Variant=bridge.page(cursor)
		if not raw is Dictionary or raw.get("scenario")!=scenario or raw.get("offset")!=cursor or not raw.get("more") is bool:return {}
		var result:=Citizens.decode(raw)
		if not result.ok or result.world_key!=world_key or result.day!=day:return {}
		for row in result.rows+result.unsupported:
			if seen.has(row.entity_id):return {}
			seen[row.entity_id]=true
		people.append_array(result.rows)
		missing.append_array(result.unsupported)
		if not raw.more:break
		if raw.rows.is_empty() or i+1==PAGE_LIMIT:return {}
		cursor+=raw.rows.size()
	var stock:Variant=bridge.settlement_stock(settlement)
	if not stock is Dictionary or stock.get("id")!=settlement or stock.get("world_key")!=world_key or stock.get("day")!=day:return {}
	var inventory:=Goods.project("settlement",settlement,day,stock.get("raw"),stock.get("goods"))
	if not inventory.ok or bridge.read_lease()!=lease:return {}
	return {"citizens":people,"unsupported":missing,"inventory":inventory,"day":day,"world_key":world_key,"revision":lease.revision}

static func independent_region(world,point:Vector2,day:int)->Dictionary:
	if world==null or world.virtual_contract()!="originfall.virtual_square.v2" or not Coordinates.inside(point.x,point.y,world.side_length_m) or day<0 or day>40000000:return {}
	var width:=floori(float(world.side_length_m)/Coordinates.REGION_M)
	return world.region_summary(floori(point.y/Coordinates.REGION_M)*width+floori(point.x/Coordinates.REGION_M),day)
