extends RefCounted
## Derived cache index over the SINGLE production reservation ledger.
## No independent stock counters serialized. Receipt release returns exact
## owned units, never grants a new external receipt. Each deposit is a lot.
const TYPE_ID:="BLD-000021"
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const HaulAssets=preload("res://game/scripts/city_haul_catalog.gd")
const StarterMarket=preload("res://game/scripts/city_starter_market.gd")
const PREFIX:="cache:"
const CAPACITY:=25
const REACH_M:=160.0
const MAX_LOT:=10
const MAX_SERIAL:=100000
const MAX_CHOICES:=30
const MAX_FILTER_ITEMS:=8
const MAX_FILTER_SITES:=1024
const FILTER_POLICY:="exact-incoming-allowlist-v1"
## Storage in abstract units, not kilograms. Preserve original basket limits.
const TYPE_CAPACITY:={"BLD-000021":25,"BLD-000023":200,"BLD-000024":500,"BLD-000027":3000,"BLD-000030":5000}
const TYPE_LOT:={"BLD-000021":10,"BLD-000023":50,"BLD-000024":100,"BLD-000027":250,"BLD-000030":500}
const TYPE_LABEL:={"BLD-000021":"Raised basket cache","BLD-000023":"Clay jar storehouse","BLD-000024":"Raised timber granary","BLD-000027":"Community granary","BLD-000030":"Early trade warehouse"}
const MAX_ACTIVE_LOTS_PER_SITE:=64
# The opening crates are finite separate compartments attached to one
# designated, paid starter yard. Ordinary dry yards retain their exact
# historic capacity, admissible materials and transport behavior.
const STARTER_PROVISIONS:=["hazelnut","rainwater"]
const STARTER_PROVISION_CAPACITY:=1800
static func starter_bins(definition_id:String,record:Dictionary)->bool:
	return Plots.is_storage_yard(definition_id) and record.get("starter_provision_bins",false)==true
static func _dry_capacity(definition_id:String,record:Dictionary)->int:
	return Plots.storage_capacity(int(record.get("plot_width",0)),int(record.get("plot_depth",0))) if starter_bins(definition_id,record) else capacity_for(definition_id,record)
static func _dry_units(rows:Dictionary,definition_id:String,record:Dictionary)->int:
	var total:=0
	for lot in rows.values():
		if not starter_bins(definition_id,record) or lot.resource not in STARTER_PROVISIONS:total+=int(lot.units)
	return total
static func resource_free(rows:Dictionary,definition_id:String,record:Dictionary,resource:String)->int:
	if starter_bins(definition_id,record) and resource in STARTER_PROVISIONS:
		var total:=0
		for lot in rows.values():
			if lot.resource==resource:total+=int(lot.units)
		return STARTER_PROVISION_CAPACITY-total
	return _dry_capacity(definition_id,record)-_dry_units(rows,definition_id,record)
static func _compartments_valid(rows:Dictionary,definition_id:String,record:Dictionary)->bool:
	if _dry_units(rows,definition_id,record)>_dry_capacity(definition_id,record):return false
	if starter_bins(definition_id,record):
		for resource in STARTER_PROVISIONS:
			if resource_free(rows,definition_id,record,resource)<0:return false
	return true
const STORAGE_WAREHOUSE_CATEGORIES:=["Stone and earth","River & floodplain","Soils and sediments","Ores","Minerals","Mineral-specific extraction products","Stone-specific construction products","Construction products","Refined metals","Textile products","Fiber crops","Gemstones","Named geological resources"]
# Exact weather-tolerant construction stock only. Ownership and acquisition
# are still checked by the existing custody reservation, not granted here.
# No broad construction/metal category: mixtures, powders, caustic/labile
# industrial ingredients, finished medical stock, food, fuel liquids and
# lead/titanium sponge are not suitable loose outdoor stock.
const OPEN_YARD_DURABLE:=[
	"oak_plank","pine_plank","timber_beam","plywood","oak_veneer","pine_veneer","birch_veneer","cedar_veneer","teak_veneer",
	"bamboo_strip_stock","bamboo_panel_stock","willow_strip_stock","willow_panel_stock","sorted_cork_bark","seasoned_cork_bark","cork_sheet_stock","cork_panel_stock",
	"fired_brick","roof_tile","ceramic_pipe","cut_limestone_block","marble_slab","glass_pane","float_glass","reinforced_concrete_beam",
	"steel_rebar","structural_steel_beam","stoneware_brick_stock","stoneware_tile_stock","porcelain_brick_stock","porcelain_tile_stock",
	"refractory_brick_stock","refractory_tile_stock","lime_stabilized_brick_stock","lime_stabilized_tile_stock",
	"concrete_brick_stock","concrete_tile_stock","concrete_pipe_stock","recycled_concrete_component_stock",
	"refined_copper","copper_ingot","tin_ingot","bronze_ingot","cast_bronze","wrought_iron","pig_iron","carbon_steel","cast_iron",
	"stainless_steel","tool_steel","aluminum_ingot","zinc_ingot","nickel_ingot","brass_ingot"]
