extends RefCounted
## Derived cache index over the SINGLE production reservation ledger.
## No independent stock counters serialized. Receipt release returns exact
## owned units, never grants a new external receipt. Each deposit is a lot.
const TYPE_ID:="BLD-000021"
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const PREFIX:="cache:"
const CAPACITY:=25
const REACH_M:=160.0
const MAX_LOT:=10
const MAX_SERIAL:=100000
const MAX_CHOICES:=30
## Storage in abstract units, not kilograms. Preserve original basket limits.
const TYPE_CAPACITY:={"BLD-000021":25,"BLD-000023":200,"BLD-000024":500,"BLD-000027":3000,"BLD-000030":5000}
const TYPE_LOT:={"BLD-000021":10,"BLD-000023":50,"BLD-000024":100,"BLD-000027":250,"BLD-000030":500}
const TYPE_LABEL:={"BLD-000021":"Raised basket cache","BLD-000023":"Clay jar storehouse","BLD-000024":"Raised timber granary","BLD-000027":"Community granary","BLD-000030":"Early trade warehouse"}
const MAX_ACTIVE_LOTS_PER_SITE:=64
const STORAGE_WAREHOUSE_CATEGORIES:=["Stone and earth","River & floodplain","Soils and sediments","Ores","Minerals","Mineral-specific extraction products","Stone-specific construction products","Construction products","Refined metals","Textile products","Fiber crops","Gemstones","Named geological resources"]
const DRY_CARGO_KEYS:=["dry_firewood","peat_block","dried_dung_fuel","lignite","bituminous_coal","anthracite","oil_shale","coconut_husk","coconut_coir","bamboo_culm","rattan_cane","cork_bark","common_reed","papyrus_stalk","bulrush_stem","sedge_fiber","willow_withy"]
const DRY_GRAIN_KEYS:=["amaranth_grain_seed","buckwheat_seed","quinoa_seed","wild_rice_aquatic_grain"]
const DRY_FOOD_KEYS:=["dried_fish","smoked_meat","dried_fruit","wheat_flour","barley_flour","milk_powder","refined_sugar","corn_starch","pasta","roasted_coffee","camp_dried_wild_forage"]
static func supports(definition_id:String)->bool:return TYPE_CAPACITY.has(definition_id) or CivicVariants.is_storage(definition_id) or SpecialStorage.has(definition_id)
static func capacity_for(definition_id:String)->int:return int(TYPE_CAPACITY.get(definition_id,0)) if TYPE_CAPACITY.has(definition_id) else SpecialStorage.capacity(definition_id) if SpecialStorage.has(definition_id) else CivicVariants.storage_capacity(definition_id)
static func lot_limit_for(definition_id:String)->int:return int(TYPE_LOT.get(definition_id,0)) if TYPE_LOT.has(definition_id) else SpecialStorage.lot_limit(definition_id) if SpecialStorage.has(definition_id) else CivicVariants.storage_lot(definition_id)
static func label_for(definition_id:String)->String:return str(TYPE_LABEL.get(definition_id,"")) if TYPE_LABEL.has(definition_id) else SpecialStorage.storage_label(definition_id) if SpecialStorage.has(definition_id) else CivicVariants.storage_label(definition_id)
static func _grain(resource:Dictionary,id:String)->bool:
	return resource.get("category") in ["Grains and crops","Legumes","Nuts and seeds"] or id in DRY_GRAIN_KEYS or (resource.get("category")=="Crop-specific resources" and (id.ends_with("_grain") or id.ends_with("_flour") or id.ends_with("_bran") or id.ends_with("_seed")))