const DRY_CARGO_KEYS:=["dry_firewood","peat_block","dried_dung_fuel","lignite","bituminous_coal","anthracite","oil_shale","coconut_husk","coconut_coir","bamboo_culm","rattan_cane","cork_bark","common_reed","papyrus_stalk","bulrush_stem","sedge_fiber","willow_withy"]
const DRY_GRAIN_KEYS:=["amaranth_grain_seed","buckwheat_seed","quinoa_seed","wild_rice_aquatic_grain"]
const DRY_FOOD_KEYS:=["dried_fish","smoked_meat","dried_fruit","wheat_flour","barley_flour","milk_powder","refined_sugar","corn_starch","pasta","roasted_coffee","camp_dried_wild_forage"]
static func supports(definition_id:String)->bool:return (SeedBank.enabled() and SeedBank.has(definition_id)) or (Reserve.enabled() and Reserve.has(definition_id)) or (Grain.enabled() and Grain.has(definition_id)) or definition_id==Stores.CELLAR or Stores.aux_has(definition_id) or StarterMarket.has(definition_id) or Plots.is_storage_yard(definition_id) or TYPE_CAPACITY.has(definition_id) or CivicVariants.is_storage(definition_id) or SpecialStorage.has(definition_id) or HaulAssets.has(definition_id)
static func capacity_for(definition_id:String,record:Dictionary={})->int:
	if Grain.has(definition_id):return Grain.CAPACITY if Grain.enabled() else 0
	if Reserve.has(definition_id):return Reserve.CAPACITY if Reserve.enabled() else 0
	if SeedBank.has(definition_id):return SeedBank.CAPACITY if SeedBank.enabled() else 0
	if StarterMarket.has(definition_id):return StarterMarket.CAPACITY
	if definition_id==Stores.CELLAR:return Stores.CELLAR_CAPACITY
	if Stores.aux_has(definition_id):return Stores.aux_capacity(definition_id)
	if Plots.is_storage_yard(definition_id):return Plots.storage_capacity(int(record.get("plot_width",0)),int(record.get("plot_depth",0)))+(2*STARTER_PROVISION_CAPACITY if starter_bins(definition_id,record) else 0)
	return int(TYPE_CAPACITY.get(definition_id,0)) if TYPE_CAPACITY.has(definition_id) else SpecialStorage.capacity(definition_id) if SpecialStorage.has(definition_id) else HaulAssets.capacity(definition_id) if HaulAssets.has(definition_id) else CivicVariants.storage_capacity(definition_id)
static func lot_limit_for(definition_id:String,record:Dictionary={})->int:
	if Grain.has(definition_id):return Grain.LOT if Grain.enabled() else 0
	if Reserve.has(definition_id):return Reserve.LOT if Reserve.enabled() else 0
	if SeedBank.has(definition_id):return SeedBank.LOT if SeedBank.enabled() else 0
	if StarterMarket.has(definition_id):return StarterMarket.LOT
	if definition_id==Stores.CELLAR:return Stores.CELLAR_LOT
	if Stores.aux_has(definition_id):return Stores.aux_lot(definition_id)
	if Plots.is_storage_yard(definition_id):return mini(1000,Plots.storage_capacity(int(record.get("plot_width",0)),int(record.get("plot_depth",0))))
	return int(TYPE_LOT.get(definition_id,0)) if TYPE_LOT.has(definition_id) else SpecialStorage.lot_limit(definition_id) if SpecialStorage.has(definition_id) else HaulAssets.lot_limit(definition_id) if HaulAssets.has(definition_id) else CivicVariants.storage_lot(definition_id)
static func label_for(definition_id:String)->String:
	if Grain.has(definition_id):return "Modern Grain Elevator" if Grain.enabled() else ""
	if Reserve.has(definition_id):return "Manual provisions reserve depot" if Reserve.enabled() else ""
	if SeedBank.has(definition_id):return "Modern vegetable seed bank" if SeedBank.enabled() else ""
	if StarterMarket.has(definition_id):return "Starter Market"
	if definition_id==Stores.CELLAR:return "Root Cellar"
	if Stores.aux_has(definition_id):return Stores.aux_label(definition_id)
	if Plots.is_storage_yard(definition_id):return "Open dry storage yard"
	return str(TYPE_LABEL.get(definition_id,"")) if TYPE_LABEL.has(definition_id) else SpecialStorage.storage_label(definition_id) if SpecialStorage.has(definition_id) else str(HaulAssets.definition(definition_id).name) if HaulAssets.has(definition_id) else CivicVariants.storage_label(definition_id)
static func _grain(resource:Dictionary,id:String)->bool:
	return resource.get("category") in ["Grains and crops","Legumes","Nuts and seeds"] or id in DRY_GRAIN_KEYS or (resource.get("category")=="Crop-specific resources" and (id.ends_with("_grain") or id.ends_with("_flour") or id.ends_with("_bran") or id.ends_with("_seed")))
const EXPLICIT_COMPACT=["oak_branch","willow_branch","willow_twig","river_pebble","common_reed_fiber","common_reed_culm","oak_leaf","flint","river_flint_nodule","dry_firewood","camp_dried_wild_forage","reed_cordage"]
var serial:=0
var active:Dictionary={}
# A policy on NEW incoming stock, not a second inventory ledger. Existing
# stored lots and queued/dispatched cargo retain their original rights.
var _filters:Dictionary={}
func filter_allows_incoming(site:String,resource:String)->bool:
	return not _filters.has(site) or resource in _filters[site]
func _valid_filter(stock,definition_id:String,values:Variant)->bool:
	if not values is Array or values.size()>MAX_FILTER_ITEMS:return false
	var seen:Dictionary={}
	for value in values:
		if not value is String or value.is_empty() or value.length()>160 or seen.has(value) or not _eligible(stock,value,definition_id):return false
		seen[value]=true
	return true
func filter_snapshot()->Dictionary:
	return {} if _filters.is_empty() else {"policy":FILTER_POLICY,"entries":_filters.duplicate(true)}