const EXPLICIT_COMPACT=["oak_branch","willow_branch","willow_twig","river_pebble","common_reed_fiber","common_reed_culm","oak_leaf","flint","river_flint_nodule","dry_firewood","camp_dried_wild_forage","reed_cordage"]
var serial:=0
var active:Dictionary={}
func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _whole(v:Variant,minimum:int,maximum:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floorf(float(v))==float(v) and v>=minimum and v<=maximum
func _eligible(stock,id:String,definition_id:String=TYPE_ID)->bool:
	var resource:Dictionary=stock.resource(id)
	if resource.is_empty() or not supports(definition_id):return false
	if SpecialStorage.has(definition_id):return SpecialStorage.storage_allows(definition_id,id)
	if CivicVariants.is_storage(definition_id):
		if CivicVariants.tier(definition_id)=="dry-food":return _grain(resource,id) or id in DRY_FOOD_KEYS
		return CivicVariants.storage_allows(definition_id,id)
	if definition_id==TYPE_ID:return resource.get("era")=="Stone Age" and (resource.get("category")=="Nuts and seeds" or id in EXPLICIT_COMPACT)
	if definition_id in ["BLD-000024","BLD-000027"]:return _grain(resource,id)
	if definition_id=="BLD-000023":return _grain(resource,id) or id in DRY_FOOD_KEYS or id in EXPLICIT_COMPACT
	return _grain(resource,id) or id in DRY_FOOD_KEYS or id in EXPLICIT_COMPACT or id in DRY_CARGO_KEYS or resource.get("category") in STORAGE_WAREHOUSE_CATEGORIES or (resource.get("category") in ["Tree products","Wild tree products"] and (id.ends_with("_log") or id.ends_with("_wood") or id.ends_with("_branch") or id.ends_with("_bark") or id.ends_with("_rod") or id.ends_with("_rods") or id.ends_with("_twigs") or id.ends_with("_strips") or id.ends_with("_sheets")))
func _key(id:String,n:int)->String:return PREFIX+id+":"+str(n)
func _units(rows:Dictionary)->int:
	var total:=0
	for lot in rows.values():total+=int(lot.units)
	return total
func summary(id:String,definition_id:String=TYPE_ID)->Dictionary:
	var rows:Dictionary=active.get(id,{})
	return {"used":_units(rows),"capacity":capacity_for(definition_id),"lots":rows.size()}
func _reach(world,record:Dictionary,lat:float,lon:float)->float:
	if not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI:return INF
	return float(world.distance_m(lat,lon,float(record.lat),float(record.lon)))
func view(world,stock,record:Dictionary,operational:bool,boundary:bool,lat:float,lon:float)->Dictionary:
	var definition_id:=str(record.get("definition_id",""))
	if not supports(definition_id) or record.get("status")=="cancelled":return {}
	var rows:Dictionary=active.get(record.id,{})
	var used:=_units(rows)
	var distance:=_reach(world,record,lat,lon)
	var reason:="Move within 160 m of this cache." if distance>REACH_M else ""
	if definition_id!=TYPE_ID and distance>REACH_M:reason="Move within 160 m of this store."
	if not operational:reason="Complete or repair this cache before accessing it." if definition_id==TYPE_ID else "Complete or repair this store before accessing it."
	elif not boundary:reason="Wait for the current workshop day to finish."
	var lots:Array[Dictionary]=[]
	var ids:=rows.keys();ids.sort()
	for id in ids:
		var lot:Dictionary=rows[id]
		lots.append({"id":id,"resource":lot.resource,"units":lot.units,"name":stock.resource(lot.resource).get("name",lot.resource),"can_retrieve":reason.is_empty() and stock.available(lot.resource)<=stock.MAX_STOCK-int(lot.units)})
	var choices:Array[Dictionary]=[]
	var capacity:=capacity_for(definition_id)
	var lot_limit:=lot_limit_for(definition_id)
	if reason.is_empty() and used<capacity and serial<MAX_SERIAL and rows.size()<MAX_ACTIVE_LOTS_PER_SITE:
		# Bounded current compact resource types; no historical receipt scan.
		var owned:Dictionary=stock.inventory_snapshot()
		var keys:=owned.keys();keys.sort()
		for id in keys:
			if not _eligible(stock,str(id),definition_id):continue
			choices.append({"id":id,"name":stock.resource(id).get("name",id),"available":int(owned[id]),"max_units":mini(lot_limit,mini(capacity-used,int(owned[id])))})
			if choices.size()>=MAX_CHOICES:break
	return {"kind":"basket_cache" if definition_id==TYPE_ID else "local_storage","storage_name":label_for(definition_id),"definition_id":definition_id,"id":record.id,"used":used,"capacity":capacity,"lot_limit":lot_limit,"distance_m":distance,"ready":reason.is_empty(),"reason":reason,"next_serial":serial+1,"choices":choices,"lots":lots}
func transfer(world,stock,record:Dictionary,operational:bool,boundary:bool,raw:Dictionary,lat:float,lon:float)->Dictionary:
	var definition_id:=str(record.get("definition_id",""))
	if not supports(definition_id) or not operational or not boundary or _reach(world,record,lat,lon)>REACH_M:return _fail("Complete, operational local storage and settled calendar required.")
	var id:String=record.id
	var rows:Dictionary=active.get(id,{})
	if raw.get("action")=="cache_deposit":
		if not raw.get("resource_id") is String or not _eligible(stock,raw.resource_id,definition_id) or not _whole(raw.get("units"),1,lot_limit_for(definition_id)) or not _whole(raw.get("serial"),1,MAX_SERIAL) or int(raw.serial)!=serial+1:return _fail("Invalid, stale or unsupported deposit; refresh the cache.")
		var units:=int(raw.units)
		if used_free(rows,definition_id)<units:return _fail("Storage capacity exceeded.")
		if rows.size()>=MAX_ACTIVE_LOTS_PER_SITE:return _fail("Storage lot limit reached; retrieve or consolidate a lot.")
		var key:=_key(id,serial+1)
		var req:Dictionary={raw.resource_id:units}
		if not stock.reserve_inputs(req,key):return _fail(stock.last_error)
		# Exactly one ledger mutation; only derived projection changes afterward.
		rows[key]={"resource":raw.resource_id,"units":units}
		active[id]=rows;serial+=1
		return {"ok":true,"reason":"Stored %d units locally."%units,"units":units,"receipt":key}
	if raw.get("action")=="cache_retrieve":
		if not raw.get("lot_id") is String or not rows.has(raw.lot_id):return _fail("Storage lot is absent or already retrieved.")
		var lot:Dictionary=rows[raw.lot_id]
		# Release exact original lot. No partial transfer, no second receipt.
		if not stock.release_reservation(raw.lot_id):return _fail(stock.last_error)
		rows.erase(raw.lot_id)
		if rows.is_empty():active.erase(id)
		else:active[id]=rows
		return {"ok":true,"reason":"Retrieved %d units into available stock."%int(lot.units),"units":lot.units}
	return _fail("Unknown storage action.")
func used_free(rows:Dictionary,definition_id:String=TYPE_ID)->int:return capacity_for(definition_id)-_units(rows)
func restore(stock,records:Dictionary,day:int,offset:int)->bool:
	# Restore only from validated production receipts. Reject orphan, malformed,
	# consumed, duplicate serial, unknown type, impossible time and overfull lots.
	var candidate:Dictionary={};var sequence:Dictionary={}
	var ids:Array=stock.validation_reservation_ids() if stock.has_method("validation_reservation_ids") else []
	for key in ids:
		if not str(key).begins_with(PREFIX):continue
		var parts:=str(key).split(":")
		if parts.size()!=3 or not parts[2].is_valid_int():return false
		var n:=int(parts[2]);var id:String=parts[1]
		if n<1 or n>MAX_SERIAL or _key(id,n)!=key or sequence.has(n) or not records.has(id):return false
		var record:Dictionary=records[id]
		if not supports(str(record.definition_id)) or record.status not in ["complete","repairing"]:return false
		var receipt:Dictionary=stock.reservation(key)
		if receipt.get("status") not in ["reserved","released"] or receipt.requirements.size()!=1:return false
		var resource:String=receipt.requirements.keys()[0]
		var units=receipt.requirements[resource]
		if not _eligible(stock,resource,str(record.definition_id)) or not _whole(units,1,lot_limit_for(str(record.definition_id))):return false
		var hour:=int(receipt.hour)-offset
		var final_stage:Dictionary=stock.reservation("build:"+id+":stage:"+str(int(record.stage_index)-1))
		if final_stage.get("status")!="consumed" or int(receipt.hour)<int(final_stage.hour):return false
		if hour%24!=0 or hour/24<int(record.created_day)+1 or hour/24>day:return false
		sequence[n]=hour
		if receipt.status=="reserved":
			var rows:Dictionary=candidate.get(id,{})
			rows[key]={"resource":resource,"units":int(units)}
			if _units(rows)>capacity_for(str(record.definition_id)) or rows.size()>MAX_ACTIVE_LOTS_PER_SITE:return false
			candidate[id]=rows
	var previous:=-1
	for n in range(1,sequence.size()+1):
		if not sequence.has(n) or int(sequence[n])<previous:return false
		previous=int(sequence[n])
	active=candidate;serial=sequence.size()
	return true