func restore_filters(stock,records:Dictionary,data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if data.size()!=2 or data.get("policy")!=FILTER_POLICY or not data.get("entries") is Dictionary or data.entries.is_empty() or data.entries.size()>MAX_FILTER_SITES:return false
	var candidate:Dictionary={}
	for site in data.entries:
		if not site is String or not records.has(site):return false
		var record:Dictionary=records[site]
		var values:Variant=data.entries[site]
		if record.status not in ["complete","repairing"] or not supports(str(record.definition_id)) or not _valid_filter(stock,str(record.definition_id),values) or values.is_empty():return false
		var sorted:Array=values.duplicate()
		sorted.sort()
		if sorted!=values:return false
		candidate[site]=sorted
	_filters=candidate
	return true

# Derived from the haul authority. Never serialized separately from jobs.
var _haul_locks:Dictionary={} # cache lot -> queued job token
var _haul_incoming:Dictionary={} # storage instance -> job token: units
func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _whole(v:Variant,minimum:int,maximum:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floorf(float(v))==float(v) and v>=minimum and v<=maximum
func _eligible(stock,id:String,definition_id:String=TYPE_ID)->bool:
	var resource:Dictionary=stock.resource(id)
	if resource.is_empty() or not supports(definition_id):return false
	if Grain.has(definition_id):return Grain.enabled() and Grain.allows(id)
	if Reserve.has(definition_id):return Reserve.enabled() and Reserve.eligible(stock,id)
	if SeedBank.has(definition_id):return SeedBank.eligible(stock,id)
	if definition_id==Stores.CELLAR:return Stores.cellar_allows(id)
	if Stores.aux_has(definition_id):return Stores.aux_allows(definition_id,id)
	if StarterMarket.has(definition_id):return StarterMarket.eligible(stock,id)
	# These exact existing food/feed lots have a tested local-loading
	# route to specialist owned stores. Not an expansion of regional
	# freight, a preservation claim, or any automatic stock source.
	if definition_id==HaulAssets.LOADING and id in Stores.ExpandedStores.FOOD_LOADING_RESOURCES:return true
	if definition_id==HaulAssets.LOADING and id in Stores.CoastalDepot.Coast.RESOURCES:return true
	if definition_id==HaulAssets.LOADING and id in Stores.Sorting.LOADING_RESOURCES:return true
	if Plots.is_storage_yard(definition_id):return id in OPEN_YARD_DURABLE or (resource.get("era")=="Stone Age" and id in ["oak_branch","oak_log","willow_branch","willow_twig","dry_firewood","common_reed_fiber","common_reed_culm","cobble","river_pebble","flint","river_flint_nodule","basalt","river_gravel","river_sand","obsidian"])
	if SpecialStorage.has(definition_id):return SpecialStorage.storage_allows(definition_id,id)
	if CivicVariants.is_storage(definition_id):
		if CivicVariants.tier(definition_id)=="dry-food":return _grain(resource,id) or id in DRY_FOOD_KEYS
		return CivicVariants.storage_allows(definition_id,id)
	if definition_id==TYPE_ID:return resource.get("era")=="Stone Age" and (resource.get("category")=="Nuts and seeds" or id in EXPLICIT_COMPACT)
	if definition_id in ["BLD-000024","BLD-000027"]:return _grain(resource,id)
	if definition_id=="BLD-000023":return _grain(resource,id) or id in DRY_FOOD_KEYS or id in EXPLICIT_COMPACT
	return _grain(resource,id) or id in DRY_FOOD_KEYS or id in EXPLICIT_COMPACT or id in DRY_CARGO_KEYS or resource.get("category") in STORAGE_WAREHOUSE_CATEGORIES or (resource.get("category") in ["Tree products","Wild tree products"] and (id.ends_with("_log") or id.ends_with("_wood") or id.ends_with("_branch") or id.ends_with("_bark") or id.ends_with("_rod") or id.ends_with("_rods") or id.ends_with("_twigs") or id.ends_with("_strips") or id.ends_with("_sheets")))
func _eligible_record(stock,id:String,record:Dictionary)->bool:
	var definition_id:String=str(record.get("definition_id",""))
	if starter_bins(definition_id,record) and id in STARTER_PROVISIONS+["oak_leaf"]:return not stock.resource(id).is_empty()
	return _eligible(stock,id,definition_id)

func _key(id:String,n:int)->String:return PREFIX+id+":"+str(n)
func _units(rows:Dictionary)->int:
	var total:=0
	for lot in rows.values():total+=int(lot.units)
	return total
func summary(id:String,definition_id:String=TYPE_ID,record:Dictionary={})->Dictionary:
	var rows:Dictionary=active.get(id,{})
	return {"used":_units(rows),"capacity":capacity_for(definition_id,record),"lots":rows.size(),"incoming":_incoming_units(id)}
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
		lots.append({"id":id,"resource":lot.resource,"units":lot.units,"name":stock.resource(lot.resource).get("name",lot.resource),"haul_locked":_haul_locks.has(id),"can_retrieve":not _haul_locks.has(id) and reason.is_empty() and stock.available(lot.resource)<=stock.MAX_STOCK-int(lot.units)})
	var choices:Array[Dictionary]=[]
	var filter_choices:Array[Dictionary]=[]
	var allowlist:Array=_filters.get(str(record.id),[])
	var owned:Dictionary=stock.inventory_snapshot() if reason.is_empty() else {}
	var capacity:=capacity_for(definition_id,record)
	var lot_limit:=lot_limit_for(definition_id,record)
	var incoming:=_incoming_units(str(record.id))
	if reason.is_empty() and used+incoming<capacity and serial+_haul_tokens()<MAX_SERIAL and rows.size()+_incoming_count(str(record.id))<MAX_ACTIVE_LOTS_PER_SITE:
		# Bounded current compact resource types; no historical receipt scan.
		var keys:=owned.keys();keys.sort()
		for id in keys:
			if not _eligible_record(stock,str(id),record) or not filter_allows_incoming(str(record.id),str(id)):continue
			var free:=resource_free(rows,definition_id,record,str(id))-(0 if starter_bins(definition_id,record) and id in STARTER_PROVISIONS else incoming)
			if free<=0:continue
			choices.append({"id":id,"name":stock.resource(id).get("name",id),"available":int(owned[id]),"max_units":mini(lot_limit,mini(free,int(owned[id])))})
			if choices.size()>=MAX_CHOICES:break
	# Include configured resources and bounded held/current owned choices,
	# even when the store has no capacity for further deposits.
	var filter_keys:Dictionary={}
	for id in allowlist:filter_keys[id]=true
	for lot in lots:
		if filter_keys.size()>=MAX_CHOICES:break
		filter_keys[lot.resource]=true
	var owned_keys:Array=owned.keys()
	owned_keys.sort()
	for id in owned_keys:
		if filter_keys.size()>=MAX_CHOICES:break
		if _eligible(stock,str(id),definition_id):filter_keys[id]=true
	var filter_ids:Array=filter_keys.keys()
	filter_ids.sort()
	for id in filter_ids:
		filter_choices.append({"id":id,"name":stock.resource(id).get("name",id)})
	return {"filter":allowlist.duplicate(),"filter_choices":filter_choices,"kind":"basket_cache" if definition_id==TYPE_ID else "local_storage","storage_name":label_for(definition_id),"definition_id":definition_id,"id":record.id,"used":used,"incoming":incoming,"capacity":capacity,"lot_limit":lot_limit,"distance_m":distance,"ready":reason.is_empty(),"reason":reason,"next_serial":serial+1,"choices":choices,"lots":lots}
func transfer(world,stock,record:Dictionary,operational:bool,boundary:bool,raw:Dictionary,lat:float,lon:float)->Dictionary:
	var definition_id:=str(record.get("definition_id",""))
	if not supports(definition_id) or not operational or not boundary or _reach(world,record,lat,lon)>REACH_M:return _fail("Complete, operational local storage and settled calendar required.")
	var id:String=record.id
	var rows:Dictionary=active.get(id,{})
	if raw.get("action")=="cache_filter":
		var values:Variant=raw.get("allowlist")
		if not _valid_filter(stock,definition_id,values):return _fail("Select up to eight distinct eligible resource types.")
		if values.is_empty():_filters.erase(id)
		else:
			if not _filters.has(id) and _filters.size()>=MAX_FILTER_SITES:return _fail("Storage filter site limit reached.")
			var sorted:Array=values.duplicate();sorted.sort();_filters[id]=sorted
		return {"ok":true,"reason":"Incoming storage filter updated. Existing stored and committed cargo is unchanged."}
	if raw.get("action")=="cache_deposit":
		if not raw.get("resource_id") is String or not _eligible_record(stock,raw.resource_id,record) or not _whole(raw.get("units"),1,lot_limit_for(definition_id,record)) or not _whole(raw.get("serial"),1,MAX_SERIAL) or int(raw.serial)!=serial+1:return _fail("Invalid, stale or unsupported deposit; refresh the cache.")
		if not filter_allows_incoming(id,raw.resource_id):return _fail("Incoming storage filter rejects this resource.")
		var units:=int(raw.units)
		if resource_free(rows,definition_id,record,str(raw.resource_id))-(0 if starter_bins(definition_id,record) and raw.resource_id in STARTER_PROVISIONS else _incoming_units(id))<units or serial+_haul_tokens()>=MAX_SERIAL:return _fail("Storage capacity or reserved cargo slot exceeded.")
		if rows.size()+_incoming_count(id)>=MAX_ACTIVE_LOTS_PER_SITE:return _fail("Storage lot limit reached; retrieve or consolidate a lot.")
		var key:=_key(id,serial+1)
		var req:Dictionary={raw.resource_id:units}
		if not stock.reserve_inputs(req,key):return _fail(stock.last_error)
		# Exactly one ledger mutation; only derived projection changes afterward.
		rows[key]={"resource":raw.resource_id,"units":units}
		active[id]=rows;serial+=1
		return {"ok":true,"reason":"Stored %d units locally."%units,"units":units,"receipt":key}
	if raw.get("action")=="cache_retrieve":
		if not raw.get("lot_id") is String or not rows.has(raw.lot_id) or _haul_locks.has(raw.lot_id):return _fail("Storage lot is absent, already retrieved or locked for hauling.")
		var lot:Dictionary=rows[raw.lot_id]
		# Release exact original lot. No partial transfer, no second receipt.
		if not stock.release_reservation(raw.lot_id):return _fail(stock.last_error)
		rows.erase(raw.lot_id)
		if rows.is_empty():active.erase(id)
		else:active[id]=rows
		return {"ok":true,"reason":"Retrieved %d units into available stock."%int(lot.units),"units":lot.units}
	return _fail("Unknown storage action.")
# Only the trusted daily market owner calls this exact whole-lot path.
# Ordinary manual retrieval remains unchanged and creates no typed marker.
func release_market_batch(stock,record:Dictionary,transfers:Dictionary)->bool:
	if not StarterMarket.has(str(record.get("definition_id",""))) or record.get("status")!="complete" or transfers.is_empty() or transfers.size()>30:return false
	var site:String=record.id
	var rows:Dictionary=active.get(site,{})
	for source in transfers:
		if not rows.has(source) or _haul_locks.has(source) or not StarterMarket.eligible(stock,str(rows[source].resource)):return false
	if not stock.release_market_lots(transfers):return false
	for source in transfers:rows.erase(source)
	if rows.is_empty():active.erase(site)
	else:active[site]=rows
	return true

# Construction owner validates operational local sites and source reach
# before this transfer. Actual cache reservations move atomically into a
# new exact stage-delivery receipt, never duplicate cache/available stock.
func commit_construction_delivery(stock,id:String,requirements:Dictionary,picks:Array)->bool:
	if picks.size()>64:return false
	var transfers:Dictionary={};var sites:Dictionary={}
	for pick in picks:
		var site:String=str(pick.site)
		var lot_id:String=str(pick.lot_id)
		if transfers.has(lot_id) or _haul_locks.has(lot_id) or not active.get(site,{}).has(lot_id):return false
		var lot:Dictionary=active[site][lot_id]
		if lot.resource!=pick.resource or int(pick.units)<=0 or int(pick.units)>int(lot.units):return false
		transfers[lot_id]=int(pick.units);sites[lot_id]=site
	if not stock.reserve_construction_delivery(id,requirements,transfers):return false
	for lot_id in sites:
		var site:String=sites[lot_id]
		active[site].erase(lot_id)
		if active[site].is_empty():active.erase(site)
	return true

func used_free(rows:Dictionary,definition_id:String=TYPE_ID,record:Dictionary={})->int:return capacity_for(definition_id,record)-_units(rows)
func restore(stock,records:Dictionary,day:int,offset:int)->bool:
	# Restore only from validated production receipts. Reject orphan, malformed,
	# consumed, duplicate serial, unknown type, impossible time and overfull lots.
	var candidate:Dictionary={};var sequence:Dictionary={}
	# The cache validator still examines every own receipt, but no longer
	# allocates a key array spanning unrelated citizen/production journals.
	var ids:Array=stock.validation_reservation_ids_matching(PREFIX) if stock.has_method("validation_reservation_ids_matching") else (stock.validation_reservation_ids() if stock.has_method("validation_reservation_ids") else [])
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
		if not _eligible_record(stock,resource,record) or not _whole(units,1,lot_limit_for(str(record.definition_id),record)):return false
		var hour:=int(receipt.hour)-offset
		var final_stage:Dictionary=stock.reservation("build:"+id+":stage:"+str(int(record.stage_index)-1))
		if final_stage.get("status")!="consumed" or int(receipt.hour)<int(final_stage.hour):return false
		if hour%24!=0 or hour/24<int(record.created_day)+1 or hour/24>day:return false
		sequence[n]=hour
		if receipt.status=="reserved":
			var rows:Dictionary=candidate.get(id,{})
			rows[key]={"resource":resource,"units":int(units)}
			if not _compartments_valid(rows,str(record.definition_id),record) or rows.size()>MAX_ACTIVE_LOTS_PER_SITE:return false
			candidate[id]=rows
	var previous:=-1
	for n in range(1,sequence.size()+1):
		if not sequence.has(n) or int(sequence[n])<previous:return false
		previous=int(sequence[n])
	active=candidate;serial=sequence.size()
	return true

# Exact internal cargo hooks; the calling trusted haul service validates
# geographic reach, real endpoints, vehicle state, actual named work and day.
func _incoming_units(site:String)->int:
	var units:=0
	for value in _haul_incoming.get(site,{}).values():units+=int(value)
	return units
func _incoming_count(site:String)->int:return _haul_incoming.get(site,{}).size()
func _haul_tokens()->int:
	var tokens:Dictionary={}
	for claims in _haul_incoming.values():
		for token in claims:tokens[token]=true
	return tokens.size()
func _claim(site:String,token:String,units:int)->void:
	var claims:Dictionary=_haul_incoming.get(site,{})
	claims[token]=units;_haul_incoming[site]=claims
func _release_claim(site:String,token:String)->void:
	if not _haul_incoming.has(site):return
	_haul_incoming[site].erase(token)
	if _haul_incoming[site].is_empty():_haul_incoming.erase(site)
func _claimed(site:String,token:String,units:int)->bool:
	return int(_haul_incoming.get(site,{}).get(token,-1))==units

# Real source lots only; exclude every already committed outbound lot.
# Return capacity and cargo in transit are not usable stored stock.
func haul_unlocked_units(site:String,resource:String)->int:
	var total:=0
	for id in active.get(site,{}):
		var lot:Dictionary=active[site][id]
		if lot.resource==resource and not _haul_locks.has(id):total+=int(lot.units)
	return total

## Only these specific existing storage sites join local cargo. Depot
## assembly and interregional freight remain the original depot-only scope.
const LOCAL_HAUL_ADDITIONS:=[Plots.STORAGE_YARD,StarterMarket.ID,Stores.ID,Stores.AUX_HAUL]+Stores.MineralHaul.IDS+Stores.ExpandedStores.IDS+Stores.MedicalSupply.IDS+Stores.CoastalDepot.IDS+Stores.Sorting.IDS
static func haul_endpoint_supported(definition_id:String)->bool:
	return HaulAssets.has(definition_id) or definition_id in LOCAL_HAUL_ADDITIONS
static func haul_source_resource_allowed(definition_id:String,resource:String)->bool:
	# The starter market must retain provisions and water for its actual
	# ration distribution service. Only non-ration materials may be moved out.
	return haul_endpoint_supported(definition_id) and (not StarterMarket.has(definition_id) or resource in StarterMarket.MATERIALS)
static func haul_automatic_source_allowed(definition_id:String)->bool:
	return haul_endpoint_supported(definition_id) and not StarterMarket.has(definition_id)
func haul_accepts_resource(stock,definition_id:String,resource:String,as_source:bool=false)->bool:
	return haul_endpoint_supported(definition_id) and _eligible(stock,resource,definition_id) and (not as_source or haul_source_resource_allowed(definition_id,resource))

func haul_available_lots(site:String,resource:String)->Array:
	var rows:Dictionary=active.get(site,{})
	var ids:Array=rows.keys();ids.sort()
	var result:Array=[]
	for id in ids:
		if rows[id].resource==resource and not _haul_locks.has(id):
			result.append({"id":id,"units":int(rows[id].units)})
	return result

func haul_lot(site:String,lot_id:String)->Dictionary:
	if _haul_locks.has(lot_id):return {}
	return active.get(site,{}).get(lot_id,{}).duplicate(true)

func haul_destination_available(stock,site:String,definition_id:String,resource:String,units:int,record:Dictionary={})->bool:
	var rows:Dictionary=active.get(site,{})
	return haul_endpoint_supported(definition_id) and units>0 and units<=lot_limit_for(definition_id,record) and _eligible(stock,resource,definition_id) and filter_allows_incoming(site,resource) and serial+_haul_tokens()<MAX_SERIAL and resource_free(rows,definition_id,record,resource)>=_incoming_units(site)+units and rows.size()+_incoming_count(site)<MAX_ACTIVE_LOTS_PER_SITE

func prepare_haul(stock,source:String,lot_id:String,destination:String,destination_type:String,token:String,destination_record:Dictionary={})->bool:
	if source==destination:return false
	var lot:=haul_lot(source,lot_id)
	if lot.is_empty() or not haul_destination_available(stock,destination,destination_type,str(lot.resource),int(lot.units),destination_record):return false
	# Source reservation is retained while queued; a player cannot retrieve it.
	_haul_locks[lot_id]=token;_claim(destination,token,int(lot.units));return true

func cancel_queued_haul(lot_id:String,destination:String,token:String)->bool:
	if _haul_locks.get(lot_id)!=token or not _haul_incoming.get(destination,{}).has(token):return false
	_haul_locks.erase(lot_id);_release_claim(destination,token);return true

func dispatch_haul(stock,source:String,source_type:String,lot_id:String,token:String,receipt:String)->bool:
	var rows:Dictionary=active.get(source,{})
	if not haul_endpoint_supported(source_type) or not rows.has(lot_id) or _haul_locks.get(lot_id)!=token or not haul_accepts_resource(stock,source_type,str(rows[lot_id].resource),true):return false
	var lot:Dictionary=rows[lot_id];var units:int=int(lot.units)
	# Replace the original source occupancy with an equal return reservation.
	# This synchronous atomic ledger operation leaves available stock unchanged.
	if not stock.relocate_local_cargo(lot_id,receipt):return false
	rows.erase(lot_id);_haul_locks.erase(lot_id)
	if rows.is_empty():active.erase(source)
	else:active[source]=rows
	_claim(source,token,units)
	return true

func finish_haul(stock,receipt:String,endpoint:String,endpoint_type:String,token:String,resource:String,units:int,source:String,destination:String,endpoint_record:Dictionary={})->String:
	var result:=_finish_cargo(stock,receipt,endpoint,endpoint_type,token,resource,units,source,destination,false,0,"",endpoint_record)
	return str(result.get("receipt","")) if result.get("ok",false) else ""

func finish_regional_haul(stock,receipt:String,endpoint:String,endpoint_type:String,token:String,resource:String,units:int,source:String,destination:String,lost:int,loss_receipt:String,endpoint_record:Dictionary={})->Dictionary:
	return _finish_cargo(stock,receipt,endpoint,endpoint_type,token,resource,units,source,destination,true,lost,loss_receipt,endpoint_record)

func _finish_cargo(stock,receipt:String,endpoint:String,endpoint_type:String,token:String,resource:String,units:int,source:String,destination:String,regional:bool,lost:int,loss_receipt:String,record:Dictionary)->Dictionary:
	if not _claimed(source,token,units) or not _claimed(destination,token,units) or endpoint not in [source,destination] or not haul_endpoint_supported(endpoint_type) or (regional and not HaulAssets.has(endpoint_type)) or not _eligible(stock,resource,endpoint_type) or units>lot_limit_for(endpoint_type,record) or serial>=MAX_SERIAL or lost<0 or lost>units or (not regional and lost!=0):return {}
	var requirements:Dictionary={resource:units}
	var old:Dictionary=stock.reservation(receipt)
	if old.get("status")!="reserved" or old.get("requirements")!=requirements:return {}
	var rows:Dictionary=active.get(endpoint,{})
	if _dry_units(rows,endpoint_type,record)+_incoming_units(endpoint)>_dry_capacity(endpoint_type,record) or rows.size()+_incoming_count(endpoint)>MAX_ACTIVE_LOTS_PER_SITE:return {}
	var delivered:=units-lost
	var key:=_key(endpoint,serial+1) if delivered>0 else ""
	if regional:
		if not stock.settle_regional_cargo(receipt,key,loss_receipt,lost):return {}
	elif not stock.relocate_local_cargo(receipt,key):return {}
	if delivered>0:
		rows[key]={"resource":resource,"units":delivered};active[endpoint]=rows;serial+=1
	_release_claim(source,token);_release_claim(destination,token)
	return {"ok":true,"receipt":key,"delivered":delivered,"lost":lost}

func restore_haul_claims(stock,claims:Array,records:Dictionary={})->bool:
	# Validate all expected locks and incoming capacities against ledger-derived
	# active lots before publishing the derived state.
	var locks:Dictionary={};var incoming:Dictionary={};var types:Dictionary={};var tokens:Dictionary={}
	for row in claims:
		if not row is Dictionary or tokens.has(row.get("token")) or not haul_endpoint_supported(str(row.get("source_type",""))) or not haul_endpoint_supported(str(row.get("destination_type",""))) or row.source==row.destination or not row.get("dispatched") is bool or not _whole(row.get("units"),1,24):return false
		var token:String=row.token;var units:int=int(row.units);tokens[token]=true
		var source_record:Dictionary=records.get(row.source,{})
		var dest_record:Dictionary=records.get(row.destination,{})
		if str(row.source_type) in LOCAL_HAUL_ADDITIONS and source_record.get("definition_id")!=row.source_type:return false
		if str(row.destination_type) in LOCAL_HAUL_ADDITIONS and dest_record.get("definition_id")!=row.destination_type:return false
		if not haul_accepts_resource(stock,str(row.source_type),str(row.resource),true) or not haul_accepts_resource(stock,str(row.destination_type),str(row.resource)) or units>lot_limit_for(str(row.source_type),source_record) or units>lot_limit_for(str(row.destination_type),dest_record):return false
		if not row.dispatched:
			var lot:Dictionary=active.get(row.source,{}).get(row.lot,{})
			if locks.has(row.lot) or lot.get("resource")!=row.resource or int(lot.get("units",-1))!=units:return false
			locks[row.lot]=token
		else:
			if active.get(row.source,{}).has(row.lot):return false
			var source_claims:Dictionary=incoming.get(row.source,{});source_claims[token]=units;incoming[row.source]=source_claims;types[row.source]=row.source_type
		var destination_claims:Dictionary=incoming.get(row.destination,{});destination_claims[token]=units;incoming[row.destination]=destination_claims;types[row.destination]=row.destination_type
	if serial+tokens.size()>MAX_SERIAL:return false
	for site in incoming:
		var rows:Dictionary=active.get(site,{});var used:=_dry_units(rows,str(types[site]),records.get(site,{}))
		for amount in incoming[site].values():used+=int(amount)
		if used>_dry_capacity(str(types[site]),records.get(site,{})) or rows.size()+incoming[site].size()>MAX_ACTIVE_LOTS_PER_SITE:return false
	_haul_locks=locks;_haul_incoming=incoming;return true
