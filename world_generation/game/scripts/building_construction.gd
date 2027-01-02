class_name OriginFallConstruction
extends RefCounted
## Replaceable local construction authority. No Node, rendering, network or NPC simulation.
## Quantities are canonical abstract stock units; labor by explicitly allocated player crew.
const SCHEMA := 1 # catalog and command schema
const SAVE_SCHEMA := 3 # cardinal orientation, exact signed decimal seed
const MATERIAL_PLAN_SAVE_SCHEMA := 4 # only used if an explicit alternative exists
const TILE_SAVE_SCHEMA:=5
const UPGRADE_SAVE_SCHEMA:=6
const Upgrades=preload("res://game/scripts/city_construction_upgrades.gd")
const Training=preload("res://game/scripts/city_training_buildings.gd")
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const CARDINAL_ORIENTATIONS := [0,90,180,270]
# Only individually reviewed, authored housing upgrades. No arbitrary ID morphs.
const DENSITY_PAIRS:={
	"BLD-000952":"BLD-000015", # Desert Household Shelter -> Courtyard Mudbrick
	"BLD-000957":"BLD-001307", # Plains Shelter -> Semi-Arid Steppe Courtyard
	"BLD-000951":"BLD-000015", # Forest Household Shelter -> Courtyard Mudbrick
	"BLD-001563":"BLD-001357", # Alpine emergency shelter -> Alpine Stone Cottage
	"BLD-001568":"BLD-001371", # Subarctic emergency shelter -> Snow-Shedding Lodge
	"BLD-001562":"BLD-001379", # Inland tundra emergency shelter -> Windy Pass Lodge
}
const MAX_INSTANCES := 1024
const SphereWorld=preload("res://planet_world.gd")
const BasketStorage=preload("res://game/scripts/local_basket_storage.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const RecipeVariants=preload("res://game/scripts/city_recipe_variants.gd")
const RawWaterCatalog=preload("res://game/scripts/city_raw_water_catalog.gd")
const OilExtras=preload("res://game/scripts/city_oil_fixture_extras.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const HygieneCatalog=preload("res://game/scripts/city_hygiene_catalog.gd")
const WastewaterAuthority=preload("res://game/scripts/city_sewer_network.gd")
const WASTEWATER_ENDPOINT_IDS=[HygieneCatalog.BATH,"PBL-000179","PBL-000180"]
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const SurfaceCatalog=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const MetalWorks=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const V1PaidAliases=preload("res://game/scripts/city_v1_paid_alias_catalog.gd")
const StarterMarket=preload("res://game/scripts/city_starter_market.gd")
const SnackCatalog=preload("res://game/scripts/city_snack_market_catalog.gd")
const Power=preload("res://game/scripts/city_commissioned_power.gd")
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
const PaidMetallurgy=preload("res://game/scripts/city_paid_metallurgy.gd")
const PaidKiln=preload("res://game/scripts/city_paid_kiln.gd")
const Winnowing=preload("res://game/scripts/city_winnowing_yard.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const LocalMerchant=preload("res://game/scripts/city_local_merchant_variants.gd")
const StorageBuildings=preload("res://game/scripts/city_storage_catalog.gd")
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const LooseGeometry=preload("res://game/scripts/loose_sources.gd")
const MaterialPlans=preload("res://game/scripts/construction_material_plans.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const Portable=preload("res://game/scripts/city_portable_relocation.gd")
const MasonryCatalog=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const VisualVariants=preload("res://game/scripts/v1_variant_catalog.gd")
# Cartesian sphere buckets: maximum site half-diagonal 1415m + canopy 128m
# < 4096m cell, so a 27-cell query is conservative across poles/date line.
const OCCUPATION_CELL_M := 4096.0
const MAX_OCCUPATION_RADIUS_M := 128.0
const MAX_VIEW_RADIUS_M:=2000.0
const MAX_VIEW_ROWS:=48
var _occupied_cells:Dictionary={}
# Derived single camera-center query cache: at most 48 ID/distance pairs.
# No authoritative row data; invalidated whenever occupation membership or
# a site's coordinates change, including place/cancel/relocate/restore.
var _nearest_key:Array=[]
var _nearest_candidates:Array=[]
var _occupation_rank:=0
var _path_layout_revision:=0 # derived read-only snap-cache invalidation; never persisted
const MAX_CREW := 16 # per project
const AUTO_PROJECT_POLICY:="named_material_delivery_v1"
const CARRY_UNITS_PER_SHIFT:=24
const MAX_DELIVERY_ROWS:=2048
const MAX_DELIVERY_SOURCES:=64
const STARTER_DRY_IDS:=["oak_branch","river_pebble","willow_twig","common_reed_fiber","oak_leaf"]
const STARTER_SUPPLY_IDS:=STARTER_DRY_IDS+BasketStorage.STARTER_PROVISIONS
var automatic_construction:=false
var starter_yard_id:=""
var starter_stocked:Array=[]
# Only new-player starter clearance can own this exact planned target.
# The ordinary site/cultivation/technology authority still decides place.
var starter_clear_target:Array=[]
var starter_auto_clear_paused:=false
func remember_starter_clear_target(point:Array)->bool:
	if not automatic_construction or not starter_yard_id.is_empty() or starter_auto_clear_paused or point.size()!=2 or camp_center.size()!=2 or not _coord_valid(float(point[0]),float(point[1])) or _world.distance_m(point[0],point[1],camp_center[0],camp_center[1])>BasketStorage.REACH_M:return false
	starter_clear_target=[float(point[0]),float(point[1])]
	return true
func cancel_starter_clear_target()->void:
	if not starter_clear_target.is_empty():starter_clear_target=[];starter_auto_clear_paused=true
# Presentation evidence for actual committed material deliveries, bounded to
# this calendar day. Never a second inventory or a worker authorization.
var _delivery_sources:Dictionary={}
var _delivery_source_day:=-1
var _starter_stock_routes:Dictionary={}
var _starter_stock_route_day:=-1
func enable_automatic_construction()->bool:
	if not tile_placement_enabled() or camp_center.size()!=2 or _day!=0 or not _records.is_empty():return false
	automatic_construction=true
	return true
func mark_starter_yard(id:String)->bool:
	if not automatic_construction or not starter_yard_id.is_empty() or not _records.has(id) or str(_records[id].definition_id)!=Plots.STORAGE_YARD:return false
	starter_yard_id=id;starter_clear_target=[];starter_auto_clear_paused=false
	_records[id]["starter_provision_bins"]=true
	return true
func _material_units(req:Dictionary)->int:
	var total:=0
	for resource in req:total+=int(req[resource])
	return total

# Actual owner-backed stage state and upper bound on useful supplemental
# worker shifts. A player explicitly pausing a project still wins.
func automatic_work_requested(r:Dictionary)->bool:
	return automatic_construction and r.has("delivered_units") and r.get("status") in ["planned","building"] and not Portable.active(r) and (int(r.get("crew",0))>0 or bool(r.get("automatic_waiting",false)))

func automatic_useful_crew(r:Dictionary)->int:
	if not automatic_work_requested(r):return 0
	var d:=_record_definition(r)
	var i:=int(r.stage_index)
	if i>=d.stages.size():return 0
	var req:=_stage_materials(r,d,i)
	var total:=_material_units(req)
	if r.has("delivered_units"):
		var remaining:=total-int(r.delivered_units)
		if remaining>0:
			if r.has("delivery_rows"):
				var plan:=_partial_delivery_plan(r,req,MAX_CREW*CARRY_UNITS_PER_SHIFT)
				return ceili(float(_material_units(plan.get("requirements",{})))/CARRY_UNITS_PER_SHIFT)
			if str(r.receipt).is_empty() and _construction_supply_plan(r,req).is_empty():return 0
			return mini(MAX_CREW,ceili(float(remaining)/CARRY_UNITS_PER_SHIFT))
	var remaining_hours:=int(d.stages[i].labor_hours)-int(r.stage_labor)
	# Once material escrow is complete, request the smallest number of
	# actual eight-hour shifts that can finish this stage under its accepted
	# height and research rate. Remainder belongs to the stage, never each
	# worker. The owner uses these same integer operations when paying labor.
	if remaining_hours<=0:return 0
	var height:=_height_work_factor(d)
	var pct:=int(r.get("construction_upgrade",{}).get("speed_pct",0))
	var remainder:=int(r.get("labor_remainder",0))
	for crew in range(1,MAX_CREW):
		if _scaled_labor(_height_adjusted_labor(crew*HOURS_PER_DAY,height),pct,remainder)/100>=remaining_hours:return crew
	return MAX_CREW

static func _height_adjusted_labor(hours:int,height:float)->int:
	return maxi(1,floori(float(hours)/height))

static func _scaled_labor(hours:int,speed_pct:int,remainder:int)->int:
	return hours*(100+speed_pct)+remainder
static var _measured_building_heights:Dictionary={}
static var _height_loaded:=false
func _height_work_factor(d:Dictionary)->float:
	# Existing measured R0 records or the exact procedural visual envelope.
	# Ground elevation is never treated as building height.
	if Plots.is_plot(str(d.get("id",""))):return 1.0
	var height:=float(d.get("height_m",0.0))
	if height<=0.0 and d.has("exterior_style"):
		# CityExteriorArt._parts has an 8 m tower shell, 5.4 m compound
		# shell and associated stepped roof/chimney. No scene loads here.
		match str(d.exterior_style):
			"tower":height=8.18 if ERA_ORDER.find(d.era)>=7 else 9.46
			"compound":height=7.4
			_:height=0.0
	if height<=0.0 and not d.has("exterior_style"):
		if not _height_loaded:
			_height_loaded=true
			for path in ["city_surface_worksites","city_specialized_storage","city_material_stockpiles","city_recipe_variants","city_masonry_workshops","city_housing_expansion","city_portable_shelters"]:
				var source_path:String="res://game/data/"+str(path)+".json"
				if not FileAccess.file_exists(source_path):continue
				var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(source_path))
				if not data is Dictionary or not data.get("records") is Array:continue
				for row in data.records:
					var ext:Variant=row.get("r0_max_mm")
					var base:Variant=row.get("r0_min_mm")
					if not ext is Array or ext.size()!=3 or not base is Array or base.size()!=3 or not row.get("source_mesh_sha256") is String or str(row.source_mesh_sha256).length()!=64:continue
					var y:float=(float(ext[1])-float(base[1]))/1000.0
					if is_finite(y) and y>0.0 and absf(y-float(row.get("height_m",-1.0)))<.021:_measured_building_heights[str(row.id)]=y
		height=float(_measured_building_heights.get(str(d.get("id","")),0.0))
	return clampf(1.0+maxf(0.0,height-4.0)/12.0,1.0,3.0)

# A source plan may open complete, unlocked real storage lots when global
# owned stock cannot cover an exact stage bill. No special credit or alias.
# Whole-lot retrieval returns surplus to the available stock owner.
func _construction_supply_plan(r:Dictionary,req:Dictionary)->Dictionary:
	var need:Dictionary={}
	for res in req:
		var deficit:int=int(req[res])-_stock.available(str(res))
		if deficit>0:need[res]=deficit
	var picks:Array=[]
	if not need.is_empty():
		var sites:Array=_basket_storage.active.keys()
		sites.sort_custom(func(a,b):
			var aa:Dictionary=_records.get(a,{})
			var bb:Dictionary=_records.get(b,{})
			var da:float=_world.distance_m(r.lat,r.lon,aa.get("lat",r.lat),aa.get("lon",r.lon))
			var db:float=_world.distance_m(r.lat,r.lon,bb.get("lat",r.lat),bb.get("lon",r.lon))
			return da<db if da!=db else str(a)<str(b))
		var released:Dictionary={}
		for site in sites:
			var record:Dictionary=_records.get(site,{})
			if record.is_empty() or not is_operational(str(site)) or _world.distance_m(r.lat,r.lon,record.lat,record.lon)>BasketStorage.REACH_M:continue
			var rows:Dictionary=_basket_storage.active[site]
			var ids:Array=rows.keys();ids.sort()
			for lot_id in ids:
				var lot:Dictionary=rows[lot_id]
				var res:String=str(lot.resource)
				if int(need.get(res,0))<=0 or _basket_storage._haul_locks.has(lot_id) or (str(site)==starter_yard_id and res in BasketStorage.STARTER_PROVISIONS):continue
				var n:=int(lot.units)
				if _stock.available(res)+int(released.get(res,0))+n>_stock.MAX_STOCK:continue
				picks.append({"site":site,"lot_id":lot_id,"res":res,"units":n})
				released[res]=int(released.get(res,0))+n
				need[res]=maxi(0,int(need[res])-n)
				if need.values().all(func(n):return int(n)==0):break
			if need.values().all(func(n):return int(n)==0):break
		if need.values().any(func(n):return int(n)>0):return {}
	if _stock.receipt_capacity_remaining()<1:return {}
	return {"lots":picks}

func _delivery_receipt(id:String,stage:int,serial:int)->String:
	return _stage_receipt(id,stage)+":delivery:"+str(serial)
func _delivery_rows_for(r:Dictionary,stage:int)->Array:
	var found:Array=[]
	var rows:Array=r.get("delivery_rows",[])
	for i in range(rows.size()-1,-1,-1):
		var row:Dictionary=rows[i]
		if int(row.stage)<stage:break
		if int(row.stage)==stage:found.append(row)
	found.reverse()
	return found
func _partial_remaining(r:Dictionary,req:Dictionary)->Dictionary:
	var remaining:=req.duplicate()
	for row in _delivery_rows_for(r,int(r.stage_index)):
		for id in row.requirements:
			var needed:=int(remaining.get(id,0))-int(row.requirements[id])
			if needed<=0:remaining.erase(id)
			else:remaining[id]=needed
	return remaining

# Exact local-source plan for whatever useful stock can actually be carried
# TODAY, even if other required materials remain unavailable. A common
# inventory debit is camp stock; a store route always cites an actual lot.
func _partial_delivery_plan(r:Dictionary,req:Dictionary,capacity:int)->Dictionary:
	var needed:=_partial_remaining(r,req)
	var requirements:Dictionary={};var picks:Array=[];var sources:Array=[]
	if capacity<=0 or needed.is_empty() or r.delivery_rows.size()>=MAX_DELIVERY_ROWS or _stock.receipt_capacity_remaining()<2:return {}
	var ids:=needed.keys();ids.sort()
	for resource in ids:
		var units:=mini(capacity,mini(int(needed[resource]),int(_stock.available(resource))))
		if units<=0:continue
		requirements[resource]=units;needed[resource]-=units;capacity-=units
		sources.append({"site":"camp","lot_id":"","resource":resource,"units":units})
		if capacity<=0 or sources.size()>=MAX_DELIVERY_SOURCES:break
	if capacity>0 and sources.size()<MAX_DELIVERY_SOURCES and needed.values().any(func(n):return int(n)>0):
		var sites:Array=_basket_storage.active.keys()
		sites.sort_custom(func(a,b):
			var aa:Dictionary=_records.get(a,{})
			var bb:Dictionary=_records.get(b,{})
			var da:float=_world.distance_m(r.lat,r.lon,aa.get("lat",r.lat),aa.get("lon",r.lon))
			var db:float=_world.distance_m(r.lat,r.lon,bb.get("lat",r.lat),bb.get("lon",r.lon))
			return da<db if da!=db else str(a)<str(b))
		var released:Dictionary={}
		for site in sites:
			var record:Dictionary=_records.get(site,{})
			if record.is_empty() or not is_operational(str(site)) or _world.distance_m(r.lat,r.lon,record.lat,record.lon)>BasketStorage.REACH_M:continue
			var rows:Dictionary=_basket_storage.active[site]
			var lots:Array=rows.keys();lots.sort()
			for lot_id in lots:
				var lot:Dictionary=rows[lot_id]
				var resource:String=str(lot.resource)
				if int(needed.get(resource,0))<=0 or _basket_storage._haul_locks.has(lot_id) or (str(site)==starter_yard_id and resource in BasketStorage.STARTER_PROVISIONS):continue
				var units:=mini(capacity,mini(int(needed[resource]),int(lot.units)))
				if units<=0:continue
				var available_final:int=_stock.available(resource)+int(released.get(resource,0))+int(lot.units)-int(requirements.get(resource,0))-units
				if available_final>_stock.MAX_STOCK:continue
				var pick:={"site":str(site),"lot_id":str(lot_id),"resource":resource,"units":units}
				picks.append(pick);sources.append(pick.duplicate())
				released[resource]=int(released.get(resource,0))+int(lot.units)
				requirements[resource]=int(requirements.get(resource,0))+units
				needed[resource]-=units;capacity-=units
				if capacity<=0 or sources.size()>=MAX_DELIVERY_SOURCES or needed.values().all(func(n):return int(n)<=0):break
			if capacity<=0 or sources.size()>=MAX_DELIVERY_SOURCES or needed.values().all(func(n):return int(n)<=0):break
	if requirements.is_empty():return {}
	return {"requirements":requirements,"picks":picks,"sources":sources}

func _merge_delivered_stage(r:Dictionary,rec:String,req:Dictionary)->bool:
	var lots:Array=[]
	var rows:Array=_delivery_rows_for(r,int(r.stage_index))
	for row in rows:lots.append(_delivery_receipt(str(r.id),int(row.stage),int(row.serial)))
	if not _stock.merge_construction_deliveries(rec,lots,req):r.blocker="Complete delivery escrow could not consolidate";return false
	r.receipt=rec;r.blocker=""
	return true

func _collect_partial_stage(r:Dictionary,rec:String,req:Dictionary,day:int,crew:int)->void:
	var plan:=_partial_delivery_plan(r,req,crew*CARRY_UNITS_PER_SHIFT)
	if plan.is_empty():
		r.blocker="materials: "+JSON.stringify(_local_construction_missing(r,_partial_remaining(r,req)));return
	var serial:int=r.delivery_rows.size()+1
	var id:=_delivery_receipt(str(r.id),int(r.stage_index),serial)
	if not _basket_storage.commit_construction_delivery(_stock,id,plan.requirements,plan.picks):
		r.blocker="Actual material delivery refused: "+str(_stock.last_error);return
	r.delivery_rows.append({"stage":int(r.stage_index),"serial":serial,"day":day,"requirements":plan.requirements.duplicate(true),"sources":plan.sources.duplicate(true)})
	r.delivered_units=int(r.delivered_units)+_material_units(plan.requirements)
	r.status="building"
	r.blocker="Collecting available materials; waiting for outstanding inputs"
	if _partial_remaining(r,req).is_empty():_merge_delivered_stage(r,rec,req)

# Route evidence is exact partial delivery receipt history, not a guessed
# worker position. Multiple real source legs are retained and grouped.
func construction_delivery_routes(id:String,day:int)->Array:
	var row:Dictionary=_records.get(id,{})
	if row.is_empty():return []
	var routes:Array=[]
	var deliveries:Array=row.get("delivery_rows",[])
	for i in range(deliveries.size()-1,-1,-1):
		var delivery:Dictionary=deliveries[i]
		if int(delivery.day)<day:break
		if int(delivery.day)!=day:continue
		for source in delivery.sources:
			var point:Array=camp_center.duplicate()
			if source.site!="camp":
				var store:Dictionary=_records.get(source.site,{})
				if store.is_empty():continue
				point=[float(store.lat),float(store.lon)]
			if point.size()==2:routes.append({"source":point,"site_id":str(source.site),"resource":str(source.resource),"units":int(source.units)})
	return routes

func _local_construction_missing(r:Dictionary,req:Dictionary)->Dictionary:
	var missing:=_missing(req)
	if not automatic_construction or missing.is_empty():return missing
	var remaining:Dictionary=missing.duplicate()
	for site in _basket_storage.active:
		var record:Dictionary=_records.get(site,{})
		if record.is_empty() or not is_operational(str(site)) or _world.distance_m(r.lat,r.lon,record.lat,record.lon)>BasketStorage.REACH_M:continue
		for lot_id in _basket_storage.active[site]:
			if _basket_storage._haul_locks.has(lot_id):continue
			var lot:Dictionary=_basket_storage.active[site][lot_id]
			var resource:String=str(lot.resource)
			if remaining.has(resource) and not (str(site)==starter_yard_id and resource in BasketStorage.STARTER_PROVISIONS):
				var n:=int(remaining[resource])-int(lot.units)
				if n>0:remaining[resource]=n
				else:remaining.erase(resource)
		if remaining.is_empty():break
	return remaining

func _collect_stage(r:Dictionary,rec:String,req:Dictionary,day:int)->bool:
	var plan:=_construction_supply_plan(r,req)
	if plan.is_empty():
		r.blocker="materials: "+JSON.stringify(_local_construction_missing(r,req));return false
	var source:Array=camp_center.duplicate()
	# Multiple exact source lots can contribute. The first actual lot is a
	# presentation route hint; never claim an unverified precise source.
	var all_sources:Dictionary={}
	for pick in plan.lots:
		var record:Dictionary=_records[pick.site]
		var released:Dictionary=_basket_storage.transfer(_world,_stock,record,true,true,{"action":"cache_retrieve","lot_id":pick.lot_id},float(record.lat),float(record.lon))
		if not released.ok:
			r.blocker="Storage retrieval unavailable";return false
		all_sources[pick.site]=[float(record.lat),float(record.lon)]
	if not _reserve(r,rec,req):return false
	if all_sources.size()==1:source=all_sources.values()[0]
	elif all_sources.size()>1:source=[]
	elif not starter_yard_id.is_empty() and is_operational(starter_yard_id):
		# Global available stock is settlement common stock, not a second
		# copy of the dry goods already reserved in the starter yard.
		source=camp_center.duplicate()
	_delivery_sources[str(r.id)]=source
	return true
func construction_delivery_point(id:String,day:int)->Array:
	return _delivery_sources.get(id,[]).duplicate() if _delivery_source_day==day else []

# Actual opening inventories and provision crates use the same cache
# receipts, with at most CARRY_UNITS_PER_SHIFT per named idle adult.
# Rations are released from the accessible crates before ordinary survival.
func stock_starter_yard(day:int,workers:Array)->Array:
	var used:Array=[]
	if not automatic_construction or day!=_day or pending_work() or starter_yard_id.is_empty() or not is_operational(starter_yard_id):return used
	var row:Dictionary=_records[starter_yard_id]
	if _starter_stock_route_day!=day:_starter_stock_route_day=day;_starter_stock_routes.clear()
	for res in STARTER_SUPPLY_IDS:
		if res in starter_stocked:continue
		var owned:int=_stock.available(res)
		if owned<=0:starter_stocked.append(res);continue
		while owned>0:
			var candidates:Array=[]
			for worker in workers:
				if worker not in used:candidates.append(worker)
			if candidates.is_empty():return used
			var remaining:=BasketStorage.resource_free(_basket_storage.active.get(starter_yard_id,{}),str(row.definition_id),row,res)
			var cap:=BasketStorage.lot_limit_for(str(row.definition_id),row) if res in BasketStorage.STARTER_PROVISIONS else CARRY_UNITS_PER_SHIFT
			var n:=mini(owned,mini(remaining,mini(cap,candidates.size()*CARRY_UNITS_PER_SHIFT)))
			if n<=0:return used
			var deposited:Dictionary=_basket_storage.transfer(_world,_stock,row,true,true,{"action":"cache_deposit","resource_id":res,"units":n,"serial":_basket_storage.serial+1},float(row.lat),float(row.lon))
			if not deposited.ok:return used
			for i in ceili(float(n)/CARRY_UNITS_PER_SHIFT):
				var worker:String=str(candidates[i]);used.append(worker)
				_starter_stock_routes[worker]={"day":day,"site":[float(row.lat),float(row.lon)],"source":camp_center.duplicate(),"action":"collect","site_open":true,"storage_delivery":true,"radius":_record_radius(row)+0.85,"routes":[{"source":camp_center.duplicate(),"site_id":"camp","resource":res,"units":mini(CARRY_UNITS_PER_SHIFT,n-i*CARRY_UNITS_PER_SHIFT)}]}
			owned-=n
		if owned<=0:starter_stocked.append(res)
	return used

# Direct ration access from the opening crates. This is not a new food
# supplier or external credit: whole cache lots return to the single
# available inventory before the sole ordinary ration owner debits them.
# A damaged open yard does not lock starving residents out of their own crates.
# A read-only exact subset of held inventory: accessible local opening
# crates, not construction escrow, other cache lots or cargo in transit.
func accessible_starter_rations()->Dictionary:
	if starter_yard_id.is_empty() or not _records.has(starter_yard_id) or camp_center.size()!=2:return {}
	var row:Dictionary=_records[starter_yard_id]
	if row.status not in ["complete","repairing"] or not BasketStorage.starter_bins(str(row.definition_id),row) or _world.distance_m(camp_center[0],camp_center[1],row.lat,row.lon)>BasketStorage.REACH_M:return {}
	var result:Dictionary={}
	for lot_id in _basket_storage.active.get(starter_yard_id,{}):
		var lot:Dictionary=_basket_storage.active[starter_yard_id][lot_id]
		var resource:String=str(lot.resource)
		if resource in BasketStorage.STARTER_PROVISIONS and not _basket_storage._haul_locks.has(lot_id):result[resource]=int(result.get(resource,0))+int(lot.units)
	return result

func release_starter_rations(day:int,survival)->void:
	if not automatic_construction or starter_yard_id.is_empty() or survival==null or not survival.synchronized(day-1) or day!=_day or pending_work():return
	var row:Dictionary=_records.get(starter_yard_id,{})
	if row.is_empty() or row.status not in ["complete","repairing"] or not BasketStorage.starter_bins(str(row.definition_id),row):return
	if _world.distance_m(camp_center[0],camp_center[1],row.lat,row.lon)>BasketStorage.REACH_M:return
	var reserve:Dictionary=survival.ration_reserve_view()
	var deficit:Dictionary={"hazelnut":maxi(0,int(reserve.population)-int(reserve.food)),"rainwater":maxi(0,int(reserve.population)-int(reserve.water))}
	if deficit.values().all(func(n):return int(n)<=0):return
	var lots:Dictionary=_basket_storage.active.get(starter_yard_id,{})
	var ids:Array=lots.keys();ids.sort()
	for lot_id in ids:
		var lot:Dictionary=lots[lot_id]
		var resource:String=str(lot.resource)
		if int(deficit.get(resource,0))<=0 or _basket_storage._haul_locks.has(lot_id):continue
		var released:Dictionary=_basket_storage.transfer(_world,_stock,row,true,true,{"action":"cache_retrieve","lot_id":lot_id},float(row.lat),float(row.lon))
		if released.ok:deficit[resource]=maxi(0,int(deficit[resource])-int(lot.units))
		if deficit.values().all(func(n):return int(n)<=0):break

func starter_delivery_assignments(day:int)->Dictionary:
	return _starter_stock_routes.duplicate(true) if _starter_stock_route_day==day else {}

## Selected local read-only projection of exact held custody. Do not use
## incoming reservations, global free stock, queued shipments or output
## projections. Closed stores intentionally expose no world piles.
## A bounded projection of currently owned storage lots, not a second
## stock authority. Active cache rows are created only after subtracting
## communal inventory; retrieval/construction/cargo removes them in the
## same synchronous transaction. Other production/work escrow is excluded.
func storage_owned_stock_snapshot()->Dictionary:
	var totals:Dictionary={}
	var seen:Dictionary={}
	if _stock==null:return totals
	for site in _basket_storage.active:
		for lot_id in _basket_storage.active[site]:
			if seen.has(lot_id):continue
			seen[lot_id]=true
			var lot:Dictionary=_basket_storage.active[site][lot_id]
			var resource:=str(lot.resource);var units:=int(lot.units)
			var receipt:Dictionary=_stock.reservation(str(lot_id))
			if units<=0 or receipt.get("status")!="reserved" or receipt.get("requirements")!={resource:units}:continue
			totals[resource]=int(totals.get(resource,0))+units
	return totals

func open_storage_groups(id:String)->Array:
	var groups:Array=[]
	if id.is_empty() or not _records.has(id):return groups
	var row:Dictionary=_records[id]
	if row.status not in ["complete","repairing"] or (not Plots.is_storage_yard(str(row.definition_id)) and not SpecialStorage.is_open_stockpile(str(row.definition_id))):return groups
	var totals:Dictionary={}
	for lot in _basket_storage.active.get(id,{}).values():
		totals[lot.resource]=int(totals.get(lot.resource,0))+int(lot.units)
	var resources:=totals.keys();resources.sort()
	for res in resources:groups.append({"id":id,"resource":str(res),"units":int(totals[res])})
	return groups

func starter_storage_groups()->Array:
	var groups:=open_storage_groups(starter_yard_id)
	if not groups.is_empty():
		var row:Dictionary=_records[starter_yard_id]
		for group in groups:group["site"]=[float(row.lat),float(row.lon)]
	return groups
const MAX_WORKFORCE := 30
const MAX_CITY_WORKFORCE := 1024
var camp_center:Array=[]
var _research_gates:Dictionary={}
func set_research_gates(gates:Dictionary)->void:
	_research_gates=gates.duplicate(true)
func research_family(id:String)->String:return str(_research_gates.get(id,""))
func research_active()->bool:return not _research_gates.is_empty()

func finished_structures()->int:
	var count:=0
	for r in _records.values():
		if r.status in ["complete","repairing"] and not Footpath.is_route(str(r.definition_id)):count+=1
	return count

func assign_camp(point:Array)->void:
	camp_center=point.duplicate()
	_crew_total=MAX_WORKFORCE

## Optional cap is presentation only. The default remains the exact
## historical full list; positive limits return its deterministic prefix.
## No assignment or workforce ledger is modified by a render caller.
func resident_sites(limit:int=-1)->Array:
	var sites:Array=[]
	if limit==0:return sites
	for r in _records.values():
		if int(r.crew)<=0:continue
		if r.status in ["planned","building","repairing"] or Portable.active(r):
			var radius:=_record_radius(r)+.85
			var worker_point:Array=portable_view(str(r.id)).work_point if Portable.active(r) else [r.lat,r.lon]
			for i in int(r.crew):
				sites.append({"point":worker_point,"radius":radius})
				if limit>=0 and sites.size()>=limit:return sites
	for jid in _stock.active_jobs():
		var job:Dictionary=_stock.job(jid)
		var b:Dictionary=_records.get(job.station_instance,{})
		if not b.is_empty() and is_operational(b.id):
			var radius:=_record_radius(b)+.85
			for i in int(job.workers):
				sites.append({"point":[b.lat,b.lon],"radius":radius})
				if limit>=0 and sites.size()>=limit:return sites
	return sites

const HOURS_PER_DAY := 8
const MAX_ADVANCE_DAYS := 3660
const MIN_OPERATIONAL_CONDITION := Plots.OPERATIONAL_MIN_CONDITION
const MAX_CONDITION := 10000
const SAFE_NUMBER := 1000000000
const ERA_ORDER := ["Stone Age","Neolithic","Copper Age","Bronze Age","Iron Age","Classical","Medieval","Industrial","Modern","Space Age","Far Future"]
var _world
var _daily_workforce:WeakRef
var _district_tick_target := -1 # ephemeral owner-only dispatch guard
signal campus_activity(id:String)
var _stock
var _defs: Dictionary = {}
var _housing_styles:Dictionary={} # derived grouped verified archetypes
var _housing_mechanics:Dictionary={} # derived exact signatures, never persisted
var _catalog: Dictionary = {}
var _catalog_hash:="" # immutable copied catalog, derived lazily per configure
var _records: Dictionary = {}
# Optional compact player preference; named workforce owner remains the
# only authority for willing worker allocation and actual shift receipts.
const WORK_PRIORITY_POLICY:="named_work_priority_v1"
const MATERIAL_PRIORITY_ORDER:="construction_material_priority_v1"
const MAX_MATERIAL_FORECAST_REQUESTS:=256
const MAX_MATERIAL_FORECAST_LINES:=4096
const MAX_WORK_PRIORITIES:=128
const PRIORITY_NORMAL:=1
var _work_priorities:Dictionary={}
var _portable_destinations:Dictionary={} # derived bounded occupied destination reservations
var _basket_storage=BasketStorage.new()
var _starter_distribution:WeakRef
func set_starter_distribution(service)->void:
	_starter_distribution=weakref(service) if service is RefCounted else null
var _serial := 0
var _recipe_serial := 0
var _day := 0
var _pending: Dictionary = {}
var _crew_total := 2
var _world_seed := 0
# Presentation binding epoch only; not part of simulation or save state.
var _view_binding_revision:=0
var _utility_service:WeakRef
var _wastewater_service:WeakRef
func set_wastewater_service(provider)->bool:
	if provider==null:_wastewater_service=null;return true
	if not provider is WastewaterAuthority or provider.owner!=self or provider.stock!=_stock:return false
	_wastewater_service=weakref(provider)
	return true
func _wastewater_provider():return _wastewater_service.get_ref() if _wastewater_service!=null else null
func wastewater_status(site:String)->Dictionary:
	var sewer=_wastewater_provider()
	return sewer.view_for_site(site) if sewer!=null else {}
func wastewater_quote(lift:String,day:int,techs:Array)->Dictionary:
	var sewer=_wastewater_provider()
	return sewer.quote_for_lift(lift,day,techs) if sewer!=null else {}

var _calendar_enabled:=false
var _calendar_offset:=0
var _site_clearance_required:=false
var _site_clearance:Callable


func configure(world, production, catalog:Dictionary, initial_day:int=0, crew_total:int=2)->bool:
	if world == null or production == null or not world.has_method("assess_site") or not world.has_method("distance_m") or not world.has_method("sample") or not production.has_method("reserve_inputs") or not production.has_method("available") or not production.has_method("reservation") or not production.has_method("consume_reservation") or not production.has_method("release_reservation"):
		return false
	if int(catalog.get("schema_version",0)) != SCHEMA or not catalog.get("records",null) is Array or catalog.records.size()>4096 or initial_day<0 or initial_day>40000000 or crew_total<0 or crew_total>MAX_CREW: return false
	var validated:Dictionary={}
	for row in catalog.records:
		if not row is Dictionary or not _valid_def(row,production) or validated.has(row.id):return false
		validated[row.id]=row.duplicate(true)
	if validated.is_empty():return false
	# An append-only catalog may preserve one or more exact earlier prefixes.
	# Validate monotonically increasing prefix sizes; old exact fingerprints are rederived on restore.
	var prefixes = catalog.get("compatible_prefix_counts",[])
	if not prefixes is Array or prefixes.size()>64:return false
	var previous:=0
	for count in prefixes:
		if not _whole(count) or int(count)<=previous or int(count)>=catalog.records.size():return false
		previous=int(count)
	_utility_service=null
	_wastewater_service=null
	_starter_distribution=null
	_daily_workforce=null
	_district_tick_target=-1
	_named_workday=-1;_named_crew_caps={}
	automatic_construction=false;starter_yard_id="";starter_stocked=[];starter_clear_target=[];starter_auto_clear_paused=false;_delivery_sources={};_delivery_source_day=-1;_starter_stock_routes={};_starter_stock_route_day=-1
	_world=world;_stock=production;_defs=validated;_catalog=catalog.duplicate(true);_catalog_hash=""
	_build_housing_styles()
	camp_center=[];_records={};_work_priorities.clear();_portable_destinations={};_basket_storage=BasketStorage.new();_occupied_cells.clear();_clear_nearest_cache();_occupation_rank=0;_serial=0;_recipe_serial=0;_pending={};_day=initial_day;_crew_total=crew_total;_world_seed=int(world.world_seed)
	_calendar_enabled=false
	_site_clearance_required=false
	_site_clearance=Callable()
	_calendar_offset=int(production.get("clock"))-initial_day*24 if production.get("clock")!=null else 0
	_view_binding_revision+=1
	_path_layout_revision+=1
	return true

## Enable mandatory site clearance for the actual independent-world owner.
## Legacy isolated construction fixtures can remain terrain-only; no world-session placement may bypass.
func _occupation_cell(lat:float,lon:float)->Vector3i:
	# Scalar float64 trig; no float32 Vector3 at billion-metre radii.
	var r:=892062058.0763855/OCCUPATION_CELL_M
	return Vector3i(floori(r*cos(lat)*cos(lon)),floori(r*sin(lat)),floori(r*cos(lat)*sin(lon)))

func _clear_nearest_cache()->void:
	_nearest_key=[];_nearest_candidates=[]

func _index_occupation(id:String)->void:
	_clear_nearest_cache()
	var row:Dictionary=_records[id]
	if row.status=="cancelled":return
	var key:=_occupation_cell(row.lat,row.lon)
	if not _occupied_cells.has(key):_occupied_cells[key]={}
	_occupied_cells[key][id]=_occupation_rank
	_occupation_rank+=1
	if Footpath.is_route(str(row.definition_id)):_path_layout_revision+=1

func _unindex_occupation(id:String)->void:
	_clear_nearest_cache()
	var row:Dictionary=_records[id]
	var key:=_occupation_cell(row.lat,row.lon)
	if not _occupied_cells.has(key):return
	_occupied_cells[key].erase(id)
	if Footpath.is_route(str(row.definition_id)):_path_layout_revision+=1
	if _occupied_cells[key].is_empty():_occupied_cells.erase(key)

# For the known metric sphere, a site half-diagonal is at most sqrt(2)*1000m.
# Two half-diagonals + the existing 1m gap < 4096m, hence an overlapping
# spherical pair must share one of 27 neighboring Cartesian buckets. This is
# only a conservative broad phase: exact existing distance_m still decides.
# Generic world fixtures/providers retain the original full-scan semantics.
func _overlap_candidates(lat:float,lon:float,cells:Dictionary,records:Dictionary)->Array:
	if not _world is SphereWorld:return records.keys()
	var at:=_occupation_cell(lat,lon)
	var result:Array=[]
	for z in range(-1,2):
		for y in range(-1,2):
			for x in range(-1,2):
				var bucket:Dictionary=cells.get(at+Vector3i(x,y,z),{})
				for id in bucket:result.append([int(bucket[id]),id])
	# Prior local assessor returned first insertion-order match. The derived
	# rank preserves that exact UI reason even after a reordered valid save.
	result.sort_custom(func(a,b):return int(a[0])<int(b[0]))
	var ids:Array=[]
	for row in result:ids.append(row[1])
	return ids

func _insert_candidate(cells:Dictionary,id:String,row:Dictionary,rank:int)->void:
	var cell:=_occupation_cell(float(row.lat),float(row.lon))
	if not cells.has(cell):cells[cell]={}
	cells[cell][id]=rank

func vegetation_occupation(lat:float,lon:float,radius:float)->String:
	if _occupied_cells.is_empty():return ""
	if not _coord_valid(lat,lon) or not is_finite(radius) or radius<0 or radius>MAX_OCCUPATION_RADIUS_M:return "invalid_vegetation_location"
	var c:=_occupation_cell(lat,lon)
	var blocker:=""
	if Tiles.enabled(_world):
		var pos:Array=_world.global_meters(lat,lon)
		for id in _portable_destinations:
			var tiles:Dictionary=_portable_destinations[id].tiles
			var dx:=maxf(0.0,maxf(float(tiles.x)-float(pos[0]),float(pos[0])-float(tiles.x+tiles.width)))
			var dz:=maxf(0.0,maxf(float(tiles.z)-float(pos[1]),float(pos[1])-float(tiles.z+tiles.depth)))
			if dx*dx+dz*dz<=radius*radius and (blocker.is_empty() or str(id)<blocker):blocker=str(id)
	for z in range(-1,2):
		for y in range(-1,2):
			for x in range(-1,2):
				var key:=c+Vector3i(x,y,z)
				for id in _occupied_cells.get(key,{}):
					var row:Dictionary=_records[id]
					var def:Dictionary=_record_definition(row)
					var dist:float=_world.distance_m(row.lat,row.lon,lat,lon)
					if dist>_radius(def)+radius:continue
					var dl:=fposmod(lon-float(row.lon)+PI,TAU)-PI
					var bearing:=atan2(sin(dl)*cos(lat),cos(float(row.lat))*sin(lat)-sin(float(row.lat))*cos(lat)*cos(dl))
					var quarter_turn:bool=int(row.orientation_deg) in [90,270]
					var half_width:float=float(def.site_depth_m if quarter_turn else def.site_width_m)/2.0
					var half_depth:float=float(def.site_width_m if quarter_turn else def.site_depth_m)/2.0
					var offset:=_site_offset(float(row.lat),float(row.lon),lat,lon) if Tiles.enabled(_world) else Vector2(dist*sin(bearing),dist*cos(bearing))
					var dx:=maxf(0.0,absf(offset.x)-half_width)
					var dz:=maxf(0.0,absf(offset.y)-half_depth)
					if dx*dx+dz*dz<=radius*radius and (blocker.is_empty() or str(id)<blocker):blocker=str(id)
	return blocker

func require_site_clearance(assessor:Callable=Callable())->void:
	_site_clearance_required=true
	_site_clearance=assessor

func _whole(v)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(int(v))==float(v) and absf(float(v))<=SAFE_NUMBER

func _valid_requirements(r,production)->bool:
	if not r is Dictionary or r.is_empty():return false
	for key in r:
		if not key is String or key.length()==0 or not _whole(r[key]) or int(r[key])<=0:return false
		if production.has_method("resource") and production.resource(key).is_empty():return false
	return true

func _valid_def(r:Dictionary,production)->bool:
	var id:String=str(r.get("id",""))
	if (not id.begins_with("BLD-") and not id.begins_with("PBL-") and not Lights.has(id) and not Exteriors.has(id)) or id.length()!=10 or not id.substr(4).is_valid_int() or str(r.get("name","")).is_empty() or str(r.get("era","")) not in ERA_ORDER:return false
	for k in ["width_m","depth_m","site_width_m","site_depth_m","max_slope_deg"]:
		if not (r.get(k,null) is int or r.get(k,null) is float) or not is_finite(float(r[k])) or float(r[k])<1 or float(r[k])>2000:return false
	if float(r.site_width_m)<float(r.width_m) or float(r.site_depth_m)<float(r.depth_m):return false
	if not _whole(r.get("wear_per_day",null)) or int(r.wear_per_day)<=0 or int(r.wear_per_day)>MAX_CONDITION:return false
	if not _whole(r.get("capacity",null)) or int(r.capacity)<0:return false
	if not r.get("techs",null) is Array or not r.get("stages",null) is Array or r.stages.is_empty() or r.stages.size()>16 or not _valid_requirements(r.get("maintenance",null),production):return false
	if str(r.get("site_rule","")) not in ["drained","dry","reed_edge","wetland_edge","freshwater_margin","forest_edge","river_pebble_margin"]:return false
	if Footpath.is_route(id):
		# Only exact allowlisted terrain-following routes can omit a runtime GLB.
		if r!=Footpath.definition_for(id):return false
	elif Plots.is_plot(id):
		if r!=Plots.base_definition(id):return false
	elif SafetyBuildings.has(id):
		if r!=SafetyBuildings.definition(id):return false
	elif id in Upgrades.TRAINING_IDS:
		if not Training.has(id) or r!=Training.definition(id):return false
	elif MetalWorks.has(id):
		if r!=MetalWorks.definition(id):return false
	elif Census.has(id):
		if not Census.matches(r):return false
	elif Grain.has(id):
		if not Grain.matches(r):return false
	elif Glass.has(id):
		if not Glass.matches(r):return false
	elif WoodTool.has(id):
		if not WoodTool.matches(r):return false
	elif WoodTub.has(id):
		if not WoodTub.matches(r):return false
	elif Cobbler.has(id):
		if not Cobbler.matches(r):return false
	elif Segmented.has(id):
		if not Segmented.matches(r):return false
	elif Reserve.has(id):
		if not Reserve.matches(r):return false
	elif SeedBank.has(id):
		if not SeedBank.matches(r):return false
	elif StarterMarket.has(id):
		if r!=StarterMarket.definition(id):return false
	elif StorageBuildings.has(id):
		if r!=StorageBuildings.definition(id):return false
	elif Industry.has(id):
		if r!=Industry.definition(id):return false
	elif Exteriors.has(id):
		if not Exteriors.matches(r):return false
	elif PortableCatalog.has(id):
		if r!=PortableCatalog.definition(id):return false
	elif ExtraHousing.has(id):
		if r!=ExtraHousing.definition(id):return false
	elif CivicVariants.has(id):
		if r!=CivicVariants.definition(id):return false
	elif SpecialStorage.has(id):
		if r!=SpecialStorage.definition(id):return false
	elif HaulCatalog.has(id):
		if r!=HaulCatalog.definition(id):return false
	elif RecipeVariants.has(id):
		if r!=RecipeVariants.definition(id):return false
	elif MasonryCatalog.has(id):
		if r!=MasonryCatalog.definition(id):return false
	elif RawWaterCatalog.has(id):
		if r!=RawWaterCatalog.definition(id):return false
	elif SnackCatalog.has(id):
		if r!=SnackCatalog.definition(id):return false
	elif SurfaceCatalog.has(id):
		if r!=SurfaceCatalog.definition(id):return false
	elif PracticalSchool.has(id):
		if r!=PracticalSchool.definition(id):return false
	elif HygieneCatalog.has(id):
		if r!=HygieneCatalog.definition(id):return false
	elif Lights.has(id):
		if r!=Lights.definition(id):return false
	elif bool(r.get("procedural_portable_shelter",false)) or bool(r.get("procedural_masonry_workshop",false)) or bool(r.get("procedural_snack_market",false)) or bool(r.get("procedural_surface_worksite",false)) or bool(r.get("procedural_practical_school",false)) or bool(r.get("procedural_hygiene_care",false)) or bool(r.get("procedural_outdoor_light",false)) or bool(r.get("procedural_raw_water_tank",false)) or bool(r.get("procedural_recipe_variant",false)) or bool(r.get("procedural_haul_endpoint",false)) or bool(r.get("procedural_special_storage",false)) or bool(r.get("procedural_civic_variant",false)) or bool(r.get("procedural_housing",false)) or bool(r.get("procedural_industry",false)) or bool(r.get("procedural_storage",false)) or bool(r.get("procedural_training",false)) or bool(r.get("procedural_safety",false)) or bool(r.get("procedural_plot",false)) or bool(r.get("procedural_path",false)) or not str(r.get("pack_file","")).ends_with(".glb") or str(r.pack_file).get_file()!=str(r.pack_file) or str(r.get("asset_path","")) not in ["assets/runtime/buildings/"+str(r.pack_file),"assets/runtime/buildings/priority/"+str(r.pack_file)]:return false
	if not r.get("mesh_roles",null) is Dictionary:return false
	var operation_blockers = r.get("operation_blockers",[])
	if not operation_blockers is Array or operation_blockers.size()>16:return false
	for blocker in operation_blockers:
		if not blocker is String or blocker.is_empty() or blocker.length()>240:return false
	for tech in r.techs:
		if not tech is String or tech.is_empty():return false
	for stage in r.stages:
		if not stage is Dictionary or str(stage.get("name","")).is_empty() or not _whole(stage.get("labor_hours",null)) or int(stage.labor_hours)<=0 or not _valid_requirements(stage.get("materials",null),production):return false
	return true

func definitions()->Array:
	var out:Array=[]
	for k in _defs:out.append(_defs[k].duplicate(true))
	return out

## View-only geometry identity projection. Copy only the immutable scalar
## fields and mesh-role strings consumed by the versioned view protocol.
## The existing full definition API remains unchanged for construction/UI.
func building_visual_definitions()->Array:
	var out:Array=[]
	for id in _defs:
		var d:Dictionary=_defs[id]
		var roles:Dictionary={}
		for role in ["complete","near","far","construction","damaged"]:roles[role]=str(d.mesh_roles.get(role,""))
		var row:Dictionary={"id":str(d.id),"pack_file":str(d.pack_file),"mesh_roles":roles,"state_mesh_proxy":bool(d.get("state_mesh_proxy",false))}
		if d.has("exterior_style"):row["exterior_style"]=str(d.exterior_style)
		if d.has("archetype_id"):row["archetype_id"]=str(d.archetype_id)
		out.append(row)
	return out

func definition(id:String)->Dictionary:
	return _defs.get(id,{}).duplicate(true)

func tile_placement_enabled()->bool:return Tiles.enabled(_world)
func tile_footprint(id:String,orientation:int=0)->Vector2i:
	if not _defs.has(id):return Vector2i.ZERO
	return Tiles.dimensions(_defs[id],orientation)
func placement_definition(id:String,w:Variant=0,d:Variant=0)->Dictionary:
	if not _defs.has(id):return {}
	if Plots.is_plot(id):
		if not tile_placement_enabled() or not Plots.valid_size(w,d,id):return {}
		return Plots.definition(id,int(w),int(d))
	if w!=0 or d!=0:return {}
	return _defs[id].duplicate(true)
func _record_definition(r:Dictionary)->Dictionary:
	var d:Dictionary=_defs[r.definition_id]
	if Plots.is_plot(str(r.definition_id)):
		d=Plots.definition(str(r.definition_id),int(r.get("plot_width",10)),int(r.get("plot_depth",10)))
	if r.has("tiles"):
		d=d.duplicate(true)
		var quarter:bool=int(r.orientation_deg) in [90,270]
		d.site_width_m=float(r.tiles.depth if quarter else r.tiles.width)
		d.site_depth_m=float(r.tiles.width if quarter else r.tiles.depth)
	return d
func snap_tile_site(id:String,lat:float,lon:float,orientation:int,w:Variant=0,d:Variant=0)->Dictionary:
	var def:=placement_definition(id,w,d)
	if not tile_placement_enabled() or def.is_empty():return {}
	return Tiles.snap(_world,lat,lon,Tiles.dimensions(def,orientation))
func tile_drag(a:Array,b:Array,id:String="")->Dictionary:return Tiles.drag(_world,a,b,Plots.minimum(id),Plots.maximum(id))
func current_day()->int:return _day
func construction_serial()->int:return _serial
func crew_capacity()->int:return _crew_total
func pending_work()->bool:
	return not _pending.is_empty() or (_calendar_enabled and (int(_stock.clock)!=_calendar_offset+_day*24 or (_stock.has_method("is_tick_pending") and _stock.is_tick_pending())))

func _result(ok:bool, reason:String="", extra:Dictionary={})->Dictionary:
	var r={"ok":ok,"reason":reason}
	r.merge(extra,true)
	return r

func _coord_valid(lat:float,lon:float)->bool:return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and lon>=-PI and lon<=PI
func _radius(d:Dictionary)->float:return sqrt(float(d.site_width_m)*float(d.site_width_m)+float(d.site_depth_m)*float(d.site_depth_m))/2.0
func _record_radius(r:Dictionary)->float:
	if r.has("tiles"):
		# Cardinal orientation swaps dimensions, not the half-diagonal.
		var w:=float(r.tiles.width);var d:=float(r.tiles.depth)
		return sqrt(w*w+d*d)/2.0
	if Plots.is_plot(str(r.definition_id)):
		var w:=float(r.get("plot_width",10));var d:=float(r.get("plot_depth",10))
		return sqrt(w*w+d*d)/2.0
	return _radius(_defs[r.definition_id])

func valid_orientation(value:Variant)->bool:
	return _whole(value) and int(value) in CARDINAL_ORIENTATIONS

func _site_dimensions(d:Dictionary,orientation_deg:int)->Array:
	# Width lies east-west in the authored default; depth lies north-south.
	# Cardinal turns preserve the existing conservative terrain/spacing radius.
	var dims:Array=[float(d.site_depth_m),float(d.site_width_m)] if orientation_deg in [90,270] else [float(d.site_width_m),float(d.site_depth_m)]
	return dims
## Metric tangent-plane offset in east/north metres. The distance authority
## remains the existing world; the bearing handles date line/polar geography.
func _site_offset(lat:float,lon:float,other_lat:float,other_lon:float)->Vector2:
	if Tiles.enabled(_world):
		var p:Array=_world.global_meters(lat,lon);var q:Array=_world.global_meters(other_lat,other_lon)
		return Vector2(q[0]-p[0],p[1]-q[1])
	var dist:float=_world.distance_m(lat,lon,other_lat,other_lon)
	var dl:=fposmod(other_lon-lon+PI,TAU)-PI
	var bearing:=atan2(sin(dl)*cos(other_lat),cos(lat)*sin(other_lat)-sin(lat)*cos(other_lat)*cos(dl))
	return Vector2(dist*sin(bearing),dist*cos(bearing))

func _path_half(orientation:int,id:String=Footpath.ID)->Vector2:
	var dims:=Footpath.dimensions(id)
	return Vector2(dims.y/2.0,dims.x/2.0) if orientation in [90,270] else dims/2.0

func _sites_overlap(a:Dictionary,b:Dictionary)->bool:
	# All existing building/building pair rules retain the exact conservative
	# circle test and the same one distance_m call as the previous owner.
	if a.has("tiles") and b.has("tiles"):return Tiles.overlaps(a.tiles,b.tiles)
	var ap:bool=Footpath.is_route(str(a.definition_id));var bp:bool=Footpath.is_route(str(b.definition_id))
	if not ap and not bp:
		return float(_world.distance_m(float(a.lat),float(a.lon),float(b.lat),float(b.lon)))<_record_radius(a)+_record_radius(b)+1.0
	if ap and bp:
		var offset:=_site_offset(float(a.lat),float(a.lon),float(b.lat),float(b.lon)).abs()
		var boundary:=_path_half(int(a.orientation_deg),str(a.definition_id))+_path_half(int(b.orientation_deg),str(b.definition_id))
		return offset.x<boundary.x-Footpath.INTERSECTION_EPS_M and offset.y<boundary.y-Footpath.INTERSECTION_EPS_M
	# Path vs building: allow a narrow path alongside a building but preserve
	# the old building's conservative radius plus separation margin.
	var path:Dictionary=a if ap else b
	var building:Dictionary=b if ap else a
	var offset:=_site_offset(float(path.lat),float(path.lon),float(building.lat),float(building.lon)).abs()
	var half:=_path_half(int(path.orientation_deg),str(path.definition_id))
	var dx:=maxf(0.0,offset.x-half.x);var dz:=maxf(0.0,offset.y-half.y)
	var radius:=_record_radius(building)+1.0
	return dx*dx+dz*dz<radius*radius

func _paths_touch(a:Dictionary,b:Dictionary)->bool:
	if not Footpath.is_route(str(a.definition_id)) or not Footpath.is_route(str(b.definition_id)):return false
	var offset:=_site_offset(float(a.lat),float(a.lon),float(b.lat),float(b.lon)).abs()
	var boundary:=_path_half(int(a.orientation_deg),str(a.definition_id))+_path_half(int(b.orientation_deg),str(b.definition_id))
	# Adjacent rectangles touch a shared edge, not merely one diagonal corner.
	# 2cm overlap epsilon accounts for local floating projection; gaps <=20cm
	# are considered connected. No interior overlaps are accepted.
	if offset.x<boundary.x-Footpath.INTERSECTION_EPS_M and offset.y<boundary.y-Footpath.INTERSECTION_EPS_M:return false
	return (absf(offset.x-boundary.x)<=Footpath.EDGE_TOLERANCE_M and boundary.y-offset.y>=.35) or (absf(offset.y-boundary.y)<=Footpath.EDGE_TOLERANCE_M and boundary.x-offset.x>=.35)

func _path_neighbors_at(a:Dictionary,operational_only:bool=false,exclude:String="")->Array:
	var ids:Array=[]
	for id in _overlap_candidates(float(a.lat),float(a.lon),_occupied_cells,_records):
		var row:Dictionary=_records[id]
		if str(id)==exclude or not Footpath.is_route(str(row.definition_id)) or row.status=="cancelled" or (operational_only and not is_operational(str(id))):continue
		if _paths_touch(a,row):ids.append(str(id))
	ids.sort()
	return ids

func path_connectivity(id:String)->Dictionary:
	if not _records.has(id) or not Footpath.is_route(str(_records[id].definition_id)) or _records[id].status=="cancelled":return {}
	var row:Dictionary=_records[id]
	var neighbors:=_path_neighbors_at(row,false,id)
	var completed:=_path_neighbors_at(row,true,id)
	var connected:Dictionary={}
	# This is a derived local geometric graph, never transport simulation.
	if is_operational(id):
		var open:Array=[id];connected[id]=true;var cursor:=0
		while cursor<open.size() and open.size()<=MAX_INSTANCES:
			var current:String=str(open[cursor]);cursor+=1
			for next in _path_neighbors_at(_records[current],true,current):
				if not connected.has(next):connected[next]=true;open.append(next)
	return {"adjacent":neighbors,"maintained_neighbors":completed,"operational_component_size":connected.size(),"operational":is_operational(id)}

# A short-lived graph for one workday or inspection. Each positive shared
# edge has one crossing at its midpoint. A segment is a convex rectangle,
# so the straight line between any two of its crossings stays on the route.
class CommuteGraph extends AStar2D:
	const PATH_SPEED:=1.25
	const ROAD_SPEED:=1.5
	# A deliberately abstract peak workday pulse, not physical traffic
	# throughput: eight named commute offers per maintained metre of width.
	const OFFERS_PER_METRE:=8
	const MAX_WORK_TRIPS:=256
	const MAX_ROUTE_CACHE:=1024
	const MAX_CONGESTION_MULTIPLIER:=2.0
	var entrances:Dictionary={}
	var exits:Dictionary={}
	var speeds:Dictionary={}
	var route_edges:Dictionary={}
	var route_capacities:Dictionary={}
	var route_load:Dictionary={}
	var demand_trips:=0
	var results:Dictionary={}

	func _estimate_cost(a:int,b:int)->float:
		return get_point_position(a).distance_to(get_point_position(b))/Footpath.Paved.MAX_SPEED

	func _free_flow_cost(a:int,b:int)->float:
		return get_point_position(a).distance_to(get_point_position(b))/float(speeds[a].get(b,1.0))

	func _congestion_multiplier(route:String)->float:
		var capacity:=int(route_capacities.get(route,0))
		if capacity<=0:return 1.0
		var utilization:=float(route_load.get(route,0))/float(capacity)
		return minf(MAX_CONGESTION_MULTIPLIER,1.0+maxf(0.0,utilization-1.0)*0.5)

	func _compute_cost(a:int,b:int)->float:
		return _free_flow_cost(a,b)*_congestion_multiplier(str(route_edges[a].get(b,"")))

	func vertex(point:Vector2)->int:
		var id:=get_point_count()
		add_point(id,point)
		speeds[id]={}
		route_edges[id]={}
		return id

	func attach(id:String,rect:Dictionary,crossing:int)->void:
		if not exits.has(id):
			var center:=Vector2(rect.x+rect.width*0.5,rect.z+rect.depth*0.5)
			# Separate nodes prevent using a building as a public shortcut.
			exits[id]=vertex(center)
			entrances[id]=vertex(center)
		connect_points(exits[id],crossing,false)
		connect_points(crossing,entrances[id],false)

	func link(crossings:Array,speed:float,route:String="",capacity:int=0)->void:
		if not route.is_empty():route_capacities[route]=capacity
		for i in crossings.size():
			var a:int=crossings[i]
			for j in i:
				var b:int=crossings[j]
				connect_points(a,b)
				speeds[a][b]=speed
				speeds[b][a]=speed
				route_edges[a][b]=route
				route_edges[b][a]=route

	func _route_summary(home:String,work:String,track_routes:bool=false)->Dictionary:
		if home==work or not exits.has(home) or not entrances.has(work):return {}
		var key:=Vector2i(exits[home],entrances[work])
		if results.has(key):return results[key]
		var path:=get_id_path(key.x,key.y)
		var result:Dictionary={}
		if path.size()>=4:
			var cost:=0.0
			var free_flow:=0.0
			var length:=0.0
			var routes:Dictionary={}
			for i in range(1,path.size()):
				var a:=path[i-1];var b:=path[i]
				length+=get_point_position(a).distance_to(get_point_position(b))
				free_flow+=_free_flow_cost(a,b)
				cost+=_compute_cost(a,b)
				var route:String=route_edges[a].get(b,"")
				if track_routes and not route.is_empty():routes[route]=true
			result={"distance_m":length,"cost":cost,"free_flow_cost":free_flow,"segments":path.size()-3}
			if track_routes:result["routes"]=routes.keys()
		# Existing commute matching considers only a bounded neighborhood
		# of offers, and the cache no longer grows with all possible pairs.
		if results.size()<MAX_ROUTE_CACHE:results[key]=result
		return result

	# Freeze all free-flow route choices for the initially offered named
	# shifts. Counting in one separate pass avoids order-dependent loads.
	# Each offer contributes at most once per traversed physical segment.
	func set_work_demand(trips:Array)->bool:
		if trips.size()>MAX_WORK_TRIPS:return false
		var seen:Dictionary={}
		for trip in trips:
			if not trip is Dictionary or not trip.get("person") is String or str(trip.person).is_empty() or seen.has(trip.person) or not trip.get("home") is String or not trip.get("work") is String or not (trip.get("direct") is int or trip.get("direct") is float) or not is_finite(float(trip.direct)) or float(trip.direct)<0.0:return false
			seen[trip.person]=true
		route_load.clear();results.clear();demand_trips=0
		var incoming:Dictionary={}
		for trip in trips:
			var summary:=_route_summary(trip.home,trip.work,true)
			if summary.is_empty() or float(summary.cost)>=float(trip.direct):continue
			demand_trips+=1
			for route in summary.routes:incoming[route]=int(incoming.get(route,0))+1
		route_load=incoming;results.clear()
		return true

	func demand_view()->Dictionary:
		var rows:Array=[]
		var ids:=route_load.keys();ids.sort()
		for id in ids:
			rows.append({"route_id":id,"offered_commutes":int(route_load[id]),"pulse_capacity":int(route_capacities[id]),"estimated_multiplier":_congestion_multiplier(str(id))})
		return {"routed_offers":demand_trips,"segments":rows,"basis":"initial named work offers; estimated pedestrian commute pulse"}

	func estimate(home:String,work:String,direct:float)->Dictionary:
		if not is_finite(direct) or direct<=0.0:return {}
		var summary:=_route_summary(home,work)
		if summary.is_empty() or float(summary.cost)>=direct:return {}
		var result:Dictionary=summary.duplicate()
		result["saving_pct"]=100.0*(1.0-float(summary.cost)/direct)
		result["congestion_penalty_pct"]=maxf(0.0,100.0*(float(summary.cost)/maxf(float(summary.free_flow_cost),0.000001)-1.0))
		return result

func commute_graph(endpoints:Dictionary)->CommuteGraph:
	if not tile_placement_enabled() or endpoints.size()<2:return null
	var routes:Dictionary={}
	for id in _records:
		var row:Dictionary=_records[id]
		if Footpath.is_route(row.definition_id) and is_operational(id) and Tiles.valid_rectangle(row.get("tiles")):
			routes[id]=[]
	if routes.is_empty():return null
	var rows:Array=routes.keys();rows.sort()
	var endpoint_ids:Array=endpoints.keys();endpoint_ids.sort()
	for id in endpoint_ids:
		if not _records.has(id):continue
		var row:Dictionary=_records[id]
		if row.status!="cancelled" and not Footpath.is_route(row.definition_id) and Tiles.valid_rectangle(row.get("tiles")):rows.append(id)
	var graph:=CommuteGraph.new()
	# Index west and north edges, then join east and south edges once.
	for axis in 2:
		var starts:Dictionary={}
		for id in rows:
			var t:Dictionary=_records[id].tiles
			var near:=int(t.x if axis==0 else t.z)
			if not starts.has(near):starts[near]=[]
			starts[near].append(id)
		for id in rows:
			var a:Dictionary=_records[id].tiles
			var far:=int(a.x+a.width if axis==0 else a.z+a.depth)
			for other in starts.get(far,[]):
				if not routes.has(id) and not routes.has(other):continue
				var b:Dictionary=_records[other].tiles
				var low:=maxi(a.z,b.z) if axis==0 else maxi(a.x,b.x)
				var high:=mini(a.z+a.depth,b.z+b.depth) if axis==0 else mini(a.x+a.width,b.x+b.width)
				if high<=low:continue
				var mid:=(low+high)*0.5
				var node:=graph.vertex(Vector2(far,mid) if axis==0 else Vector2(mid,far))
				if routes.has(id):routes[id].append(node)
				else:graph.attach(id,a,node)
				if routes.has(other):routes[other].append(node)
				else:graph.attach(other,b,node)
	if graph.exits.size()<2:return null
	for id in routes:
		var route:Dictionary=_records[id]
		var width:=mini(int(route.tiles.width),int(route.tiles.depth))
		var capacity:=maxi(1,floori(float(width*CommuteGraph.OFFERS_PER_METRE)*float(route.condition)/MAX_CONDITION))
		graph.link(routes[id],Footpath.speed_for(str(route.definition_id)),str(id),capacity)
	return graph

func path_layout_revision()->int:return _path_layout_revision

func snap_path_site(lat:float,lon:float,orientation:Variant,definition_id:String=Footpath.ID)->Dictionary:
	var unsnapped:={"lat":lat,"lon":lon,"snapped":false,"source_id":"","distance_m":0.0}
	if not Footpath.is_route(definition_id) or not _defs.has(definition_id) or not _coord_valid(lat,lon) or not valid_orientation(orientation) or not _world.has_method("geodesic"):return unsnapped
	var target:=_path_half(int(orientation),definition_id)
	var best:=Footpath.SNAP_RADIUS_M+0.000001
	var best_key:=""
	var result:=unsnapped
	# Broad-phase bucket query; prefilter to ~20m before considering four
	# deterministic edge-centre candidates for an occupied path.
	for id in _overlap_candidates(lat,lon,_occupied_cells,_records):
		var row:Dictionary=_records[id]
		if not Footpath.is_route(str(row.definition_id)) or row.status=="cancelled":continue
		if float(_world.distance_m(lat,lon,row.lat,row.lon))>_path_half(int(row.orientation_deg),str(row.definition_id)).length()+target.length()+Footpath.SNAP_RADIUS_M:continue
		var half:=_path_half(int(row.orientation_deg),str(row.definition_id))+target
		for i in range(4):
			var shift:Vector2=[Vector2(half.x,0),Vector2(-half.x,0),Vector2(0,half.y),Vector2(0,-half.y)][i]
			var geo:Array=_world.geodesic(row.lat,row.lon,float(shift.x),float(shift.y))
			if geo.size()!=2 or not _coord_valid(float(geo[0]),float(geo[1])):continue
			var dist:=float(_world.distance_m(lat,lon,float(geo[0]),float(geo[1])))
			var candidate_key:="%s:%d"%[id,i]
			if dist>Footpath.SNAP_RADIUS_M or dist>best or (is_equal_approx(dist,best) and not best_key.is_empty() and candidate_key>=best_key):continue
			best=dist;best_key=candidate_key
			result={"lat":float(geo[0]),"lon":float(geo[1]),"snapped":true,"source_id":str(id),"distance_m":dist}
	return result

func _missing(requirements:Dictionary)->Dictionary:
	var lacking:Dictionary={}
	for k in requirements:
		var deficit:=int(requirements[k])-int(_stock.available(k))
		if deficit>0:lacking[k]=deficit
	return lacking

## A modeled woodland or local margin; the ordinary vegetation survey
## separately verifies a cleared footprint and stock must still be gathered.
func _woodland_margin(lat:float,lon:float,day:int,sample:Dictionary)->bool:
	if sample.get("water","none")=="none" and (int(sample.get("biome",-1)) in [1,2,3] or int(sample.get("landform_id",0)) in [4,5,6,7] or int(sample.get("forest_id",0))>0):return true
	if not _world.has_method("geodesic"):return false
	for dir in [Vector2(32,0),Vector2(-32,0),Vector2(0,32),Vector2(0,-32)]:
		var pt:Array=_world.geodesic(lat,lon,dir.x,dir.y)
		if pt.size()!=2:continue
		var adjacent:Dictionary=_world.sample(pt[0],pt[1],day)
		if adjacent.get("water","none")=="none" and (int(adjacent.get("biome",-1)) in [1,2,3] or int(adjacent.get("landform_id",0)) in [4,5,6,7] or int(adjacent.get("forest_id",0))>0):return true
	return false

## Exact read-only construction design options; no user-supplied quantities.
func construction_material_plan(definition_id:String,plan_id:String=MaterialPlans.STANDARD)->Dictionary:
	if _stock==null or not _defs.has(definition_id):return {}
	var plan:=MaterialPlans.details(_defs[definition_id],plan_id)
	if plan.is_empty():return {}
	for stage in plan.stages:
		if not _valid_requirements(stage.materials,_stock):return {}
	return plan

func construction_material_options(definition_id:String)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if not _defs.has(definition_id) or _stock==null:return out
	for row in MaterialPlans.options(_defs[definition_id]):
		if not construction_material_plan(definition_id,str(row.id)).is_empty():out.append(row)
	return out

func construction_upgrade_effects(techs:Array)->Dictionary:
	var source:=""
	if Upgrades.ORGANIZATION in techs and Upgrades.MECHANIZATION not in techs:
		var ids:Array=_records.keys();ids.sort()
		for id in ids:
			var row:Dictionary=_records[id]
			if str(row.definition_id) in Upgrades.TRAINING_IDS and row.has("training_completed_day") and is_operational(id):
				source=id;break
	return {"speed_pct":Upgrades.speed(techs,not source.is_empty()),"material_pct":Upgrades.efficiency(techs),"salvage_pct":Upgrades.salvage(techs),"training_source":source}

func upgraded_placement_definition(id:String,w:Variant,d:Variant,techs:Array,plan:String=MaterialPlans.STANDARD)->Dictionary:
	var definition:=placement_definition(id,w,d)
	if definition.is_empty():return {}
	var effects:=construction_upgrade_effects(techs)
	var chosen:=MaterialPlans.details(definition,plan)
	if chosen.is_empty():return {}
	for i in definition.stages.size():
		definition.stages[i].materials=Upgrades.materials(chosen.stages[i].materials,effects.material_pct)
	definition["construction_efficiency"]=effects
	return definition

func _stage_materials(record:Dictionary,definition:Dictionary,index:int)->Dictionary:
	return Upgrades.materials(MaterialPlans.requirements(definition,str(record.get("material_plan",MaterialPlans.STANDARD)),index),int(record.get("construction_upgrade",{}).get("material_pct",0)))

func assess(definition_id:String,lat:float,lon:float,day:int,techs:Array=[],era:String="Stone Age",orientation_deg:Variant=0,material_plan:String=MaterialPlans.STANDARD,plot_width:Variant=0,plot_depth:Variant=0)->Dictionary:
	return _assess_excluding(definition_id,lat,lon,day,techs,era,orientation_deg,material_plan,"",plot_width,plot_depth)

# Public placement never accepts an exclusion. Only the in-place appearance
# transaction can bypass collision with its *own* identical reserved plot.
## Presentation-only metrics copied from the same authoritative site survey.
## Null means unavailable; never publish INF/NaN or imply a measured zero.
func _survey_number(value:Variant,minimum:float=-INF,maximum:float=INF)->Variant:
	if not (value is int or value is float) or not is_finite(float(value)) or float(value)<minimum or float(value)>maximum:return null
	return float(value)

func _assess_excluding(definition_id:String,lat:float,lon:float,day:int,techs:Array,era:String,orientation_deg:Variant,material_plan:String,ignored_instance_id:String,plot_width:Variant=0,plot_depth:Variant=0)->Dictionary:
	if not valid_orientation(orientation_deg):return _result(false,"invalid_orientation",{"result":"prohibited","blockers":["invalid_orientation"]})
	if not _defs.has(definition_id) or _world==null or not _coord_valid(lat,lon) or day<0 or day>SAFE_NUMBER:
		return _result(false,"invalid_definition_or_location",{"result":"prohibited","blockers":["invalid_definition_or_location"]})
	var d:Dictionary=placement_definition(definition_id,plot_width,plot_depth)
	if d.is_empty():return _result(false,"invalid_plot_dimensions",{"result":"prohibited","blockers":["Plots require sides from %d to %d integer tiles"%[Plots.minimum(definition_id),Plots.maximum(definition_id)]]})
	var tile:Dictionary={}
	if Tiles.enabled(_world) and (ignored_instance_id.is_empty() or _records.get(ignored_instance_id,{}).has("tiles")):
		var snapped:=Tiles.snap(_world,lat,lon,Tiles.dimensions(d,int(orientation_deg)))
		if snapped.is_empty():return _result(false,"outside_tile_map",{"result":"prohibited","blockers":["Footprint extends outside world"]})
		lat=snapped.lat;lon=snapped.lon;tile=snapped.tiles
		var quarter:bool=int(orientation_deg) in [90,270]
		d.site_width_m=float(tile.depth if quarter else tile.width);d.site_depth_m=float(tile.width if quarter else tile.depth)
	var selected_plan:Dictionary={}
	var first_materials:Dictionary=d.stages[0].materials
	if material_plan!=MaterialPlans.STANDARD:
		selected_plan=construction_material_plan(definition_id,material_plan)
		if selected_plan.is_empty():return _result(false,"invalid_material_plan",{"result":"prohibited","blockers":["unapproved material plan for this blueprint"]})
		var plan_tech:String=str(selected_plan.get("required_tech",""))
		if not plan_tech.is_empty() and plan_tech not in techs:return _result(false,"material_plan_research_required",{"result":"prohibited","blockers":["Research Adobe material preparation before selecting prepared brick walls"]})
		first_materials=selected_plan.stages[0].materials
	var effects:=construction_upgrade_effects(techs)
	first_materials=Upgrades.materials(first_materials,int(effects.material_pct))
	var dims:=_site_dimensions(d,int(orientation_deg))
	var radius:=_radius(d)
	var site:Dictionary=Footpath.assess_site(_world,lat,lon,int(orientation_deg),day,definition_id) if Footpath.is_route(definition_id) else (_plot_site(lat,lon,float(dims[0]),float(dims[1]),day) if Plots.is_plot(definition_id) else _world.assess_site(lat,lon,radius*2.0,day))
	var sample:Dictionary=_world.sample(lat,lon,day)
	var blockers:Array[String]=[]
	var cautions:Array[String]=[]
	if Footpath.is_route(definition_id) and site.has("path_error"):blockers.append(str(site.path_error))
	if tile_placement_enabled() and StorageBuildings.CoastalDepot.has(definition_id) and not StorageBuildings.CoastalDepot.Coast.shore_access(_world,lat,lon,160.0):blockers.append("requires actual dry marine shore within 160 m")
	if tile_placement_enabled() and LocalMerchant.riverside(definition_id) and not LocalMerchant.shore_access(_world,lat,lon):blockers.append("requires real dry river-bank approach within 96 m")
	if not is_finite(float(sample.get("height",INF))):blockers.append("invalid terrain elevation")
	if bool(site.get("submerged",true)):blockers.append("footprint crosses water")
	if not is_finite(float(site.get("slope_degrees",INF))) or float(site.get("slope_degrees",INF))<0 or float(site.get("slope_degrees",INF))>float(d.max_slope_deg):blockers.append("slope exceeds "+str(d.max_slope_deg)+" degrees")
	var needed:String=d.era
	if not camp_center.is_empty():
		needed=preload("res://game/scripts/settler_camp.gd").required(d,ERA_ORDER,_world.has_method("virtual_contract") and _world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"])
		if _world.distance_m(lat,lon,camp_center[0],camp_center[1])<radius+1.5:blockers.append("Keep the settlement marker clear")
	if ERA_ORDER.find(era)<ERA_ORDER.find(needed):blockers.append("requires "+needed)
	for t in d.techs:
		if t not in techs:blockers.append("requires technology "+str(t))
	if _research_gates.has(definition_id) and "research."+str(_research_gates[definition_id]) not in techs:blockers.append("requires research "+str(_research_gates[definition_id]).replace("_"," ").capitalize())
	var moisture:=float(site.get("max_moisture",sample.get("soil_moisture",sample.get("moisture",0.5))))
	var climate=sample.get("climate",{})
	if str(site.get("result","prohibited"))=="prohibited":blockers.append("terrain prohibits construction")
	match str(d.site_rule):
		"drained":
			if moisture>0.82:blockers.append("saturated ground")
			elif moisture>0.67:cautions.append("damp ground may accelerate wear")
		"forest_edge":
			if not _woodland_margin(lat,lon,day,sample):blockers.append("requires woodland or nearby forest margin")
			if moisture>0.82:blockers.append("saturated woodland footing")
			elif moisture>0.67:cautions.append("damp woodland footing may accelerate wear")
		"dry":
			if moisture>0.70:blockers.append("dry workshop ground required" if d.role=="processing" else "earthen masonry requires dry ground")
			elif moisture>0.50:cautions.append("moist soil requires upkeep")
		"river_pebble_margin":
			if LooseGeometry.nearby_river_pebble(_world,lat,lon,day).is_empty():blockers.append("requires an actual reachable finite river pebble source within 96m")
			if moisture>0.82 or "waterlogged" in site.get("hazards",[]) or "flood exposure" in site.get("hazards",[]):blockers.append("saturated or currently flood-exposed sorting site")
			elif moisture>0.67:cautions.append("damp bank-side footing may accelerate wear")
		"reed_edge":
			if moisture>0.82:blockers.append("saturated footing")
			if float(site.get("water_distance_m",INF))>1000 and int(sample.get("biome",-1))!=11:cautions.append("far from freshwater reed habitat")
		"freshwater_margin":
			var fresh_distance:=float(site.get("water_distance_m",INF))
			if not is_finite(fresh_distance) or fresh_distance<0 or fresh_distance>1000:blockers.append("requires accessible freshwater margin")
			if moisture>0.82:blockers.append("saturated treatment facility footing")
			elif moisture>0.67:cautions.append("damp ground may accelerate wear")
		"wetland_edge":
			if int(sample.get("biome",-1))!=11 and float(site.get("water_distance_m",INF))>1000:blockers.append("requires wetland or freshwater margin")
			if moisture>0.92:blockers.append("unstable saturated footing")
			cautions.append("raised floor has limited flood protection")
	if ResearchSupport.FIELD_BIOMES.has(definition_id):
		var field_error:=ResearchSupport.site_error(definition_id,_world.sample_base(lat,lon,day))
		if not field_error.is_empty():blockers.append(field_error)
	if climate is Dictionary and bool(climate.get("storm",false)):cautions.append("storm exposure")
	for hazard in site.get("hazards",[]):
		var h:=str(hazard)
		if h not in cautions:cautions.append(h)
	if str(site.get("result","suitable"))=="conditional" and cautions.is_empty():cautions.append("terrain hazard assessment is conditional")
	if definition_id==HygieneCatalog.LATRINE and tile_placement_enabled():
		var latrine_error:=HygieneCatalog.latrine_site_error(_world,self,lat,lon,day,sample,site)
		if not latrine_error.is_empty():blockers.append(latrine_error)
		if camp_center.size()!=2 or _world.distance_m(lat,lon,float(camp_center[0]),float(camp_center[1]))>160.0:blockers.append("Latrine service must remain within local camp reach")
		# A new paid structure may not claim an old retired pit's space.
		# The older construction row remains preserved in all saves.
		for old in _records.values():
			if old.definition_id==HygieneCatalog.LATRINE and old.status in ["cancelled","demolished"] and int(old.stage_index)>0 and _world.distance_m(lat,lon,float(old.lat),float(old.lon))<8.0:
				blockers.append("Do not reuse a retired latrine pit");break
	var candidate:={"definition_id":definition_id,"lat":lat,"lon":lon,"orientation_deg":int(orientation_deg)}
	if not tile.is_empty():candidate["tiles"]=tile
	if Plots.is_plot(definition_id):candidate["plot_width"]=int(plot_width);candidate["plot_depth"]=int(plot_depth)
	for k in _overlap_candidates(lat,lon,_occupied_cells,_records):
		if k==ignored_instance_id:continue
		var a:Dictionary=_records[k]
		if str(a.status)=="cancelled":continue
		if _sites_overlap(candidate,a):
			blockers.append("overlaps "+str(a.id));break
	for k in _portable_destinations:
		if k!=ignored_instance_id and _sites_overlap(candidate,_portable_destinations[k]):
			blockers.append("reserved relocation destination "+str(k));break
	var decision:="prohibited" if not blockers.is_empty() else "conditional" if not cautions.is_empty() else "suitable"
	var result:Dictionary={"result":decision,"blockers":blockers,"cautions":cautions,"slope_degrees":float(site.get("slope_degrees",0)),"submerged":bool(site.get("submerged",false)),"material_shortage":_local_construction_missing(candidate,first_materials),"height_m":float(sample.get("height",0.0)),"soil":str(site.get("soil","unknown")),"landform":str(site.get("landform","terrain")),"site_rule":d.site_rule,"orientation_deg":int(orientation_deg),"site_width_m":float(dims[0]),"site_depth_m":float(dims[1])}
	# The existing placement verdict remains authoritative. These are exact
	# survey inputs, not a new placement heuristic or a promise of water supply.
	var surveyed_moisture:Variant=site.get("max_moisture",sample.get("soil_moisture",sample.get("moisture")))
	result["site_survey"]={"width_m":float(dims[0]),"depth_m":float(dims[1]),"area_m2":float(dims[0])*float(dims[1]),"tile_count":int(tile.width)*int(tile.depth) if not tile.is_empty() else null,"slope_deg":_survey_number(site.get("slope_degrees"),0.0,90.0),"slope_limit_deg":float(d.max_slope_deg),"elevation_m":_survey_number(sample.get("height")),"freshwater_distance_m":_survey_number(site.get("water_distance_m"),0.0),"ground_moisture_index":_survey_number(surveyed_moisture,0.0,1.0),"surface_water_crossing":site.get("submerged") if site.get("submerged") is bool else null,"site_rule":str(d.site_rule)}
	if effects.speed_pct>0 or effects.material_pct>0:
		result["construction_efficiency"]=effects
		result["stage_materials"]=first_materials.duplicate(true)
	if not tile.is_empty():
		result["tiles"]=tile;result["lat"]=lat;result["lon"]=lon
	if material_plan!=MaterialPlans.STANDARD:
		result["material_plan"]=material_plan
		result["material_plan_name"]=selected_plan.name
		result["stage_materials"]=first_materials.duplicate(true)
	if Footpath.is_route(definition_id):
		result["path_adjacency"]=_path_neighbors_at(candidate)
		result["path_maintained_adjacency"]=_path_neighbors_at(candidate,true)
	if _site_clearance_required:
		# Do not invite vegetation clearing where terrain, technology or occupied buildings already prohibit placement.
		if decision=="prohibited":
			result["vegetation"]={"ok":false,"status":"not_assessed","reason":"Resolve the other site blockers first","obstruction_count":0,"obstructions":[]}
		else:
			var assessment:Dictionary={"ok":false,"status":"unavailable","reason":"Authoritative vegetation source is not ready","obstruction_count":0,"obstructions":[]}
			if _site_clearance.is_valid():
				var raw=_site_clearance.call(lat,lon,float(dims[0]),float(dims[1]),day)
				if raw is Dictionary:assessment=raw
			result["vegetation"]=assessment
			if not bool(assessment.get("ok",false)):
				blockers.append(str(assessment.get("reason","Site clearance assessment unavailable")))
				result.result="prohibited"
				return _result(false,"site_clearance_unavailable",result)
			if not bool(assessment.get("clear",false)):
				cautions.append(str(assessment.get("reason","Standing vegetation must be cleared")))
				result.result="conditional"
				# This is NOT an accept-conditional checkbox override.
				return _result(false,"vegetation_clearance_required",result)
	return _result(decision!="prohibited","site_prohibited" if decision=="prohibited" else "",result)

func _plot_site(lat:float,lon:float,w:float,d:float,day:int)->Dictionary:
	var center:Dictionary=_world.sample(lat,lon,day)
	var nx:=maxi(1,ceili(w/10.0));var nz:=maxi(1,ceili(d/10.0))
	var wet:bool=center.get("water","none")!="none";var slope:=0.0;var moisture:=float(center.get("soil_moisture",center.get("moisture",.5)))
	var prior:Array=[]
	for z in range(nz+1):
		var row:Array=[]
		for x in range(nx+1):
			var geo:Array=_world.geodesic(lat,lon,(float(x)/nx-.5)*w,(float(z)/nz-.5)*d)
			var sample:Dictionary=_world.sample(geo[0],geo[1],day)
			var height:float=float(sample.get("height",INF))
			wet=wet or sample.get("water","none")!="none" or not is_finite(height)
			moisture=maxf(moisture,float(sample.get("soil_moisture",sample.get("moisture",.5))))
			if x>0:slope=maxf(slope,rad_to_deg(atan2(absf(height-float(row[-1])),w/nx)))
			if z>0:slope=maxf(slope,rad_to_deg(atan2(absf(height-float(prior[x])),d/nz)))
			row.append(height)
		prior=row
	return {"result":"prohibited" if wet else "suitable","submerged":wet,"slope_degrees":slope,"max_moisture":moisture,"soil":center.get("soil_type","unknown"),"landform":center.get("landform","terrain"),"water_distance_m":center.get("freshwater_distance_m",INF),"hazards":center.get("hazards",[])}
func _sum_crew(except_id:String="")->int:
	var n:=0
	if _stock.has_method("active_jobs"):
		for jid in _stock.active_jobs():
			var job:Dictionary=_stock.job(jid)
			n+=int(job.get("workers",0))
	for k in _records:
		if k!=except_id and (_records[k].status in ["planned","building","repairing"] or Portable.active(_records[k])):n+=int(_records[k].crew)
	return n

func place(definition_id:String,lat:float,lon:float,day:int,techs:Array=[],accept_conditional:bool=false,era:String="Stone Age",orientation_deg:Variant=0,material_plan:String=MaterialPlans.STANDARD,plot_width:Variant=0,plot_depth:Variant=0)->Dictionary:
	if pending_work() or day!=_day:return _result(false,"clock_busy_or_day_mismatch")
	if not _valid_techs(techs):return _result(false,"invalid_technology_list")
	if _records.size()>=MAX_INSTANCES:return _result(false,"building_record_capacity")
	var s:=assess(definition_id,lat,lon,day,techs,era,orientation_deg,material_plan,plot_width,plot_depth)
	if not s.ok:return s
	if s.result=="conditional" and not accept_conditional:return _result(false,"conditional_site_requires_confirmation",{"assessment":s})
	_serial+=1
	var id:="BUILD-%08d"%_serial
	_records[id]=_planned_record(id,definition_id,lat,lon,day,techs,era,orientation_deg,material_plan,plot_width,plot_depth,s)
	_index_occupation(id)
	return _result(true,"",{"instance":get_instance(id),"assessment":s})

func _planned_record(id:String,definition_id:String,lat:float,lon:float,day:int,techs:Array,era:String,orientation_deg:Variant,material_plan:String,plot_width:Variant,plot_depth:Variant,s:Dictionary)->Dictionary:
	if s.has("tiles"):lat=s.lat;lon=s.lon
	var row:Dictionary={"id":id,"definition_id":definition_id,"lat":lat,"lon":lon,"height_m":s.height_m,"created_day":day,"last_day":day,"status":"planned","stage_index":0,"stage_labor":0,"crew":mini(1,maxi(0,_crew_total-_sum_crew())),"condition":MAX_CONDITION,"repair_serial":0,"repair_active":false,"repair_labor":0,"repair_log":[],"receipt":"","blocker":"","cancelled_stage":-1,"cancelled_receipt_status":"","site_conditional":s.result=="conditional","orientation_deg":int(orientation_deg),"accepted_techs":techs.duplicate(),"construction_era":era}
	if s.has("construction_efficiency"):
		var effects:Dictionary=s.construction_efficiency
		row["construction_upgrade"]={"speed_pct":effects.speed_pct,"material_pct":effects.material_pct,"training_source":effects.training_source}
		row["labor_remainder"]=0
	if material_plan!=MaterialPlans.STANDARD:row["material_plan"]=material_plan
	if s.has("tiles"):row["tiles"]=s.tiles.duplicate(true)
	if automatic_construction:
		row["delivered_units"]=0;row["delivery_rows"]=[]
		if int(row.crew)==0:row["automatic_waiting"]=true
	if Plots.is_plot(definition_id):row["plot_width"]=int(plot_width);row["plot_depth"]=int(plot_depth)
	return row

func portable_view(id:String)->Dictionary:
	if not _records.has(id) or not PortableCatalog.has(str(_records[id].definition_id)):return {}
	var r:Dictionary=_records[id]
	if not Portable.active(r):return {"active":false,"phase":3,"moves":r.get("portable_moves",[]).size()}
	var m:Dictionary=r.portable_moves.back()
	var p:=Portable.phase(m,_record_definition(r))
	var fraction:=0.0 if int(p.phase)==0 else float(p.done)/float(p.required) if int(p.phase)==1 else 1.0
	var work_point:=[lerpf(float(m.from.lat),float(m.to.lat),fraction),lerpf(float(m.from.lon),float(m.to.lon),fraction)]
	return {"work_point":work_point,"active":true,"phase":p.phase,"done":p.done,"required":p.required,"origin":m.from.duplicate(true),"target":m.to.duplicate(true),"crew":int(r.crew),"can_cancel":m.work.is_empty(),"distance_m":float(m.distance_mm)/1000.0}

func portable_quote(id:String,lat:float,lon:float,day:int,techs:Array,era:String,orientation:Variant=0)->Dictionary:
	if pending_work() or day!=_day or not tile_placement_enabled() or not _valid_techs(techs) or era not in ERA_ORDER or not is_operational(id):return _result(false,"portable_requires_operational_tile_shelter")
	var r:Dictionary=_records[id]
	if not PortableCatalog.has(str(r.definition_id)) or not r.has("tiles") or r.get("portable_moves",[]).size()>=Portable.MAX_MOVES or _portable_destinations.size()>=Portable.MAX_ACTIVE:return _result(false,"portable_shelter_or_capacity_required")
	var a:=_assess_excluding(str(r.definition_id),lat,lon,day,techs,era,orientation,MaterialPlans.STANDARD,id)
	if not a.ok:return a
	var target:Dictionary=Portable.site({"lat":a.lat,"lon":a.lon,"height_m":a.height_m,"tiles":a.tiles,"orientation_deg":int(orientation),"site_conditional":a.result=="conditional"})
	var destination:=target.duplicate(true);destination["definition_id"]=r.definition_id
	if _sites_overlap(r,destination):return _result(false,"relocation_requires_distinct_nonoverlapping_destination")
	var m:=Portable.create(r,target,day,_world)
	if m.is_empty():return _result(false,"relocation_requires_reachable_dry_segment_within_96m")
	return _result(true,"",{"assessment":a,"move":m,"work_requirements":Portable.requirements(_record_definition(r),int(m.distance_mm))})

func request_portable_move(id:String,lat:float,lon:float,day:int,techs:Array,era:String,orientation:Variant=0,accept_conditional:bool=false)->Dictionary:
	var q:=portable_quote(id,lat,lon,day,techs,era,orientation)
	if not q.ok:return q
	if q.assessment.result=="conditional" and not accept_conditional:return _result(false,"conditional_site_requires_confirmation",{"assessment":q.assessment})
	var r:Dictionary=_records[id]
	if not r.has("portable_moves"):r["portable_moves"]=[]
	r.portable_moves.append(q.move)
	var target:Dictionary=q.move.to.duplicate(true);target["definition_id"]=r.definition_id
	_portable_destinations[id]=target
	r.crew=mini(1,maxi(0,_crew_total-_sum_crew(id)));r.blocker="packing requires willing builder"
	return _result(true,"",{"portable":portable_view(id)})

func cancel_portable_move(id:String)->Dictionary:
	if pending_work() or not _records.has(id) or not Portable.active(_records[id]):return _result(false,"no_pending_relocation")
	var r:Dictionary=_records[id]
	if not r.portable_moves.back().work.is_empty():return _result(false,"packed_relocation_must_resume_to_completion")
	r.portable_moves.pop_back()
	if r.portable_moves.is_empty():r.erase("portable_moves")
	_portable_destinations.erase(id);r.crew=0;r.blocker=""
	return _result(true)

func _work_portable(r:Dictionary,d:Dictionary,day:int)->void:
	# Relocation cannot use legacy anonymous work even in a direct fixture.
	if _named_workday!=day or int(_named_crew_caps.get(str(r.id),0))<1 or int(r.crew)<1:r.blocker="assign willing builder";return
	var m:Dictionary=r.portable_moves.back()
	var p:=Portable.phase(m,d)
	if p.phase==1 and not Portable.dry_route(_world,m.from,m.to,day):r.blocker="local dry route obstructed; waiting";return
	if p.phase==2:
		var a:=_assess_excluding(str(r.definition_id),float(m.to.lat),float(m.to.lon),day,r.accepted_techs,str(r.construction_era),int(m.to.orientation_deg),MaterialPlans.STANDARD,str(r.id))
		if not a.ok or absf(float(a.get("height_m",INF))-float(m.to.height_m))>.05 or (a.result=="conditional" and not bool(m.to.site_conditional)):r.blocker="destination not suitable; waiting";return
	if not Portable.advance(m,d,day):return
	# Preserve condition except for normal elapsed wear; never restore to new.
	r.condition=maxi(0,int(r.condition)-int(d.wear_per_day))
	r.blocker=""
	if m.completed_day==day:
		_unindex_occupation(str(r.id))
		for k in m.to:r[k]=m.to[k].duplicate(true) if m.to[k] is Dictionary else m.to[k]
		_portable_destinations.erase(str(r.id))
		_index_occupation(str(r.id));r.crew=0

func get_instance(id:String)->Dictionary:return _records.get(id,{}).duplicate(true)

## Scalar projection for frame-rate status displays. Unlike list_instances(),
## this neither allocates a record array nor copies any mutable record data.
func instance_count(include_cancelled:bool=false)->int:
	if include_cancelled:return _records.size()
	var count:=0
	for id in _records:
		if _records[id].status!="cancelled":count+=1
	return count

## Compact insertion-order UI selector. Full construction records remain
## available on explicit selection; do not copy material history or per-site
## definition bills merely to populate labels on every workshop refresh.
func building_choice_rows()->Array:
	var out:Array=[]
	for r in _records.values():
		if r.status=="cancelled":continue
		out.append({"id":str(r.id),"definition_id":str(r.definition_id),"name":str(_defs[r.definition_id].name)})
	return out

## On-demand bounded planning overlay read. Spatial broad phase is exact
## for the existing metric world; no frame update or simulation scheduling.
func planning_sites(lat:float,lon:float,radius:float,ids:Array,unfinished:bool=false,role_filter:String="")->Dictionary:
	if _world==null or not _coord_valid(lat,lon) or not is_finite(radius) or radius<1 or radius>600 or ids.size()>128 or role_filter not in ["","shelter"] or (not role_filter.is_empty() and (unfinished or not ids.is_empty())):return {"rows":[],"truncated":false,"total":0}
	var near:Array=[];var count:=0
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			var r:Dictionary=_records[id]
			if r.status=="cancelled":continue
			if role_filter=="shelter":
				if housing_capacity_for_definition(str(r.definition_id))<=0:continue
			elif (unfinished and r.status not in ["planned","building","repairing"]) or (not unfinished and r.definition_id not in ids):continue
			# Service overlays must omit pre-gate timber exteriors before the
			# bounded nearest-set and total; construction/condition stay intact.
			if not unfinished and role_filter.is_empty() and r.definition_id==RawWaterCatalog.TIMBER_ID and not RawWaterCatalog.timber_admitted(self,r):continue
			if not unfinished and role_filter.is_empty() and Segmented.has(str(r.definition_id)) and not Segmented.admitted(self,r):continue
			if not unfinished and role_filter.is_empty() and RawWaterCatalog.ManualReceivers.has(str(r.definition_id)) and not RawWaterCatalog.ManualReceivers.admitted(self,r):continue
			var dist:=float(_world.distance_m(lat,lon,r.lat,r.lon))
			if not is_finite(dist) or dist>radius:continue
			count+=1
			var candidate:Array=[dist,str(id)]
			if near.size()==128 and not _view_nearer(candidate,near.back()):continue
			near.insert(near.bsearch_custom(candidate,_view_nearer),candidate)
			if near.size()>128:near.pop_back()
	var rows:Array=[]
	for pair in near:
		var r:Dictionary=_records[pair[1]]
		rows.append({"id":str(r.id),"definition_id":str(r.definition_id),"name":str(_defs[r.definition_id].name),"lat":float(r.lat),"lon":float(r.lon),"status":str(r.status),"crew":int(r.crew),"operational":is_operational(r.id)})
	return {"rows":rows,"truncated":count>128,"total":count}

## Explicit, bounded condition survey of completed or repairing local
## structures. Only their real reservations are colored; empty livestock
## plots still have structural condition, not necessarily an active service.
func planning_condition(lat:float,lon:float)->Dictionary:
	if not tile_placement_enabled() or not _coord_valid(lat,lon) or pending_work() or _stock==null or _stock.is_tick_pending():return {"ok":false}
	var nearest:Array=[];var count:=0;var untiled:=0;var moving:=0
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			var r:Dictionary=_records[id]
			if r.status not in ["complete","repairing"]:continue
			var dist:=float(_world.distance_m(lat,lon,r.lat,r.lon))
			if not is_finite(dist) or dist>400.0:continue
			if Portable.active(r):moving+=1;continue
			if not Tiles.valid_rectangle(r.get("tiles",{})):untiled+=1;continue
			count+=1
			var candidate:Array=[dist,str(id)]
			if nearest.size()==128 and not _view_nearer(candidate,nearest.back()):continue
			nearest.insert(nearest.bsearch_custom(candidate,_view_nearer),candidate)
			if nearest.size()>128:nearest.pop_back()
	var rows:Array=[]
	for pair in nearest:
		var r:Dictionary=_records[pair[1]];var d:Dictionary=_record_definition(r)
		var condition:=int(r.condition);var wear:=_daily_condition_wear(r)
		var repairing:bool=r.status=="repairing"
		var structural:bool=structurally_ready(str(r.id))
		var days_to_threshold:=0 if condition<MIN_OPERATIONAL_CONDITION else (condition-MIN_OPERATIONAL_CONDITION)/wear+1
		var missing:Dictionary={}
		var requirements:Dictionary={}
		var blocker:=str(r.get("blocker","")) if repairing else ""
		if condition<MAX_CONDITION or repairing:
			requirements=d.maintenance.duplicate()
			if not repairing or str(r.receipt).is_empty():missing=_missing(requirements)
			if not repairing:blocker=_repair_blocker(str(r.id))
		rows.append({"id":str(r.id),"definition_id":str(r.definition_id),"name":str(d.name),"lat":float(r.lat),"lon":float(r.lon),"status":str(r.status),"crew":int(r.crew),"operational":is_operational(str(r.id)),"structurally_ready":structural,"tiles":r.tiles.duplicate(),"condition":condition,"wear_per_day":wear,"conditional_site":bool(r.site_conditional),"days_to_threshold":-1 if repairing else days_to_threshold,"repair_materials":requirements,"shortage":missing,"repair_hours":maxi(8,int(d.stages[0].labor_hours)/4),"repair_hours_done":int(r.repair_labor),"repair_materials_reserved":repairing and not str(r.receipt).is_empty(),"blocker":blocker,"severity":1 if not structural else 2 if condition<=5000 else 3})
	return {"ok":true,"rows":rows,"total":count,"truncated":count>128,"untiled":untiled,"moving":moving,"operating_condition":MIN_OPERATIONAL_CONDITION}

## On-demand exact maintained adjacency for the local route planning layer.
## A single local broad phase covers 400m selected centers plus the longest
## possible touching pair (100m total half-length); no component traversal.
func planning_route_adjacency(lat:float,lon:float,ids:Array)->Dictionary:
	if not tile_placement_enabled() or not _coord_valid(lat,lon) or ids.size()>128:return {}
	var selected:Dictionary={}
	for id in ids:
		if not id is String or selected.has(id) or not _records.has(id):return {}
		var row:Dictionary=_records[id]
		if not Footpath.is_route(str(row.definition_id)) or row.status=="cancelled" or not Tiles.valid_rectangle(row.get("tiles",{})) or _world.distance_m(lat,lon,row.lat,row.lon)>400.0:return {}
		selected[id]=0
	var maintained:Array=[]
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			var row:Dictionary=_records[id]
			if not Footpath.is_route(str(row.definition_id)) or not is_operational(str(id)) or _world.distance_m(lat,lon,row.lat,row.lon)>520.0:continue
			if not Tiles.valid_rectangle(row.get("tiles",{})):return {}
			maintained.append(row)
	for id in selected:
		var row:Dictionary=_records[id];var a:Dictionary=row.tiles
		for other in maintained:
			if str(other.id)==id:continue
			var b:Dictionary=other.tiles
			# Integer-metre footprints cannot touch across a positive gap <=20cm.
			# Cheap inclusive AABB rejection leaves exact owner geometry as witness.
			if a.x+a.width<b.x or b.x+b.width<a.x or a.z+a.depth<b.z or b.z+b.depth<a.z:continue
			if _paths_touch(row,other):selected[id]=int(selected[id])+1
	return selected

# One existing 8m footpath segment is an explicit local planning threshold,
# not a simulation radius, walking guarantee or construction/logistics bonus.
const FRONTAGE_NEAR_M:=8

## Read-only district frontage for at most 128 nearest, physically complete,
## maintained tile sites within 400m. A single local broad phase contains
## even the largest supported footprint and all touching/nearby routes.
func planning_frontage(lat:float,lon:float)->Dictionary:
	if not tile_placement_enabled() or not _coord_valid(lat,lon):return {"ok":false}
	var near:Array=[];var routes:Array=[];var count:=0;var legacy_sites:=0;var legacy_routes:=0
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			var row:Dictionary=_records[id]
			if Footpath.is_route(str(row.definition_id)):
				if not is_operational(str(id)):continue
				if not Tiles.valid_rectangle(row.get("tiles",{})):
					# Old untiled reservations have no exact frontage witness.
					if _world.distance_m(lat,lon,row.lat,row.lon)<=2000.0:legacy_routes+=1
					continue
				routes.append(row);continue
			if not structurally_ready(str(id)):continue
			var distance:float=_world.distance_m(lat,lon,row.lat,row.lon)
			if not is_finite(distance) or distance>400.0:continue
			if not Tiles.valid_rectangle(row.get("tiles",{})):legacy_sites+=1;continue
			count+=1
			var candidate:Array=[distance,str(id)]
			if near.size()==128 and not _view_nearer(candidate,near.back()):continue
			near.insert(near.bsearch_custom(candidate,_view_nearer),candidate)
			if near.size()>128:near.pop_back()
	# Conservative union of selected reservations limits route candidates.
	# The 4096m local index covers center<=400m, max 2000m site sides,
	# 8m gap and max 100m road length without scanning all world districts.
	var left:=INF;var right:=-INF;var top:=INF;var bottom:=-INF
	for pair in near:
		var t:Dictionary=_records[pair[1]].tiles
		left=minf(left,float(t.x));right=maxf(right,float(t.x+t.width));top=minf(top,float(t.z));bottom=maxf(bottom,float(t.z+t.depth))
	var local_routes:Array=[]
	for row in routes:
		var t:Dictionary=row.tiles
		if t.x+t.width<left-FRONTAGE_NEAR_M or t.x>right+FRONTAGE_NEAR_M or t.z+t.depth<top-FRONTAGE_NEAR_M or t.z>bottom+FRONTAGE_NEAR_M:continue
		local_routes.append(row)
	var rows:Array=[]
	for pair in near:
		var row:Dictionary=_records[pair[1]];var a:Dictionary=row.tiles
		var grade:=1;var best_gap_sq:=FRONTAGE_NEAR_M*FRONTAGE_NEAR_M+1;var best_edge:=0;var best_id:=""
		for route in local_routes:
			var b:Dictionary=route.tiles
			var dx:=maxi(0,maxi(int(a.x-b.x-b.width),int(b.x-a.x-a.width)))
			var dz:=maxi(0,maxi(int(a.z-b.z-b.depth),int(b.z-a.z-a.depth)))
			if dx>FRONTAGE_NEAR_M or dz>FRONTAGE_NEAR_M:continue
			var gap_sq:=dx*dx+dz*dz
			if gap_sq>FRONTAGE_NEAR_M*FRONTAGE_NEAR_M:continue
			var edge:=0
			# Strict positive shared edge: a zero-gap corner does not count.
			if a.x+a.width==b.x or b.x+b.width==a.x:edge=maxi(edge,mini(int(a.z+a.depth),int(b.z+b.depth))-maxi(int(a.z),int(b.z)))
			if a.z+a.depth==b.z or b.z+b.depth==a.z:edge=maxi(edge,mini(int(a.x+a.width),int(b.x+b.width))-maxi(int(a.x),int(b.x)))
			var route_id:String=str(route.id)
			if edge>0:
				if grade<3 or edge>best_edge or (edge==best_edge and route_id<best_id):grade=3;best_edge=edge;best_gap_sq=0;best_id=route_id
			elif grade<3 and (gap_sq<best_gap_sq or (gap_sq==best_gap_sq and route_id<best_id)):grade=2;best_gap_sq=gap_sq;best_id=route_id
		rows.append({"id":str(row.id),"definition_id":str(row.definition_id),"name":str(_defs[row.definition_id].name),"lat":float(row.lat),"lon":float(row.lon),"status":str(row.status),"tiles":a.duplicate(true),"severity":grade,"route_id":best_id,"gap_m":sqrt(float(best_gap_sq)) if grade>1 else null,"shared_edge_m":best_edge})
	return {"ok":true,"rows":rows,"total":count,"truncated":count>128,"legacy_sites_omitted":legacy_sites,"legacy_routes_omitted_within_2km":legacy_routes,"proximity_limit_m":FRONTAGE_NEAR_M}

## Local zoning preflight. Uses the actual occupied-center index and exact
## tile rectangles; only completed usable dirt-road edges authorize frontage.
## It grants no building reservation and does not bypass the ordinary review.
func zoning_site_review(rect:Dictionary,day:int)->Dictionary:
	if not tile_placement_enabled() or not Tiles.valid_rectangle(rect) or rect.width>32 or rect.depth>32 or rect.x+rect.width>_world.side_length_m or rect.z+rect.depth>_world.side_length_m or day!=current_day() or pending_work() or _stock==null or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {"ok":false,"reason":"Invalid or unsettled zoning site."}
	var center:Array=_world.from_global_meters(float(rect.x)+float(rect.width)*.5,float(rect.z)+float(rect.depth)*.5)
	var best:=0;var road:=""
	for bucket in _local_center_buckets(center[0],center[1]):
		for id in bucket:
			var record:Dictionary=_records[id]
			if record.status=="cancelled":continue
			if not Tiles.valid_rectangle(record.get("tiles",{})):
				var pos:Array=_world.global_meters(record.lat,record.lon)
				var radius:=_record_radius(record)
				if pos.size()==2 and pos[0]+radius>rect.x and pos[0]-radius<rect.x+rect.width and pos[1]+radius>rect.z and pos[1]-radius<rect.z+rect.depth:return {"ok":false,"reason":"Legacy occupied site has no exact tile footprint."}
				continue
			var b:Dictionary=record.tiles
			if Tiles.overlaps(rect,b):return {"ok":false,"reason":"The zone crosses occupied or reserved construction tiles."}
			if not Footpath.is_road(str(record.definition_id)) or not is_operational(str(id)):continue
			var edge:=0
			if rect.x+rect.width==b.x or b.x+b.width==rect.x:edge=maxi(edge,mini(int(rect.z+rect.depth),int(b.z+b.depth))-maxi(int(rect.z),int(b.z)))
			if rect.z+rect.depth==b.z or b.z+b.depth==rect.z:edge=maxi(edge,mini(int(rect.x+rect.width),int(b.x+b.width))-maxi(int(rect.x),int(b.x)))
			if edge>best or (edge>0 and edge==best and str(id)<road):best=edge;road=str(id)
	# Never run thousands of terrain samples on an obvious frontage blocker.
	if best<=0:return {"ok":false,"reason":"A maintained dirt road must share a positive zone edge; paths, corner contact and planned roads do not count.","frontage_m":0}
	# 32×32 maximum. Sample tile centers plus grid corners for actual water
	# and local grade; this is a planning survey, not a building terrain/soil quote.
	var max_slope:=0.0;var heights:PackedFloat64Array=[]
	var width:=int(rect.width);var depth:=int(rect.depth)
	for z in range(depth+1):
		for x in range(width+1):
			var geo:Array=_world.from_global_meters(float(rect.x+x),float(rect.z+z))
			var sample:Dictionary=_world.sample(float(geo[0]),float(geo[1]),day)
			if sample.get("water")!="none" or not is_finite(float(sample.get("height",INF))):return {"ok":false,"reason":"Water, invalid terrain or world edge in the selected zone."}
			var h:=float(sample.height)
			if x>0:max_slope=maxf(max_slope,rad_to_deg(atan(absf(h-heights[-1]))))
			if z>0:max_slope=maxf(max_slope,rad_to_deg(atan(absf(h-heights[(z-1)*(width+1)+x]))))
			heights.append(h)
	for z in depth:
		for x in width:
			var geo:Array=_world.from_global_meters(float(rect.x+x)+.5,float(rect.z+z)+.5)
			var sample:Dictionary=_world.sample(float(geo[0]),float(geo[1]),day)
			if sample.get("water")!="none" or not is_finite(float(sample.get("height",INF))):return {"ok":false,"reason":"Water or invalid tile center in the selected zone."}
			var h:=float(sample.height)
			for k in [z*(width+1)+x,z*(width+1)+x+1,(z+1)*(width+1)+x,(z+1)*(width+1)+x+1]:
				max_slope=maxf(max_slope,rad_to_deg(atan(absf(h-heights[k])*sqrt(2.0))))
	if max_slope>12.0:return {"ok":false,"reason":"Selected land exceeds the 12° zone planning grade limit.","max_slope":max_slope,"frontage_m":best}
	return {"ok":true,"frontage_m":best,"road_id":road,"max_slope":max_slope}

## Explicit clipboard capture (not a periodic render query). Only compact,
## current tile geometry is returned; records with partial footprint or
## active relocation must be resolved instead of silently omitted.
func blueprint_selection(bounds:Dictionary,limit:int)->Dictionary:
	if not tile_placement_enabled() or not Tiles.valid_rectangle(bounds) or limit<1 or limit>24:return _result(false,"Invalid bounded selection")
	var rows:Array=[]
	for r in _records.values():
		if r.status=="cancelled":continue
		if not r.has("tiles"):
			# Legacy pre-lattice records may still exist on a compatible save.
			# Do not silently omit one crossing the requested district.
			var pos:Array=_world.global_meters(r.lat,r.lon)
			if pos.size()==2:
				var radius:=_record_radius(r)
				if pos[0]+radius>bounds.x and pos[0]-radius<bounds.x+bounds.width and pos[1]+radius>bounds.z and pos[1]-radius<bounds.z+bounds.depth:return _result(false,"Selection crosses a legacy building without an exact tile footprint. Copy a tile-based area instead.")
			continue
		var t:Dictionary=r.tiles
		if not Tiles.overlaps(t,bounds):continue
		if t.x<bounds.x or t.z<bounds.z or t.x+t.width>bounds.x+bounds.width or t.z+t.depth>bounds.z+bounds.depth:return _result(false,"A building crosses the selection edge. Adjust the two corners.")
		if Portable.active(r):return _result(false,"A moving portable building cannot be copied until relocation finishes.")
		if rows.size()>=limit:return _result(false,"Selection exceeds %d building blueprints. Select a smaller district."%limit)
		rows.append({"definition_id":str(r.definition_id),"x":int(t.x-bounds.x),"z":int(t.z-bounds.z),"width":int(t.width),"depth":int(t.depth),"orientation_deg":int(r.orientation_deg),"material_plan":str(r.get("material_plan",MaterialPlans.STANDARD)),"plot_width":int(r.get("plot_width",0)),"plot_depth":int(r.get("plot_depth",0))})
	return _result(true,"",{"rows":rows})

func list_instances(include_cancelled:bool=false)->Array:
	var out:Array=[]
	for k in _records:
		if include_cancelled or _records[k].status!="cancelled":out.append(_records[k].duplicate(true))
	return out

## Local view bindings must refer to the exact configured owners, not merely
## equal seeds or another ledger with the same catalog. This exposes only
## identity predicates and an ephemeral epoch, never a mutable owner handle.
func view_binding_revision()->int:return _view_binding_revision

func matches_view_world(world)->bool:
	return world!=null and _world==world and _world_seed==int(world.world_seed) and not _defs.is_empty()

func matches_view_production(production)->bool:
	return production!=null and _stock==production and matches_view_world(_world)

## Read-only scalar projection of current noncancelled construction records.
## No stock receipts, stage requirements, history, mutable dictionaries or owner handles.
func _building_view_row(r:Dictionary)->Dictionary:
	var out:={"id":str(r.id),"definition_id":str(r.definition_id),"status":str(r.status),"condition":int(r.condition),"lat":float(r.lat),"lon":float(r.lon),"height_m":float(r.height_m),"orientation_deg":int(r.orientation_deg)}
	# Road projection caches the immutable surveyed construction-day roadbed.
	if Portable.active(r):out["portable_phase"]=portable_view(str(r.id)).phase
	if Footpath.is_road(str(r.definition_id)):out["created_day"]=int(r.created_day)
	if Plots.is_plot(str(r.definition_id)):out["plot_width"]=int(r.plot_width);out["plot_depth"]=int(r.plot_depth)
	return out

func building_view_rows()->Array:
	# Existing complete copy retained for diagnostics and compatibility.
	var out:Array=[]
	for r in _records.values():
		if r.status=="cancelled":continue
		out.append(_building_view_row(r))
	return out

func _view_nearer(a:Array,b:Array)->bool:
	return float(a[0])<float(b[0]) if float(a[0])!=float(b[0]) else str(a[1])<str(b[1])

## Local rendering uses the existing authoritative occupation broad phase.
## At radius <= 2000m, every Cartesian coordinate of a spherical center
## differs by <= its geodesic distance, strictly below the 4096m cell size.
## Thus 27 neighboring buckets conservatively cover date line, pole, and
## ordinary queries. The original exact distance and ID order still decide.
## No new index, no owner mutation, no full record projection before limiting.
func _local_center_buckets(lat:float,lon:float)->Array:
	var buckets:Array=[]
	if _world is SphereWorld:
		var at:=_occupation_cell(lat,lon)
		for z in range(-1,2):
			for y in range(-1,2):
				for x in range(-1,2):
					var key:=at+Vector3i(x,y,z)
					if _occupied_cells.has(key):buckets.append(_occupied_cells[key])
	else:
		# Preserve exact legacy behavior for non-metric fixtures/providers.
		buckets.append(_records)
	return buckets

func building_view_nearest(lat:float,lon:float,max_distance_m:float,limit:int,definition_ids:Array=[])->Array:
	# Generic caller-supplied filters remain capped; expanded internal
	# logistics must query its exact authoritative catalog, not bypass it.
	if definition_ids.size()>32:return []
	return _building_view_nearest(lat,lon,max_distance_m,limit,definition_ids)

func haul_building_view_nearest(lat:float,lon:float,max_distance_m:float,limit:int,include_depots:bool=false)->Array:
	# The caller cannot supply arbitrary IDs. These are the exact supported
	# local custody plans, optionally the existing depot catalog; spatial
	# and result row limits are unchanged. One scan even above 32 types.
	var ids:Array=BasketStorage.LOCAL_HAUL_ADDITIONS
	if include_depots:ids=HaulCatalog.IDS+ids
	return _building_view_nearest(lat,lon,max_distance_m,limit,ids)

func _building_view_nearest(lat:float,lon:float,max_distance_m:float,limit:int,definition_ids:Array)->Array:
	if _world==null or not _coord_valid(lat,lon) or not is_finite(max_distance_m) or max_distance_m<1 or max_distance_m>MAX_VIEW_RADIUS_M or limit<=0 or limit>MAX_VIEW_ROWS:return []
	var allowed:Dictionary={}
	for definition_id in definition_ids:allowed[definition_id]=true
	# Known metric owner, exact same center/radius/cap, no role filter.
	# The IDs/distances depend only on occupied centers, not construction
	# status/condition/crew. Project fresh scalar rows on every call; a
	# stationary camera never gets stale progress or appearance state.
	var reusable:bool=_world is SphereWorld and definition_ids.is_empty()
	var query_key:Array=[lat,lon,max_distance_m,limit] if reusable else []
	var nearest:Array=[]
	if reusable and _nearest_key==query_key:
		nearest=_nearest_candidates
	else:
		var buckets:=_local_center_buckets(lat,lon)
		# Keep at most the requested nearest IDs, even if a dense bucket
		# contains many buildings. Only selected scalar rows are copied.
		for bucket in buckets:
			for id in bucket:
				var row:Dictionary=_records[id]
				if row.status=="cancelled" or (not allowed.is_empty() and not allowed.has(row.definition_id)):continue
				var dist:=float(_world.distance_m(lat,lon,float(row.lat),float(row.lon)))
				if not is_finite(dist) or dist>max_distance_m:continue
				if nearest.size()==limit:
					var last:Array=nearest.back()
					if dist>float(last[0]) or (dist==float(last[0]) and str(id)>=str(last[1])):continue
				var candidate:Array=[dist,str(id)]
				nearest.insert(nearest.bsearch_custom(candidate,_view_nearer),candidate)
				if nearest.size()>limit:nearest.pop_back()
		if reusable:
			_nearest_key=query_key;_nearest_candidates=nearest
	var out:Array=[]
	for candidate in nearest:
		var result:=_building_view_row(_records[candidate[1]])
		result["distance_m"]=float(candidate[0])
		out.append(result)
	return out

## Wider virtual-world read-only structure markers, not a raised detailed
## mesh budget. The same authoritative occupation index covers local sectors.
## Bounded 15 km query includes corners of a sector-aligned 16 km square.
## The renderer still clips every marker to the actual square bounds.
const MAX_OVERVIEW_RADIUS_M:=15000.0
const MAX_OVERVIEW_ROWS:=256

func building_overview_nearest(lat:float,lon:float,max_distance_m:float,limit:int=MAX_OVERVIEW_ROWS)->Array:
	if _world==null or not _world is SphereWorld or not _coord_valid(lat,lon) or not is_finite(max_distance_m) or max_distance_m<1.0 or max_distance_m>MAX_OVERVIEW_RADIUS_M or limit<=0 or limit>MAX_OVERVIEW_ROWS:return []
	var at:=_occupation_cell(lat,lon)
	var reach:=ceili(max_distance_m/OCCUPATION_CELL_M)+1
	var nearest:Array=[]
	for z in range(-reach,reach+1):
		for y in range(-reach,reach+1):
			for x in range(-reach,reach+1):
				var cell:=at+Vector3i(x,y,z)
				if not _occupied_cells.has(cell):continue
				for id in _occupied_cells[cell]:
					var row:Dictionary=_records[id]
					if row.status=="cancelled" or Footpath.is_route(str(row.definition_id)):continue
					var dist:=float(_world.distance_m(lat,lon,float(row.lat),float(row.lon)))
					if not is_finite(dist) or dist>max_distance_m:continue
					if nearest.size()==limit:
						var last:Array=nearest.back()
						if dist>float(last[0]) or (dist==float(last[0]) and str(id)>=str(last[1])):continue
					var candidate:Array=[dist,str(id)]
					nearest.insert(nearest.bsearch_custom(candidate,_view_nearer),candidate)
					if nearest.size()>limit:nearest.pop_back()
	var out:Array=[]
	for candidate in nearest:
		var r:Dictionary=_records[candidate[1]]
		out.append({"id":str(r.id),"definition_id":str(r.definition_id),"status":str(r.status),"condition":int(r.condition),"lat":float(r.lat),"lon":float(r.lon),"height_m":float(r.height_m),"distance_m":float(candidate[0])})
	return out

func set_crew(id:String,count:int)->Dictionary:
	if pending_work() or not _records.has(id) or count<0 or count>MAX_CREW:return _result(false,"bad_crew_or_clock_busy")
	var r:Dictionary=_records[id]
	if r.status not in ["planned","building","repairing"] and not Portable.active(r):return _result(false,"not_under_work")
	if Portable.active(r) and count>1:return _result(false,"portable_single_builder_maximum")
	if _sum_crew(id)+count>_crew_total:return _result(false,"crew_capacity")
	r.crew=count
	r.erase("automatic_waiting")
	return _result(true)

## A priority change moves a *requested* position, never a named citizen.
## Only existing active construction, repair or portable projects can take
## part; the actual next-day volunteer selection is unchanged.
func _project_crew_limit(row:Dictionary)->int:
	if row.is_empty():return 0
	if Portable.active(row):return 1
	return MAX_CREW if row.status in ["planned","building","repairing"] else 0

func project_transfer_options(target_id:String)->Dictionary:
	var target:Dictionary=_records.get(target_id,{})
	var current:=int(target.get("crew",0));var maximum:=_project_crew_limit(target)
	if maximum==0 or current>=maximum:return _result(false,"This project cannot receive another requested worker.")
	if pending_work() or _stock.is_tick_pending():return _result(false,"Wait for the completed workday.")
	if _sum_crew()>_crew_total:return _result(false,"Invalid shared workforce allocation.")
	# Bounded compact projection; the oldest stable project IDs appear first.
	# At most 64 selectable donors even in a 1,024-record city.
	var donors:Array=[];var count:=0
	var ids:=_records.keys();ids.sort()
	for id in ids:
		if id==target_id:continue
		var row:Dictionary=_records[id]
		if _project_crew_limit(row)<=0 or int(row.crew)<=0:continue
		count+=1
		if donors.size()<64:donors.append({"id":str(id),"name":str(_defs[row.definition_id].name),"workers":int(row.crew)})
	return _result(true,"",{"day":_day,"target_id":target_id,"workers":current,"max_workers":maximum,"donors":donors,"donor_count":count})

func transfer_project_worker(source_id:String,target_id:String,expected_day:int,expected_source:int,expected_target:int)->Dictionary:
	if source_id==target_id or expected_day!=_day or pending_work() or _stock.is_tick_pending():return _result(false,"Project selection or completed day changed; review again.")
	var source:Dictionary=_records.get(source_id,{});var target:Dictionary=_records.get(target_id,{})
	var source_max:=_project_crew_limit(source);var target_max:=_project_crew_limit(target)
	if source_max<=0 or target_max<=0:return _result(false,"Only active local work projects may exchange a requested worker.")
	var from_count:=int(source.crew);var to_count:=int(target.crew)
	if from_count!=expected_source or to_count!=expected_target:return _result(false,"Project allocations changed; review again.")
	if from_count<=0 or from_count>source_max or to_count<0 or to_count>=target_max or _sum_crew()>_crew_total:return _result(false,"No valid worker transfer within shared capacity.")
	# All validation is complete before either field changes; no stock,
	# receipts, construction progress, budget or identity migration occurs.
	source.crew=from_count-1;target.crew=to_count+1;target.erase("automatic_waiting")
	return _result(true,"Moved one requested position; citizens still select willing shifts.",{"source_id":source_id,"target_id":target_id,"source_workers":from_count-1,"target_workers":to_count+1})

# One-tap project pause/resume does not reserve a named person. Resume
# rejoins automatic offers even when every ordinary requested slot is used.
func automatic_work_quote(id:String)->Dictionary:
	if pending_work() or _stock.is_tick_pending() or _named_workday>_day or int(_stock.clock)!=_calendar_offset+_day*24:return _result(false,"Wait for the completed workday.")
	var r:Dictionary=_records.get(id,{})
	if not automatic_construction or not r.has("delivered_units") or r.get("status") not in ["planned","building"] or Portable.active(r):return _result(false,"Select an active automatic construction project.")
	return _result(true,"",{"id":id,"day":_day,"crew":int(r.crew),"waiting":bool(r.get("automatic_waiting",false)),"enabled":automatic_work_requested(r)})

func set_automatic_work(id:String,enabled:bool,expected_day:int,expected_crew:int,expected_waiting:bool)->Dictionary:
	var q:=automatic_work_quote(id)
	if not q.ok:return q
	if expected_day!=_day or expected_crew!=int(q.crew) or expected_waiting!=bool(q.waiting):return _result(false,"Work allocation changed; review again.")
	var r:Dictionary=_records[id]
	if enabled!=bool(q.enabled):
		r.crew=0
		if enabled:r["automatic_waiting"]=true
		else:r.erase("automatic_waiting")
		r.blocker="Waiting for willing available citizens" if enabled else "Construction paused by player"
	return _result(true,"Construction resumed; eligible idle citizens will be offered work." if enabled else "Construction paused; delivered materials and progress remain held.")

func work_priority(id:String)->int:return int(_work_priorities.get(id,PRIORITY_NORMAL))
func has_work_priorities()->bool:return not _work_priorities.is_empty()

func _work_priority_active(id:String)->bool:
	if _records.has(id):return _project_crew_limit(_records[id])>0
	if not id.begins_with("BUILDJOB-"):return false
	var job:Dictionary=_stock.job(id)
	return not job.is_empty() and job.get("status","") in ["running","blocked_output"] and _records.has(str(job.get("station_instance","")))

func _prune_work_priorities()->void:
	for id in _work_priorities.keys():
		if not _work_priority_active(str(id)):_work_priorities.erase(id)

func work_priority_quote(id:String)->Dictionary:
	if pending_work() or _stock.is_tick_pending() or _named_workday>_day or int(_stock.clock)!=_calendar_offset+_day*24:
		return _result(false,"Wait for the completed workday.")
	if not _work_priority_active(id):return _result(false,"Select an active local construction or production project.")
	if not _records.has(id):
		var job_q:=recipe_crew_quote(id)
		if not job_q.ok:return job_q
	return _result(true,"",{"id":id,"day":_day,"priority":work_priority(id)})

func set_work_priority(id:String,value:int,expected_day:int,expected_priority:int)->Dictionary:
	var q:=work_priority_quote(id)
	if not q.ok:return q
	if expected_day!=_day or expected_priority!=int(q.priority) or value<0 or value>2:
		return _result(false,"Project priority or completed day changed; review again.")
	# Preflight a filtered copy so an invalid capacity change cannot alter
	# even an expired override. A bounded preference map is not a labor plan.
	var next:Dictionary={}
	for key in _work_priorities:
		if _work_priority_active(str(key)):next[key]=_work_priorities[key]
	if value==PRIORITY_NORMAL:next.erase(id)
	else:
		if not next.has(id) and next.size()>=MAX_WORK_PRIORITIES:return _result(false,"Priority override limit reached.")
		next[id]=value
	_work_priorities=next
	var scope:="willing workday and construction material queue" if _records.has(id) else "willing workday"
	return _result(true,"Priority set to %s for the next %s. No citizen is forced."%[["Low","Normal","High"][value],scope],{"id":id,"priority":value})

func _stage_receipt(id:String,idx:int)->String:return "build:"+id+":stage:"+str(idx)
func _repair_receipt(id:String,serial:int)->String:return "build:"+id+":repair:"+str(serial)
func _reserved(receipt:String,req:Dictionary,status:String)->bool:
	var a:Dictionary=_stock.reservation(receipt)
	if str(a.get("status",""))!=status or not a.get("requirements",null) is Dictionary:return false
	var actual:Dictionary=a.requirements
	if actual.size()!=req.size():return false
	for key in req:
		if not actual.has(key) or int(actual[key])!=int(req[key]):return false
	return true

func _reserve(r:Dictionary,receipt:String,req:Dictionary)->bool:
	if not str(r.receipt).is_empty():
		return r.receipt==receipt and _reserved(receipt,req,"reserved")
	if not _stock.reserve_inputs(req,receipt):
		r.blocker="materials: "+JSON.stringify(_missing(req))
		return false
	if not _reserved(receipt,req,"reserved"):
		r.blocker="ledger reservation invalid"
		return false
	r.receipt=receipt
	return true

func _consume(r:Dictionary,receipt:String,req:Dictionary)->bool:
	if not _reserved(receipt,req,"reserved") or not _stock.consume_reservation(receipt) or not _reserved(receipt,req,"consumed"):
		r.blocker="ledger consumption invalid";return false
	r.receipt=""
	return true

func cancel(id:String)->Dictionary:
	if pending_work() or not _records.has(id):return _result(false,"clock_busy_or_unknown_building")
	var r:Dictionary=_records[id]
	if r.status not in ["planned","building"]:return _result(false,"cannot_cancel_completed_building_or_repair")
	var d:Dictionary=_record_definition(r)
	var receipt_status:=""
	if r.has("delivery_rows") and str(r.receipt).is_empty() and int(r.delivered_units)>0:
		var lots:Array=[]
		for row in _delivery_rows_for(r,int(r.stage_index)):lots.append(_delivery_receipt(str(r.id),int(row.stage),int(row.serial)))
		if not _stock.cancel_construction_deliveries(_stage_receipt(str(r.id),int(r.stage_index)),lots):return _result(false,"partial_delivery_release_failed")
	if not str(r.receipt).is_empty():
		var req:Dictionary=_stage_materials(r,d,int(r.stage_index))
		if not _reserved(str(r.receipt),req,"reserved") or not _stock.release_reservation(str(r.receipt)) or not _reserved(str(r.receipt),req,"released"):return _result(false,"ledger_release_failed")
		r.receipt="";receipt_status="released"
	r.cancelled_stage=int(r.stage_index);r.cancelled_receipt_status=receipt_status
	_unindex_occupation(id)
	r.status="cancelled";r.crew=0;r.erase("automatic_waiting");r.blocker="cancelled; completed stages consumed"
	return _result(true)

## V1 non-destructive housing appearance. Only an already validated visual
## variant of the SAME archetype/material bill and identical reserved footprint
## can exchange geometry. There is no material credit, capacity gain, new
## construction or refund; physical upgrades/demolition require an independent
## work-and-salvage ledger and are deliberately not represented by this action.
# Completed demolition is a terminal cancellation *with paid stages intact*.
# Safe initial scope excludes structures potentially holding state in another
# authority (water, local storage, farms, services, training).
# Definition-only exception: exactly the canonical paid bathhouse and
# two authored exterior definitions, never a general civic/exterior role.
func _exact_wastewater_endpoint(definition_id:String)->bool:
	if not tile_placement_enabled() or not _defs.has(definition_id):return false
	var d:Dictionary=_defs[definition_id]
	if definition_id==HygieneCatalog.BATH:return d==HygieneCatalog.definition(definition_id)
	return definition_id in ["PBL-000179","PBL-000180"] and Exteriors.matches(d)

func wastewater_demolition_endpoint(id:String)->bool:
	return _records.has(id) and _exact_wastewater_endpoint(str(_records[id].definition_id))

func _demolition_safe(d:Dictionary)->bool:
	if SolarLight.matches(_defs.get(str(d.id),{}),self):return true
	if str(d.id) in WASTEWATER_ENDPOINT_IDS:return _exact_wastewater_endpoint(str(d.id))
	return str(d.role) in ["shelter","processing"] and str(d.id) not in Upgrades.TRAINING_IDS and not SafetyBuildings.has(str(d.id)) and str(d.id) not in ["BLD-000085","BLD-000100"] and d.get("operation_blockers",[]).is_empty()

func _demolition_refund(r:Dictionary,d:Dictionary,pct:int)->Dictionary:
	var paid:Dictionary={}
	for i in d.stages.size():
		for res in _stage_materials(r,d,i):
			var req:=_stage_materials(r,d,i)
			paid[res]=int(paid.get(res,0))+int(req[res])
	var refund:Dictionary={}
	for res in paid:
		var amount:int=int(paid[res])*pct/100
		if amount>0:refund[res]=amount
	return refund

func demolition_quote(id:String,techs:Array)->Dictionary:
	var power=_power_provider()
	if power!=null and power.locked_endpoint(id):return _result(false,"Retire the commissioned feeder before modifying its endpoints.")
	var lights=_outdoor_lighting_ref.get_ref() if _outdoor_lighting_ref!=null else null
	if _records.has(id) and str(_records[id].definition_id)==SolarLight.ID and (lights==null or lights.solar.locked_endpoint(id)):return _result(false,"Retire the commissioned solar streetlight before demolition.")
	if not _valid_techs(techs) or pending_work() or not _records.has(id) or _stock.is_tick_pending():return _result(false,"clock_busy_or_unknown_building")
	var r:Dictionary=_records[id]
	var d:=_record_definition(r)
	if r.status!="complete" or Portable.active(r) or not _demolition_safe(d):return _result(false,"unsafe_or_unfinished_demolition")
	if _exact_wastewater_endpoint(str(d.id)):
		var wastewater=_wastewater_provider()
		if wastewater==null or not wastewater.endpoint_demolition_allowed(id,_day):return _result(false,"Retire and fully drain the installed wastewater route before removing its exact endpoints.")
		if not structurally_ready(id):return _result(false,"Repair the wastewater endpoint to structural readiness before demolition.")
	for jid in _stock.validation_job_ids():
		if str(_stock.validation_job(str(jid)).get("station_instance",""))==id:return _result(false,"workstation_has_persistent_job_history")
	for i in d.stages.size():
		if not _reserved(_stage_receipt(id,i),_stage_materials(r,d,i),"consumed"):return _result(false,"missing_paid_construction_receipt")
	var rate:=Upgrades.salvage(techs)
	var refund:=_demolition_refund(r,d,rate)
	var index:Dictionary=_stock.economy_index_snapshot()
	if index.is_empty() or index.external.size()+index.reservations.size()+refund.size()>_stock.MAX_RECEIPTS:return _result(false,"refund_receipt_capacity")
	for res in refund:
		if not _stock.can_credit_external(res,refund[res],Upgrades.receipt(id,res)):return _result(false,"refund_stock_capacity")
	return _result(true,"",{"refund_pct":rate,"resources":refund,"hour":int(_stock.clock)})

func demolish(id:String,techs:Array)->Dictionary:
	var quote:=demolition_quote(id,techs)
	if not quote.ok:return quote
	var r:Dictionary=_records[id]
	# Preflight above checks each distinct resource and aggregate receipt limit;
	# same synchronous owner, no interleaved ledger mutation.
	var ids:Array=quote.resources.keys();ids.sort()
	for res in ids:
		if not _stock.credit_external(res,quote.resources[res],Upgrades.receipt(id,res)):return _result(false,"unexpected_refund_failure")
	r["demolition"]={"day":_day,"hour":quote.hour,"refund_pct":quote.refund_pct,"resources":quote.resources.duplicate(true),"techs":techs.duplicate()}
	_unindex_occupation(id)
	r.status="cancelled";r.blocker="demolished"
	return _result(true,"",{"demolition":r.demolition.duplicate(true)})

## Paid density redevelopment is limited to explicitly reviewed authored
## housing pairs in the identical reserved footprint, not arbitrary homes.
## Not a same-ID morph: old paid stages remain in demolition history and
## the new ID starts at zero progress after an explicit two-step review.
func density_redevelopment_target(source_id:String)->String:
	if not tile_placement_enabled():return ""
	var target_id:String=DENSITY_PAIRS.get(source_id,"")
	if not _defs.has(source_id) or not _defs.has(target_id):return ""
	var source:Dictionary=_defs[source_id];var target:Dictionary=_defs[target_id]
	if source.role!="shelter" or target.role!="shelter" or int(target.capacity)<=int(source.capacity) or ERA_ORDER.find(target.era)<=ERA_ORDER.find(source.era) or Tiles.dimensions(source,0)!=Tiles.dimensions(target,0) or not _demolition_safe(source) or not _demolition_safe(target) or PortableCatalog.has(source_id) or PortableCatalog.has(target_id):return ""
	return target_id

func density_redevelopment_quote(id:String,day:int,techs:Array,era:String,living:int)->Dictionary:
	if day!=_day or pending_work() or _stock.is_tick_pending() or not tile_placement_enabled() or camp_center.size()!=2 or living<1:return _result(false,"Wait for the completed independent city day and a living settlement.")
	if not _valid_techs(techs) or era not in ERA_ORDER or _records.size()>=MAX_INSTANCES:return _result(false,"Building history capacity or invalid technology.")
	var old:Dictionary=_records.get(id,{})
	var target_id:=density_redevelopment_target(str(old.get("definition_id","")))
	if target_id.is_empty():return _result(false,"Select a housing redevelopment supported by the exact authored allowlist.")
	if not is_operational(id) or int(old.condition)!=MAX_CONDITION or not old.has("tiles") or old.has("material_plan") or old.has("portable_moves"):return _result(false,"The original shelter must be completed, fully repaired, static and standard-plan.")
	var source:Dictionary=_record_definition(old);var target:Dictionary=placement_definition(target_id)
	if source.role!="shelter" or target.get("role")!="shelter" or int(source.capacity)>=int(target.get("capacity",0)) or not _demolition_safe(source) or not _demolition_safe(target):return _result(false,"Unsupported source or target housing mechanics.")
	if _world.distance_m(float(old.lat),float(old.lon),camp_center[0],camp_center[1])>2000.0:return _result(false,"Redevelopment is limited to homes within the settlement housing radius.")
	# Exact same aggregate housing definition as survival; only this existing
	# home is excluded. No invented individual tenancy or instant new beds.
	var spare:=housing_capacity_in_radius(camp_center[0],camp_center[1],2000.0,living,id)
	if spare<living:return _result(false,"Other operational homes provide %d of %d required beds. Build spare housing before demolition."%[spare,living])
	var site:=_assess_excluding(target_id,float(old.lat),float(old.lon),day,techs,era,int(old.orientation_deg),MaterialPlans.STANDARD,id)
	if not site.ok or site.result!="suitable":return _result(false,"The exact replacement site must currently be suitable and vegetation-clear.",{"assessment":site})
	if site.get("tiles",{})!=old.tiles or absf(float(site.height_m)-float(old.height_m))>.05 or _world.distance_m(float(site.lat),float(site.lon),float(old.lat),float(old.lon))>.00001:return _result(false,"Replacement must keep the exact original foundation and tiles.")
	var demolition:=demolition_quote(id,techs)
	if not demolition.ok:return demolition
	var new_id:="BUILD-%08d"%(_serial+1)
	var candidate:=_planned_record(new_id,target_id,float(old.lat),float(old.lon),day,techs,era,int(old.orientation_deg),MaterialPlans.STANDARD,0,0,site)
	if _records.has(new_id) or not _valid_record(candidate,day,_serial+1):return _result(false,"Replacement record would be invalid.")
	if not _stock.can_redevelopment_salvage(id,demolition.resources,new_id,target.stages.size()):return _result(false,"Salvage stock or receipt capacity would be exceeded.")
	var total:Dictionary={};var available:Dictionary={};var missing:Dictionary={};var hours:=0
	for i in target.stages.size():
		hours+=int(target.stages[i].labor_hours)
		var materials:=_stage_materials(candidate,target,i)
		for res in materials:total[res]=int(total.get(res,0))+int(materials[res])
	for res in total:
		available[res]=_stock.available(res)+int(demolition.resources.get(res,0))
		if int(available[res])<int(total[res]):missing[res]=int(total[res])-int(available[res])
	if not missing.is_empty():return _result(false,"Full construction bill must be available after salvage.",{"materials":total,"available_after_salvage":available,"missing":missing})
	return _result(true,"",{"day":day,"source":old.duplicate(true),"candidate":candidate,"target_stages":target.stages.size(),"demolition_quote":demolition,"materials":total,"available_after_salvage":available,"hours":hours,"living":living,"other_operational_beds":spare,"target_capacity":int(target.capacity),"source_capacity":int(source.capacity),"receipt_capacity":_stock.receipt_capacity_remaining()})

## Fresh synchronous quote; only owned material salvage and named labor.
## The money arguments are retained for response/caller compatibility; no
## fee is valid, and the money owner is never mutated by redevelopment.
func _commit_density_redevelopment(q:Dictionary,_money,price:int,techs:Array)->Dictionary:
	var old:Dictionary=q.source;var candidate:Dictionary=q.candidate
	var old_id:=str(old.id);var new_id:=str(candidate.id);var demolition:Dictionary=q.demolition_quote
	if price!=0 or str(candidate.get("definition_id",""))!=density_redevelopment_target(str(old.get("definition_id",""))) or _records.get(old_id,{})!=old or _records.has(new_id) or new_id!="BUILD-%08d"%(_serial+1) or not _stock.can_redevelopment_salvage(old_id,demolition.resources,new_id,int(q.target_stages)):return _result(false,"Reviewed replacement changed; original home preserved.")
	_records[new_id]=candidate
	if not _stock.commit_redevelopment_salvage(old_id,demolition.resources,new_id,int(q.target_stages)):
		# Before demolition, an unexpected stock failure retains a valid
		# ordinary cancelled plan. No coin was paid or refunded.
		candidate.status="cancelled";candidate.crew=0;candidate.cancelled_stage=0;candidate.blocker="replacement cancelled before demolition"
		_serial+=1
		return _result(false,"Redevelopment salvage failed; original home preserved and new plan cancelled.")
	_records[old_id]["demolition"]={"day":_day,"hour":demolition.hour,"refund_pct":demolition.refund_pct,"resources":demolition.resources.duplicate(true),"techs":techs.duplicate()}
	_unindex_occupation(old_id)
	_records[old_id].status="cancelled";_records[old_id].blocker="demolished"
	_serial+=1;_index_occupation(new_id)
	return _result(true,"Old home removed with paid-material salvage; new higher-capacity home planned, not yet habitable.",{"instance":get_instance(new_id),"previous_instance_id":old_id,"demolition":_records[old_id].demolition.duplicate(true),"origincoin_paid":0})

func expected_demolition_external_ids()->Array:
	var ids:Array=[]
	for r in _records.values():
		if r.has("demolition"):
			for res in r.demolition.resources:ids.append(Upgrades.receipt(str(r.id),str(res)))
	ids.sort()
	return ids

func _build_housing_styles()->void:
	_housing_styles.clear();_housing_mechanics.clear()
	if _world==null or not _world.has_method("virtual_contract") or _world.virtual_contract() not in ["originfall.virtual_square.v1","originfall.virtual_square.v2","originfall.virtual_square.v3"]:return
	for d in _defs.values():
		if d.role!="shelter":continue
		var key:String=str(d.get("archetype_id",d.id))
		if not _defs.has(key) or _defs[key].role!="shelter" or _defs[key].has("archetype_id"):continue
		var mechanics:Dictionary=d.duplicate(true)
		for prop in VisualVariants.PRESENTATION_FIELDS:mechanics.erase(prop)
		_housing_mechanics[d.id]=JSON.stringify(mechanics)
		if not _housing_styles.has(key):_housing_styles[key]=[]
		_housing_styles[key].append(d.id)
	for ids in _housing_styles.values():ids.sort()

func _same_housing_style_group(from_id:String,to_id:String)->bool:
	if from_id==to_id or not _housing_mechanics.has(from_id) or not _housing_mechanics.has(to_id) or _housing_mechanics[from_id]!=_housing_mechanics[to_id]:return false
	var from:Dictionary=_defs[from_id]
	var target:Dictionary=_defs[to_id]
	if str(from.get("archetype_id",from_id))!=str(target.get("archetype_id",to_id)):return false
	# An appearance can neither expand nor shrink the original occupied plot.
	# Expanded/pivot-asymmetric variants are valid separate construction choices,
	# but never silently move neighboring reservations or cultivation boundaries.
	return from.site_width_m==target.site_width_m and from.site_depth_m==target.site_depth_m and target.width_m<=from.site_width_m and target.depth_m<=from.site_depth_m

func _housing_appearance_eligible(id:String)->bool:
	if not is_operational(id):return false
	var r:Dictionary=_records[id]
	return not PortableCatalog.has(str(r.definition_id)) and not r.has("material_plan") and r.receipt.is_empty() and not r.repair_active and _housing_mechanics.has(r.definition_id) and (not _stock.has_method("station_busy") or not _stock.station_busy(id))

func housing_appearance_options(id:String)->Array:
	var rows:Array=[]
	if not _housing_appearance_eligible(id):return rows
	var d:Dictionary=_defs[_records[id].definition_id]
	for candidate in _housing_styles.get(str(d.get("archetype_id",d.id)),[]):
		if _same_housing_style_group(str(d.id),str(candidate)):
			rows.append({"id":str(candidate),"name":str(_defs[candidate].name),"appearance_only":true})
	return rows

func redevelop_housing_appearance(id:String,target_definition_id:String,day:int,techs:Array,era:String)->Dictionary:
	if day!=_day or pending_work() or (_stock.has_method("is_tick_pending") and _stock.is_tick_pending()):return _result(false,"clock_busy_or_day_mismatch")
	if not _valid_techs(techs) or era not in ERA_ORDER:return _result(false,"invalid_technology_or_era")
	if not _housing_appearance_eligible(id):return _result(false,"appearance_requires_completed_operational_standard_housing")
	var r:Dictionary=_records[id]
	if not _same_housing_style_group(str(r.definition_id),target_definition_id):return _result(false,"appearance_requires_same_archetype_and_reserved_plot")
	var site:=_assess_excluding(target_definition_id,float(r.lat),float(r.lon),day,techs,era,r.orientation_deg,MaterialPlans.STANDARD,id)
	if not site.ok or site.result!="suitable":
		return _result(false,"appearance_requires_current_suitable_site",{"assessment":site})
	if absf(float(site.height_m)-float(r.height_m))>.05:return _result(false,"existing_foundation_height_changed")
	var candidate:=r.duplicate(true);candidate.definition_id=target_definition_id
	if not _valid_record(candidate,_day,_serial):return _result(false,"appearance_would_invalidate_building_record")
	var current_records:Dictionary={};current_records[id]=r
	var next_records:Dictionary={};next_records[id]=candidate
	var receipts:=_expected_receipts(current_records)
	if receipts!=_expected_receipts(next_records):return _result(false,"appearance_would_change_material_receipts")
	for receipt in receipts:
		if not _reserved(receipt,receipts[receipt].requirements,receipts[receipt].status):return _result(false,"existing_material_receipt_invalid")
	# One atomic authoritative identity exchange; coordinates, plot and
	# occupation index, construction status, labor, condition and all receipts
	# remain unchanged. No stock operation is performed.
	_records[id]=candidate
	return _result(true,"Housing appearance changed with existing construction preserved.",{"instance":get_instance(id),"appearance_only":true,"previous_definition_id":r.definition_id,"materials_refunded":{}})

# Shared eligibility for the existing repair command and the read-only
# review. No repair, escrow or requested crew is created by inspection.
func _repair_blocker(id:String)->String:
	var power=_power_provider()
	if power!=null and power.locked_endpoint(id) and not power.can_begin_maintenance(id):return "Wait for the completed feeder workday before requesting endpoint repair."
	if pending_work() or not _records.has(id):return "clock_busy_or_unknown_building"
	var r:Dictionary=_records[id]
	if r.status!="complete" or Portable.active(r) or int(r.condition)>=MAX_CONDITION:return "repair_not_needed_or_unavailable"
	if _stock.has_method("station_busy") and _stock.station_busy(id):return "finish_production_first"
	if int(r.repair_serial)>=4096:return "repair_history_capacity"
	return ""

const MAX_MAINTENANCE_ROWS:=16

## Explicit on-demand inspection, never automatic repair scheduling.
## Keep the worst 16 condition values with a stable ID tie-break, avoiding
## projection of every building's stages, repair history or inventory.
func maintenance_backlog(threshold:int=MAX_CONDITION,ready_only:bool=false)->Dictionary:
	if _stock==null or pending_work() or _stock.is_tick_pending() or threshold<1 or threshold>MAX_CONDITION:return _result(false,"Wait for the completed workday and choose a valid condition threshold.")
	var near:Array=[];var count:=0;var below:=0
	# Explicit ready-for-review mode only. Compute shared requested-position
	# availability and receipt ceiling once, never a per-building full scan.
	# No material is reserved and shared inputs are not promised to each site.
	var worn:=0;var blocked:Dictionary={"request":0,"materials":0,"crew_slots":0,"receipts":0}
	var slots:=maxi(0,_crew_total-_sum_crew()) if ready_only else 0
	var receipt_space:bool=not _stock.has_method("receipt_capacity_remaining") or int(_stock.receipt_capacity_remaining())>0
	for id in _records:
		var row:Dictionary=_records[id]
		if row.status!="complete" or Portable.active(row) or int(row.condition)>=MAX_CONDITION or int(row.condition)>threshold:continue
		worn+=1
		if ready_only:
			if not _repair_blocker(str(id)).is_empty():blocked.request+=1;continue
			if not receipt_space:blocked.receipts+=1;continue
			if slots==0:blocked.crew_slots+=1;continue
			if not _missing(_record_definition(row).maintenance).is_empty():blocked.materials+=1;continue
		count+=1
		if int(row.condition)<MIN_OPERATIONAL_CONDITION:below+=1
		var candidate:Array=[int(row.condition),str(id)]
		if near.size()==MAX_MAINTENANCE_ROWS and not _view_nearer(candidate,near.back()):continue
		near.insert(near.bsearch_custom(candidate,_view_nearer),candidate)
		if near.size()>MAX_MAINTENANCE_ROWS:near.pop_back()
	var rows:Array=[]
	for pair in near:
		var row:Dictionary=_records[pair[1]]
		rows.append({"id":str(row.id),"name":str(_defs[row.definition_id].name),"condition":int(row.condition),"below_operation_condition":int(row.condition)<MIN_OPERATIONAL_CONDITION,"request_blocker":_repair_blocker(str(row.id))})
	var result:Dictionary={"day":_day,"threshold":threshold,"rows":rows,"total":count,"below_operation_condition":below,"truncated":count>MAX_MAINTENANCE_ROWS}
	if ready_only:result.merge({"ready_only":true,"worn_total":worn,"blocked":blocked,"available_requested_slots":slots,"stock_revision":int(_stock.economy_revision()) if _stock.has_method("economy_revision") else -1})
	return _result(true,"",result)

func maintenance_repair_quote(id:String)->Dictionary:
	if _stock==null or pending_work() or _stock.is_tick_pending() or not _records.has(id):return _result(false,"clock_busy_or_unknown_building")
	var r:Dictionary=_records[id];var d:Dictionary=_record_definition(r)
	var blocker:=_repair_blocker(id)
	var materials:Dictionary=d.maintenance.duplicate(true);var available:Dictionary={}
	for key in materials:available[key]=int(_stock.available(key))
	var slots:=maxi(0,_crew_total-_sum_crew(id))
	# This is only the current requested-position quota. Real named willing
	# workers are selected by the existing career owner on the actual workday.
	var power=_power_provider()
	var feeder:bool=power!=null and power.locked_endpoint(id)
	var missing:=_missing(materials)
	if feeder and blocker.is_empty() and not missing.is_empty():blocker="Paid feeder maintenance requires all repair materials before suspending the endpoint."
	var quote:=_result(blocker.is_empty(),blocker,{"id":id,"definition_id":str(r.definition_id),"name":str(d.name),"day":_day,"condition":int(r.condition),"materials":materials,"available":available,"missing":missing,"labor_hours":maxi(8,int(d.stages[0].labor_hours)/4),"available_requested_slots":slots,"initial_requested_workers":mini(1,slots),"workers_guaranteed":false,"suspends_operation":true,"receipt_capacity":int(_stock.receipt_capacity_remaining()) if _stock.has_method("receipt_capacity_remaining") else null})
	if feeder:quote["feeder_maintenance"]=true
	return quote

func request_repair(id:String)->Dictionary:
	var blocker:=_repair_blocker(id)
	if not blocker.is_empty():return _result(false,blocker)
	var r:Dictionary=_records[id]
	var power=_power_provider()
	if power!=null and power.locked_endpoint(id):
		# In-service maintenance reserves the original site bill immediately.
		# No owner state changes if material/receipt checks fail.
		var rec:=_repair_receipt(id,int(r.repair_serial)+1)
		if not str(r.receipt).is_empty() or not _stock.reserve_power_repair(_record_definition(r).maintenance,rec,power.commission_receipt()):return _result(false,"Paid feeder repair materials or receipt capacity unavailable; endpoint unchanged.")
		r.receipt=rec
		power.note_maintenance()
	r.repair_serial=int(r.repair_serial)+1;r.repair_active=true;r.repair_labor=0;r.status="repairing";r.crew=mini(1,maxi(0,_crew_total-_sum_crew(id)));r.blocker=""
	return _result(true,"",{"instance":get_instance(id)})

# A V2 career owner supplies a bounded named authorization for this day.
# Requested crew values remain player-visible maxima; the transient cap is
# reconstructed from the persistent career workday on interrupted saves.
var _named_workday:int=-1
var _named_crew_caps:Dictionary={}
func set_named_workday(day:int,caps:Dictionary)->bool:
	if day<_day or day>_day+1 or caps.size()>MAX_INSTANCES:return false
	for id in caps:
		if not _records.has(id) or not _whole(caps[id]) or int(caps[id])<0 or int(caps[id])>MAX_CREW:return false
	_named_workday=day;_named_crew_caps=caps.duplicate()
	return true
# Single exact owner rule for wear and the read-only condition estimate.
# This includes existing siting caution, not dynamic storm damage.
func _daily_condition_wear(r:Dictionary)->int:
	var wear:=int(_record_definition(r).wear_per_day) if Plots.is_plot(str(r.definition_id)) else int(_defs[r.definition_id].wear_per_day)
	if bool(r.site_conditional):wear+=maxi(1,wear/2)
	return wear

func _work_day(r:Dictionary,day:int)->void:
	if r.status=="cancelled":return
	if int(r.last_day)>=day:return
	r.last_day=day
	var portable:=Portable.active(r)
	if r.status=="complete" and not portable:
		var current:=int(r.condition)
		r.condition=maxi(0,current-_daily_condition_wear(r))
		if int(r.condition)<MIN_OPERATIONAL_CONDITION:r.blocker="condition too poor to operate; repair required"
		return
	if portable:
		_work_portable(r,_record_definition(r),day);return
	var effective_crew:=int(r.crew)
	if _named_workday==day:
		var offered:=int(_named_crew_caps.get(str(r.id),0))
		effective_crew=offered if automatic_work_requested(r) else mini(effective_crew,offered)
	if effective_crew<=0:
		r.blocker="Waiting for willing available citizens" if bool(r.get("automatic_waiting",false)) else "Construction paused by player" if automatic_construction and r.status in ["planned","building"] and int(r.crew)==0 else "assign available willing crew"
		return
	var available_work:=effective_crew*HOURS_PER_DAY
	var d:Dictionary=_record_definition(r)
	if r.status=="repairing":
		var req:Dictionary=d.maintenance
		var rec:=_repair_receipt(str(r.id),int(r.repair_serial))
		if not _reserve(r,rec,req):return
		var needed:=maxi(8,int(d.stages[0].labor_hours)/4)
		r.repair_labor=mini(needed,int(r.repair_labor)+available_work)
		r.blocker=""
		if int(r.repair_labor)>=needed:
			var power=_power_provider()
			if power!=null and power.locked_endpoint(str(r.id)):
				if not _reserved(rec,req,"reserved") or not _stock.consume_power_repair(rec,power.commission_receipt()) or not _reserved(rec,req,"consumed"):
					r.blocker="paid feeder repair receipt invalid";return
				r.receipt=""
			elif not _consume(r,rec,req):return
			r.condition=MAX_CONDITION;r.repair_active=false;r.repair_labor=0;r.crew=0;r.status="complete";r.repair_log.append({"serial":int(r.repair_serial),"day":day})
		return
	var i:=int(r.stage_index)
	var stage:Dictionary=d.stages[i]
	var materials:=_stage_materials(r,d,i)
	var rec:=_stage_receipt(str(r.id),i)
	if r.has("delivery_rows"):
		if str(r.receipt).is_empty():
			if _partial_remaining(r,materials).is_empty():_merge_delivered_stage(r,rec,materials)
			else:_collect_partial_stage(r,rec,materials,day,effective_crew)
			return
		if not _reserved(rec,materials,"reserved"):r.blocker="Delivered stage receipt invalid";return
		available_work=_height_adjusted_labor(available_work,_height_work_factor(d))
	elif r.has("delivered_units"):
		var needed:=_material_units(materials)
		if _delivery_source_day!=day:_delivery_sources.clear();_delivery_source_day=day
		if str(r.receipt).is_empty() and not _collect_stage(r,rec,materials,day):return
		r.status="building"
		# A named collection shift moves actual escrowed goods before any
		# hammer labor; the stage cannot complete until all units delivered.
		if int(r.delivered_units)<needed:
			r.delivered_units=mini(needed,int(r.delivered_units)+effective_crew*CARRY_UNITS_PER_SHIFT)
			r.blocker="Collecting stage materials" if int(r.delivered_units)<needed else ""
			return
		available_work=_height_adjusted_labor(available_work,_height_work_factor(d))
	elif not _reserve(r,rec,materials):return
	r.status="building"
	if r.has("construction_upgrade"):
		var scaled:int=_scaled_labor(available_work,int(r.construction_upgrade.speed_pct),int(r.labor_remainder))
		available_work=scaled/100
		r.labor_remainder=scaled%100
	r.stage_labor=mini(int(stage.labor_hours),int(r.stage_labor)+available_work)
	r.blocker=""
	if int(r.stage_labor)==int(stage.labor_hours):
		if not _consume(r,rec,materials):return
		r.stage_index=i+1;r.stage_labor=0
		if r.has("delivered_units"):r.delivered_units=0
		if r.has("construction_upgrade"):r.labor_remainder=0
		if int(r.stage_index)==d.stages.size():
			r.status="complete";r.crew=0;r.erase("automatic_waiting");r.condition=MAX_CONDITION
			if str(r.definition_id) in Upgrades.TRAINING_IDS:r.training_completed_day=day

# Only the existing construction-stage owner reserves materials. Existing
# paid receipts stay attached to their project and can never be displaced.
# Earlier requested work priority also determines the order of fresh
# material requests made by willing crews; equal priorities retain ID order.
static func _material_order(records:Dictionary,priorities:Dictionary)->Array:
	var ids:Array=records.keys()
	ids.sort_custom(func(a,b):
		var pa:=int(priorities.get(a,PRIORITY_NORMAL));var pb:=int(priorities.get(b,PRIORITY_NORMAL))
		return pa>pb if pa!=pb else str(a)<str(b))
	return ids

func advance_budget(target_day:int,budget:int)->Dictionary:
	if target_day<_day or target_day>SAFE_NUMBER or budget<1 or budget>100000:return _result(false,"invalid_target_or_budget")
	if _stock.has_method("is_tick_pending") and _stock.is_tick_pending():return _result(false,"production_hour_in_progress")
	if not _pending.is_empty() and target_day<int(_pending.day):return _result(false,"target_before_pending_day")
	var limit:=mini(target_day,_day+MAX_ADVANCE_DAYS)
	var work:=0
	while work<budget and (_day<limit or not _pending.is_empty()):
		if _pending.is_empty():
			var ids:Array=_records.keys();ids.sort()
			var ordered:Array=_material_order(_records,_work_priorities) if not _work_priorities.is_empty() else ids
			_pending={"day":_day+1,"ids":ordered,"cursor":0}
			# Legacy pending days used stable ID order, even if priority
			# preferences existed. Mark a changed order so restore accepts
			# the precise original cursor without silently reranking it.
			if ordered!=ids:_pending["order_policy"]=MATERIAL_PRIORITY_ORDER
		var p:Dictionary=_pending
		if int(p.cursor)<p.ids.size():
			_work_day(_records[p.ids[int(p.cursor)]],int(p.day))
			p.cursor=int(p.cursor)+1
			work+=1
		else:
			if _daily_workforce!=null:
				var simulation=_daily_workforce.get_ref()
				if simulation==null:return _result(false,"district_owner_missing")
				_district_tick_target=int(p.day)
				var daily:Dictionary=simulation.tick_calendar(self,_district_tick_target)
				_district_tick_target=-1
				if not daily.ok:return _result(false,"district_day_failed")
			_day=int(p.day);_pending={}
			if not _work_priorities.is_empty():_prune_work_priorities()
			work+=1
	return _result(true,"",{"day":_day,"work":work,"pending":not _pending.is_empty() or _day<target_day})

func workstations()->Array:
	var out:Array=[]
	for k in _records:
		var r:Dictionary=_records[k]
		var d:Dictionary=_defs[r.definition_id]
		# Role/name never depend on a rotated footprint or material plan.
		if (d.role!="processing" and not _approved_tailoring(r) and not _approved_manual_workshop(r)) or not is_operational(k):continue
		var entry:Dictionary={"id":k,"definition_id":Industry.station(str(r.definition_id)),"name":d.name}
		if Industry.is_specialized(str(r.definition_id)):
			entry["visual_definition_id"]=r.definition_id;entry["recipe_ids"]=Industry.recipe_ids(str(r.definition_id))
		out.append(entry)
	return out

# Read the actual capacity policy while preserving immutable catalog rows.
func housing_capacity_for_definition(id:String)->int:
	return ExtraHousing.capacity_for(_defs.get(id,{}),tile_placement_enabled())

## Geographic planning query only. No service entitlement or resident data.
func homes_in_radius(lat:float,lon:float,radius:int)->int:
	if _world==null or not _coord_valid(lat,lon) or radius<=0 or radius>2000:return 0
	var count:=0
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			var row:Dictionary=_records[id]
			if housing_capacity_for_definition(str(row.definition_id))<=0 or not is_operational(id):continue
			if _world.distance_m(lat,lon,row.lat,row.lon)<=radius:count+=1
	return count

## Exact owned-site facts, not a per-house household assignment. The
## survival owner supplies its actual housing radius. This on-demand read
## does not replace or slow the existing hot scalar/location queries.
func housing_site_view(id:String,lat:float,lon:float,radius:float)->Dictionary:
	if _world==null or not _coord_valid(lat,lon) or not is_finite(radius) or radius<=0 or radius>MAX_VIEW_RADIUS_M or not _records.has(id):return {}
	var row:Dictionary=_records[id];var cap:=housing_capacity_for_definition(str(row.definition_id))
	if row.status=="cancelled" or cap<=0:return {}
	var distance:float=_world.distance_m(lat,lon,row.lat,row.lon)
	if not is_finite(distance) or distance<0.0:return {}
	var operational:=is_operational(id)
	return {"id":id,"lat":float(row.lat),"lon":float(row.lon),"capacity":cap,"condition":int(row.condition),"distance_m":distance,"eligible":operational and distance<=radius,"operational":operational,"tiles":row.get("tiles",{}).duplicate()}

## Scalar shelter capacity for the independent citizen owner. Use exactly
## the same center-distance/operational eligibility as its prior full
## snapshot scan, stopping at the caller's existing population cap.
# Same exact spatial and capacity owner as housing_capacity_in_radius.
# Return at most one row per required bed rather than copying world records.
func housing_locations_in_radius(lat:float,lon:float,radius:float,limit:int,whole_homes:bool=false)->Array:
	if _world==null or not _coord_valid(lat,lon) or not is_finite(radius) or radius<=0 or radius>MAX_VIEW_RADIUS_M or limit<=0:return []
	var rows:Array=[]
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			var row:Dictionary=_records[id]
			if housing_capacity_for_definition(str(row.definition_id))<=0 or not is_operational(id):continue
			var distance:float=_world.distance_m(lat,lon,row.lat,row.lon)
			if distance>radius:continue
			# Only need the lowest-distance/ID beds (bounded by living count).
			var candidate:Array=[distance,str(id)]
			if rows.size()==limit and not _view_nearer(candidate,rows.back()):continue
			rows.insert(rows.bsearch_custom(candidate,_view_nearer),candidate)
			if rows.size()>limit:rows.pop_back()
	var out:Array=[];var remaining:=limit
	for pair in rows:
		var row:Dictionary=_records[pair[1]]
		var cap:=housing_capacity_for_definition(str(row.definition_id))
		var capacity:=cap if whole_homes else mini(remaining,cap)
		out.append({"id":str(row.id),"lat":float(row.lat),"lon":float(row.lon),"capacity":capacity})
		if whole_homes:
			if row.definition_id=="BLD-000015":out.back()["courtyard"]=true
			if row.definition_id in PortableCatalog.IDS:out.back()["interim"]=true
			continue
		remaining-=capacity
		if remaining<=0:break
	return out

func housing_capacity_in_radius(lat:float,lon:float,radius:float,limit:int,except_id:String="")->int:
	if _world==null or not _coord_valid(lat,lon) or not is_finite(radius) or radius<=0 or radius>MAX_VIEW_RADIUS_M or limit<=0:return 0
	var count:=0
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			if id==except_id:continue
			var row:Dictionary=_records[id]
			var cap:=housing_capacity_for_definition(str(row.definition_id))
			if cap<=0 or not is_operational(id):continue
			if _world.distance_m(lat,lon,row.lat,row.lon)>radius:continue
			count+=cap
			if count>=limit:return limit
	return count

var livestock_count:Callable
var livestock_status:Callable
## Exact selected site's deterministic terrain/climate evidence, no
## inventory mutation or broad world scan.
func research_site_sample(id:String,day:int)->Dictionary:
	if not _records.has(id) or day<0 or day>current_day() or not ResearchSupport.has(str(_records[id].definition_id)):return {}
	var record:Dictionary=_records[id]
	return _world.sample(float(record.lat),float(record.lon),day)

func is_operational(id:String)->bool:
	if not structurally_ready(id):return false
	var record:Dictionary=_records[id]
	if not Plots.pen_record(record).is_empty():
		return livestock_count.is_valid() and int(livestock_count.call(record))>0
	return true

func structurally_ready(id:String)->bool:
	return _records.has(id) and _records[id].status=="complete" and not Portable.active(_records[id]) and int(_records[id].condition)>=MIN_OPERATIONAL_CONDITION

# Scalar check for the selected feeder and maintenance UI; no historical
# building projection is needed just to show a pending repair.
func repair_in_progress(id:String)->bool:return _records.has(id) and _records[id].status=="repairing"

## Current exact next-stage bill for a regular active construction or repair.
## Portable relocation uses a different work mechanism and is not projected.
func _material_forecast_bill(record:Dictionary)->Dictionary:
	if record.get("status") not in ["planned","building","repairing"] or Portable.active(record):return {}
	var definition:Dictionary=_record_definition(record)
	if record.status=="repairing":
		var maintenance:Dictionary={}
		for key in definition.maintenance:maintenance[key]=int(definition.maintenance[key])
		return {"name":"Repair","requirements":maintenance,"receipt":_repair_receipt(str(record.id),int(record.repair_serial))}
	var i:=int(record.stage_index)
	var req:=_stage_materials(record,definition,i)
	if record.has("delivery_rows") and str(record.receipt).is_empty():req=_partial_remaining(record,req)
	return {"name":definition.stages[i].name,"requirements":req,"receipt":_stage_receipt(str(record.id),i)}

## A read-only snapshot of today's stock competition, not a material
## reservation, worker assignment or future production/delivery prediction.
## It is invoked only by the selected-project review button. Earlier requests
## are processed in the real new-workday order; an unaffordable complete
## bill removes nothing. Existing escrow has already left available stock.
func material_queue_forecast(id:String,day:int)->Dictionary:
	if _stock==null or not _records.has(id) or not _cache_boundary(day) or _named_workday>_day:return _result(false,"Wait for the completed workday and select an active project.")
	var selected:Dictionary=_records[id];var bill:=_material_forecast_bill(selected)
	if bill.is_empty():return _result(false,"Select a construction or repair project with an ordinary material stage.")
	var req:Dictionary=bill.requirements
	var available:Dictionary={};var missing:Dictionary={}
	for key in req:
		available[key]=int(_stock.available(key))
		if int(req[key])>int(available[key]):missing[key]=int(req[key])-int(available[key])
	var result:Dictionary={"id":id,"day":day,"stage":str(bill.name),"priority":work_priority(id),"crew_requested":int(selected.crew),"automatic_waiting":bool(selected.get("automatic_waiting",false)),"requirements":req.duplicate(),"available_now":available,"available_after_earlier":available.duplicate(),"missing_after_earlier":missing,"held":{},"earlier_requests":0,"earlier_affordable":0,"earlier_blocked":0,"earlier_held":0,"earlier_paused":0,"status":"paused" if int(selected.crew)==0 and not automatic_work_requested(selected) else "stock_only","receipt_capacity":int(_stock.receipt_capacity_remaining()) if _stock.has_method("receipt_capacity_remaining") else -1}
	if not str(selected.receipt).is_empty():
		if str(selected.receipt)!=str(bill.receipt) or not _reserved(str(bill.receipt),req,"reserved"):return _result(false,"Existing stage material receipt is not valid.")
		result.held=req.duplicate();result.missing_after_earlier={};result.status="held"
		return _result(true,"",result)
	if selected.has("delivery_rows") and selected.status in ["planned","building"]:
		var full:=_stage_materials(selected,_record_definition(selected),int(selected.stage_index))
		for resource in full:
			var delivered:=int(full[resource])-int(req.get(resource,0))
			if delivered>0:result.held[resource]=delivered
	if int(selected.crew)==0 and not automatic_work_requested(selected):return _result(true,"",result)
	var balances:Dictionary=available.duplicate();var lines:=req.size()
	# MAX_INSTANCES bounds enumeration. Only 256 preceding active fresh
	# requests / 4096 material lines are examined on a single review tap.
	var ordered:=_material_order(_records,_work_priorities)
	for earlier in ordered:
		if earlier==id:break
		var row:Dictionary=_records[earlier]
		if row.status not in ["planned","building","repairing"] or Portable.active(row):continue
		if not str(row.receipt).is_empty():
			result.earlier_held+=1;continue
		if int(row.crew)==0 and not automatic_work_requested(row):
			result.earlier_paused+=1;continue
		var earlier_bill:=_material_forecast_bill(row)
		var needs:Dictionary=earlier_bill.requirements
		result.earlier_requests+=1;lines+=needs.size()
		if int(result.earlier_requests)>MAX_MATERIAL_FORECAST_REQUESTS or lines>MAX_MATERIAL_FORECAST_LINES:return _result(false,"Too many earlier requests for this bounded stock review. No partial forecast is shown.")
		var can_fund:=true
		for key in needs:
			if not balances.has(key):balances[key]=int(_stock.available(key))
			if int(needs[key])>int(balances[key]):can_fund=false
		if not can_fund:result.earlier_blocked+=1
		else:result.earlier_affordable+=1
		if row.has("delivery_rows") and row.status in ["planned","building"]:
			# Read-only worst-case COMMON stock competition. Prior stages
			# may now use an available portion even when the rest is missing.
			var capacity:=MAX_CREW*CARRY_UNITS_PER_SHIFT
			var keys:Array=needs.keys();keys.sort()
			for resource in keys:
				var carried:=mini(capacity,mini(int(needs[resource]),int(balances[resource])))
				balances[resource]-=carried;capacity-=carried
				if capacity<=0:break
		elif can_fund:
			for key in needs:balances[key]-=int(needs[key])
	for key in req:
		result.available_after_earlier[key]=int(balances[key])
		if int(req[key])>int(balances[key]):result.missing_after_earlier[key]=int(req[key])-int(balances[key])
		else:result.missing_after_earlier.erase(key)
	return _result(true,"",result)

## Read-only procurement for all placed sites. A live receipt already covers
## its entire stage and is already excluded from production.available().
func project_supply_report()->Dictionary:
	if _stock==null or pending_work() or (_stock.has_method("is_tick_pending") and _stock.is_tick_pending()):return {"ready":false,"projects":0,"rows":[]}
	var current:Dictionary={}
	var remaining:Dictionary={}
	var projects:=0
	for record in _records.values():
		if record.status not in ["planned","building","repairing"]:continue
		projects+=1
		var definition:Dictionary=_record_definition(record)
		var repair:bool=record.status=="repairing"
		var first:=int(record.stage_index)
		var end:=first+1 if repair else int(definition.stages.size())
		for i in range(first,end):
			if i==first and not str(record.receipt).is_empty():continue
			var req:Dictionary=definition.maintenance if repair else _stage_materials(record,definition,i)
			if i==first and not repair and record.has("delivery_rows"):req=_partial_remaining(record,req)
			for id in req:
				remaining[id]=int(remaining.get(id,0))+int(req[id])
				if i==first:current[id]=int(current.get(id,0))+int(req[id])
	var rows:Array[Dictionary]=[]
	var ids:=remaining.keys()
	ids.sort()
	for id in ids:
		var available:=int(_stock.available(id))
		var now:=int(current.get(id,0))
		var total:=int(remaining[id])
		if total<=available:continue
		rows.append({"id":id,"available":available,"current":now,"total":total,
			"missing_now":maxi(0,now-available),"missing_total":total-available})
	# Stable ID order within each group. Current blockers come before future needs.
	rows.sort_custom(func(a,b):
		if (a.missing_now>0)!=(b.missing_now>0):return a.missing_now>0
		return a.id<b.id)
	return {"ready":true,"projects":projects,"rows":rows}

func progress(id:String)->Dictionary:
	if not _records.has(id):return {}
	var r:Dictionary=_records[id];var d:Dictionary=_record_definition(r)
	var total:=0;var done:=0
	for i in d.stages.size():
		var h:=int(d.stages[i].labor_hours);total+=h
		if i<int(r.stage_index):done+=h
		elif i==int(r.stage_index):done+=int(r.stage_labor)
	var stage_name:="Finished" if int(r.stage_index)>=d.stages.size() else str(d.stages[int(r.stage_index)].name)
	var shortage:Dictionary={}
	if r.status in ["planned","building"] and str(r.receipt).is_empty() and int(r.stage_index)<d.stages.size():shortage=_local_construction_missing(r,_partial_remaining(r,_stage_materials(r,d,int(r.stage_index))) if r.has("delivery_rows") else _stage_materials(r,d,int(r.stage_index)))
	if r.status=="repairing":stage_name="Maintenance";shortage=_missing(d.maintenance) if str(r.receipt).is_empty() else {}
	var result:={"labor_done":done,"labor_total":total,"stage_name":stage_name,"condition_percent":float(r.condition)/100.0,"blocker":r.blocker,"material_shortage":shortage,"operational":is_operational(id),"status":r.status}
	var stage_action:="complete"
	var material_total:=0;var material_done:=0
	if r.status in ["planned","building"] and int(r.stage_index)<d.stages.size():
		material_total=_material_units(_stage_materials(r,d,int(r.stage_index)))
		material_done=int(r.get("delivered_units",material_total if not str(r.receipt).is_empty() else 0))
		stage_action="collect" if material_done<material_total else "build"
	elif r.status=="repairing":stage_action="repair"
	result["automatic_waiting"]=bool(r.get("automatic_waiting",false));result["material_total"]=material_total;result["material_done"]=material_done;result["material_delivered"]=material_done==material_total;result["stage_action"]=stage_action
	if r.has("construction_upgrade"):
		result["construction_upgrade"]=r.construction_upgrade.duplicate(true)
		if int(r.stage_index)<d.stages.size() and r.status in ["planned","building"]:result["stage_materials"]=_stage_materials(r,d,int(r.stage_index)).duplicate(true)
	if r.has("demolition"):result["demolition"]=r.demolition.duplicate(true);result["status"]="demolished"
	if r.has("material_plan"):
		result["material_plan"]=r.material_plan
		result["material_plan_name"]=construction_material_plan(str(r.definition_id),str(r.material_plan)).get("name","")
		if int(r.stage_index)<d.stages.size() and r.status in ["planned","building"]:result["stage_materials"]=_stage_materials(r,d,int(r.stage_index)).duplicate(true)
	if Portable.active(r):
		result["portable"]=portable_view(id);result["stage_name"]=["Packing","Travel","Erecting","Finished"][int(result.portable.phase)]
	if not Plots.pen_record(r).is_empty() and livestock_status.is_valid():
		result["livestock"]=livestock_status.call(r)
	if Footpath.is_route(str(r.definition_id)):result["path_connectivity"]=path_connectivity(id)
	return result

func snapshot()->Dictionary:
	var result:Dictionary={"schema_version":SAVE_SCHEMA,"catalog_fingerprint":catalog_fingerprint(),"world_seed":str(_world_seed),"day":_day,"serial":_serial,"recipe_serial":_recipe_serial,"calendar_enabled":_calendar_enabled,"calendar_offset":_calendar_offset,"crew_capacity":_crew_total,"pending":_pending.duplicate(true),"buildings":list_instances(true)}
	for r in _records.values():
		if r.has("material_plan"):
			result["schema_version"]=MATERIAL_PLAN_SAVE_SCHEMA
			if MaterialPlans.is_adobe(str(r.material_plan)):
				result["material_plan_policy"]=MaterialPlans.ADOBE_POLICY
				break
			result["material_plan_policy"]=MaterialPlans.POLICY
	for r in _records.values():
		if r.has("tiles"):
			result["schema_version"]=TILE_SAVE_SCHEMA;result["tile_policy"]=Tiles.POLICY;break
	for r in _records.values():
		if r.has("construction_upgrade") or r.has("demolition") or r.has("training_completed_day"):
			result["schema_version"]=UPGRADE_SAVE_SCHEMA;result["upgrade_policy"]=Upgrades.POLICY;break
	for r in _records.values():
		if r.has("portable_moves"):result["portable_policy"]=Portable.Policy;break
	if not _work_priorities.is_empty():result["work_priorities"]={"policy":WORK_PRIORITY_POLICY,"entries":_work_priorities.duplicate()}
	var filters:Dictionary=_basket_storage.filter_snapshot()
	if not filters.is_empty():result["storage_filters"]=filters
	if automatic_construction:
		result["auto_project"]={"policy":AUTO_PROJECT_POLICY,"starter_yard":starter_yard_id,"stocked":starter_stocked.duplicate()}
		if not starter_clear_target.is_empty():result.auto_project["clear_target"]=starter_clear_target.duplicate()
		if starter_auto_clear_paused:result.auto_project["clear_paused"]=true
	return result

func _expected_receipts(records:Dictionary)->Dictionary:
	var out:Dictionary={}
	for k in records:
		var r:Dictionary=records[k];var d:Dictionary=_record_definition(r)
		for i in int(r.stage_index):
			out[_stage_receipt(str(r.id),i)]={"status":"consumed","requirements":_stage_materials(r,d,i)}
		var i:=int(r.stage_index)
		if r.status=="cancelled" and r.cancelled_receipt_status=="released":
			out[_stage_receipt(str(r.id),i)]={"status":"released","requirements":_stage_materials(r,d,i)}
		if r.status in ["planned","building"] and not str(r.receipt).is_empty():
			out[_stage_receipt(str(r.id),i)]={"status":"reserved","requirements":_stage_materials(r,d,i)}
		for row in r.get("delivery_rows",[]):
			var held_now:bool=int(row.stage)==i and r.status in ["planned","building"] and str(r.receipt).is_empty()
			out[_delivery_receipt(str(r.id),int(row.stage),int(row.serial))]={"status":"reserved" if held_now else "released","requirements":row.requirements}
		for event in r.repair_log:
			out[_repair_receipt(str(r.id),int(event.serial))]={"status":"consumed","requirements":d.maintenance}
		if r.status=="repairing" and not str(r.receipt).is_empty():
			out[_repair_receipt(str(r.id),int(r.repair_serial))]={"status":"reserved","requirements":d.maintenance}
	return out

func _valid_delivery_rows(r:Dictionary,d:Dictionary)->bool:
	if not r.has("delivery_rows"):return true
	if not r.has("delivered_units") or not r.delivery_rows is Array or r.delivery_rows.size()>MAX_DELIVERY_ROWS:return false
	var totals:Dictionary={}
	var prior_day:=int(r.created_day)
	var prior_stage:=-1;var serial:=0
	for row in r.delivery_rows:
		serial+=1
		if not row is Dictionary or row.size()!=5 or not _whole(row.get("serial")) or int(row.serial)!=serial or not _whole(row.get("day")) or int(row.day)<=prior_day or int(row.day)>int(r.last_day) or not _whole(row.get("stage")) or int(row.stage)<prior_stage or int(row.stage)<0 or int(row.stage)>int(r.stage_index) or int(row.stage)>=d.stages.size() or not row.get("requirements") is Dictionary or row.requirements.is_empty() or not row.get("sources") is Array or row.sources.is_empty() or row.sources.size()>MAX_DELIVERY_SOURCES:return false
		var stage:int=int(row.stage)
		var req:=_stage_materials(r,d,stage)
		var sum:Dictionary=totals.get(stage,{})
		for resource in row.requirements:
			if not req.has(resource) or not _whole(row.requirements[resource]) or int(row.requirements[resource])<=0:return false
			sum[resource]=int(sum.get(resource,0))+int(row.requirements[resource])
			if int(sum[resource])>int(req[resource]):return false
		totals[stage]=sum
		if _material_units(row.requirements)>MAX_CREW*CARRY_UNITS_PER_SHIFT:return false
		var source_sum:Dictionary={}
		var seen:Dictionary={}
		for source in row.sources:
			if not source is Dictionary or source.size()!=4 or not source.get("site") is String or not source.get("lot_id") is String or not source.get("resource") is String or not row.requirements.has(source.resource) or not _whole(source.get("units")) or int(source.units)<=0:return false
			if source.site=="camp":
				if not str(source.lot_id).is_empty():return false
			elif not str(source.lot_id).begins_with("cache:"+str(source.site)+":") or seen.has(source.lot_id):return false
			seen[source.lot_id]=true
			source_sum[source.resource]=int(source_sum.get(source.resource,0))+int(source.units)
		if source_sum.size()!=row.requirements.size():return false
		for resource in row.requirements:
			if int(source_sum.get(resource,0))!=int(row.requirements[resource]):return false
		prior_day=int(row.day);prior_stage=stage
	var i:=int(r.stage_index)
	for stage in i:
		if totals.get(stage,{})!=_stage_materials(r,d,stage):return false
	if i<d.stages.size():
		var current:Dictionary=totals.get(i,{})
		if _material_units(current)!=int(r.delivered_units):return false
		if (not str(r.receipt).is_empty() or r.cancelled_receipt_status=="released") and current!=_stage_materials(r,d,i):return false
	return true

# Cross-record provenance: a store route must cite the actual released lot
# used only once, prior to its delivery receipt, with real local endpoint.
func _validate_delivery_sources(records:Dictionary,calendar:bool,offset:int)->bool:
	var seen:Dictionary={}
	for r in records.values():
		for row in r.get("delivery_rows",[]):
			var receipt:Dictionary=_stock.reservation(_delivery_receipt(str(r.id),int(row.stage),int(row.serial)))
			if receipt.is_empty() or (calendar and int(receipt.hour)!=offset+24*int(row.day)):return false
			for source in row.sources:
				if source.site=="camp":continue
				var store:Dictionary=records.get(source.site,{})
				var lot:Dictionary=_stock.reservation(str(source.lot_id))
				if store.is_empty() or not BasketStorage.supports(str(store.definition_id)) or _world.distance_m(r.lat,r.lon,store.lat,store.lon)>BasketStorage.REACH_M or seen.has(source.lot_id) or lot.get("status")!="released" or lot.get("requirements",{}).size()!=1 or int(lot.requirements.get(source.resource,0))<int(source.units) or int(lot.hour)>int(receipt.hour):return false
				seen[source.lot_id]=true
	return true

func _valid_record(r:Dictionary,day:int,serial:int)->bool:
	for k in ["id","definition_id","status","receipt","blocker","cancelled_receipt_status","construction_era"]:
		if not r.get(k,null) is String:return false
	if not str(r.id).begins_with("BUILD-") or str(r.id).length()!=14 or not str(r.id).substr(6).is_valid_int():return false
	var n:=int(str(r.id).substr(6))
	if n<1 or n>serial or str(r.id)!="BUILD-%08d"%n or not _defs.has(r.definition_id):return false
	if Plots.is_plot(str(r.definition_id)):
		if not r.has("tiles") or not Plots.valid_size(r.get("plot_width"),r.get("plot_depth"),str(r.definition_id)) or r.has("material_plan"):return false
	elif r.has("plot_width") or r.has("plot_depth"):return false
	if r.has("tiles"):
		if not Tiles.enabled(_world) or not Tiles.valid_rectangle(r.tiles) or not valid_orientation(r.get("orientation_deg",0)):return false
		if not (r.get("lat") is int or r.get("lat") is float) or not (r.get("lon") is int or r.get("lon") is float):return false
		var canonical:=snap_tile_site(str(r.definition_id),float(r.lat),float(r.lon),int(r.orientation_deg),r.get("plot_width",0),r.get("plot_depth",0))
		if canonical.is_empty() or _world.distance_m(float(r.lat),float(r.lon),canonical.lat,canonical.lon)>.00001:return false
		for key in canonical.tiles:
			if int(r.tiles[key])!=int(canonical.tiles[key]):return false
	var d:Dictionary=_record_definition(r)
	if r.has("residential_parcel"):
		if not _whole(r.residential_parcel) or int(r.residential_parcel)<1 or int(r.residential_parcel)>1000000000 or not r.has("tiles") or r.get("site_conditional",true) or "research.residential_allocation" not in r.get("accepted_techs",[]) or ERA_ORDER.find(str(r.construction_era))<ERA_ORDER.find("Industrial"):return false
	if r.has("material_plan"):
		if not r.material_plan is String or r.material_plan==MaterialPlans.STANDARD or construction_material_plan(str(r.definition_id),str(r.material_plan)).is_empty():return false
	for k in ["lat","lon","height_m"]:
		if not r.get(k,null) is float and not r.get(k,null) is int:return false
		if not is_finite(float(r[k])):return false
	if not _coord_valid(float(r.lat),float(r.lon)):return false
	if Plots.is_plot(str(r.definition_id)):
		if not _whole(r.get("created_day")) or int(r.created_day)<0 or int(r.created_day)>day:return false
		var dims:=_site_dimensions(d,int(r.orientation_deg))
		var site:=_plot_site(float(r.lat),float(r.lon),float(dims[0]),float(dims[1]),int(r.created_day))
		if site.submerged or float(site.slope_degrees)>float(d.max_slope_deg) or float(site.max_moisture)>.82:return false
		var sample:Dictionary=_world.sample(float(r.lat),float(r.lon),int(r.created_day))
		if absf(float(sample.get("height",INF))-float(r.height_m))>.05:return false
		if (float(site.max_moisture)>.67 or not site.hazards.is_empty() or bool(sample.get("climate",{}).get("storm",false))) and r.get("site_conditional")!=true:return false
	if d.site_rule=="forest_edge":
		if not _whole(r.get("created_day",null)) or int(r.created_day)<0 or int(r.created_day)>day:return false
		var original_day:int=int(r.created_day)
		var original_sample:Dictionary=_world.sample(float(r.lat),float(r.lon),original_day)
		var site:Dictionary=_world.assess_site(float(r.lat),float(r.lon),_radius(d)*2.0,original_day)
		var slope:=float(site.get("slope_degrees",INF))
		var moisture:=float(site.get("max_moisture",original_sample.get("soil_moisture",original_sample.get("moisture",0.5))))
		if not _woodland_margin(float(r.lat),float(r.lon),original_day,original_sample) or bool(site.get("submerged",true)) or site.get("result","prohibited")=="prohibited" or not is_finite(slope) or slope<0 or slope>float(d.max_slope_deg) or not is_finite(moisture) or moisture>0.82 or absf(float(original_sample.get("height",INF))-float(r.height_m))>.05:return false
	if d.site_rule=="river_pebble_margin":
		if not _whole(r.get("created_day",null)) or int(r.created_day)<0 or int(r.created_day)>day:return false
		var original_day:int=int(r.created_day)
		var original_sample:Dictionary=_world.sample(float(r.lat),float(r.lon),original_day)
		var site:Dictionary=_world.assess_site(float(r.lat),float(r.lon),_radius(d)*2.0,original_day)
		var slope:=float(site.get("slope_degrees",INF))
		var moisture:=float(site.get("max_moisture",original_sample.get("soil_moisture",original_sample.get("moisture",0.5))))
		if LooseGeometry.nearby_river_pebble(_world,float(r.lat),float(r.lon),original_day).is_empty() or bool(site.get("submerged",true)) or site.get("result","prohibited")=="prohibited" or not is_finite(slope) or slope<0 or slope>float(d.max_slope_deg) or not is_finite(moisture) or moisture>0.82 or "waterlogged" in site.get("hazards",[]) or "flood exposure" in site.get("hazards",[]) or absf(float(original_sample.get("height",INF))-float(r.height_m))>.05:return false
		if (moisture>0.67 or site.get("result")=="conditional" or not site.get("hazards",[]).is_empty()) and r.get("site_conditional")!=true:return false
	if Footpath.is_route(str(r.definition_id)):
		if not valid_orientation(r.get("orientation_deg",0)) or not _whole(r.get("created_day",null)) or int(r.created_day)<0 or int(r.created_day)>day:return false
		var historical:=Footpath.assess_site(_world,float(r.lat),float(r.lon),int(r.get("orientation_deg",0)),int(r.created_day),str(r.definition_id))
		if historical.get("result")=="prohibited" or float(historical.get("max_moisture",INF))>.82 or absf(float(historical.get("height_m",INF))-float(r.height_m))>.05:return false
		if historical.get("result")=="conditional" and r.get("site_conditional")!=true:return false
	for k in ["created_day","last_day","stage_index","stage_labor","crew","condition","repair_serial","repair_labor","cancelled_stage"]:
		if not _whole(r.get(k,null)):return false
	if int(r.created_day)<0 or int(r.created_day)>day or int(r.last_day)<int(r.created_day) or int(r.last_day)>day+1:return false
	if int(r.crew)<0 or int(r.crew)>MAX_CREW or int(r.condition)<0 or int(r.condition)>MAX_CONDITION or int(r.repair_serial)<0 or int(r.repair_serial)>4096 or int(r.repair_labor)<0:return false
	if not r.get("repair_log",null) is Array or not r.get("repair_active",null) is bool or not r.get("site_conditional",null) is bool or not _valid_techs(r.get("accepted_techs",null)):return false
	if Segmented.has(str(r.definition_id)) and "research."+Segmented.GATE not in r.accepted_techs:return false
	if ERA_ORDER.find(str(r.construction_era))<ERA_ORDER.find(str(d.era)):return false
	for t in d.techs:
		if t not in r.accepted_techs:return false
	if r.has("material_plan"):
		var required:=MaterialPlans.required_tech(_defs[r.definition_id],str(r.material_plan))
		if not required.is_empty() and required not in r.accepted_techs:return false
	var i:=int(r.stage_index)
	if i<0 or i>d.stages.size() or int(r.stage_labor)<0:return false
	var destroyed:=r.has("demolition")
	if r.has("construction_upgrade"):
		var u=r.construction_upgrade
		if not u is Dictionary or not _whole(u.get("speed_pct")) or not _whole(u.get("material_pct")) or not u.get("training_source") is String or not _whole(r.get("labor_remainder")) or int(r.labor_remainder)<0 or int(r.labor_remainder)>=100:return false
		if not str(u.training_source).is_empty() and Upgrades.ORGANIZATION not in r.accepted_techs:return false
		if int(u.speed_pct)!=Upgrades.speed(r.accepted_techs,not str(u.training_source).is_empty()) or int(u.material_pct)!=Upgrades.efficiency(r.accepted_techs) or (int(u.speed_pct)==0 and int(u.material_pct)==0):return false
		if int(r.stage_labor)==0 and int(r.labor_remainder)!=0:return false
	elif r.has("labor_remainder"):return false
	if r.has("training_completed_day"):
		if str(r.definition_id) not in Upgrades.TRAINING_IDS or not _whole(r.training_completed_day) or int(r.training_completed_day)<=int(r.created_day) or int(r.training_completed_day)>int(r.last_day) or r.status not in ["complete","repairing"]:return false
	if destroyed:
		var ev=r.demolition
		if r.status!="cancelled" or not _demolition_safe(d) or not ev is Dictionary or not _whole(ev.get("day")) or int(ev.day)<int(r.created_day) or int(ev.day)!=int(r.last_day) or int(ev.day)>day or not _whole(ev.get("hour")) or int(ev.hour)<0 or not _valid_techs(ev.get("techs")) or not _whole(ev.get("refund_pct")) or int(ev.refund_pct)!=Upgrades.salvage(ev.techs) or not ev.get("resources") is Dictionary:return false
		# Construction's first restore pass is before the hygiene owner.
		# A bound candidate sewer must have prepared the exact retired
		# endpoint identities and chronology; the session subsequently
		# validates the entire paid sewer and wash history before publish.
		if _exact_wastewater_endpoint(str(d.id)):
			var wastewater=_wastewater_provider()
			if wastewater==null or int(r.condition)<MIN_OPERATIONAL_CONDITION or not wastewater.can_restore_endpoint_demolition(r):return false
		var refund:=_demolition_refund(r,d,int(ev.refund_pct))
		if ev.resources.size()!=refund.size():return false
		for resource in refund:
			if not _whole(ev.resources.get(resource)) or int(ev.resources[resource])!=int(refund[resource]):return false
		if int(r.cancelled_stage)!=-1 or not str(r.cancelled_receipt_status).is_empty() or bool(r.repair_active) or int(r.repair_labor)!=0 or int(r.crew)!=0 or not str(r.receipt).is_empty():return false
	var active:=str(r.status) in ["planned","building"]
	if r.has("automatic_waiting") and (typeof(r.automatic_waiting)!=TYPE_BOOL or not r.automatic_waiting or not active or not r.has("delivered_units") or int(r.crew)!=0):return false
	if r.has("delivered_units"):
		if not _whole(r.delivered_units) or int(r.delivered_units)<0:return false
		if i<d.stages.size() and (active or r.status=="cancelled"):
			var required:=_material_units(_stage_materials(r,d,i))
			if int(r.delivered_units)>required or (int(r.stage_labor)>0 and int(r.delivered_units)!=required):return false
			if active and str(r.receipt).is_empty() and int(r.delivered_units)>0 and not r.has("delivery_rows"):return false
		elif int(r.delivered_units)!=0:return false
	var completed:=str(r.status) in ["complete","repairing"] or destroyed
	if not active and not completed and r.status!="cancelled":return false
	if active or (r.status=="cancelled" and not destroyed):
		if i>=d.stages.size() or int(r.stage_labor)>int(d.stages[i].labor_hours) or int(r.condition)!=MAX_CONDITION or int(r.repair_serial)!=0 or int(r.repair_labor)!=0 or bool(r.repair_active):return false
		if r.status=="planned" and (i!=0 or int(r.stage_labor)!=0 or not str(r.receipt).is_empty()):return false
		if active and not str(r.receipt).is_empty() and str(r.receipt)!=_stage_receipt(str(r.id),i):return false
		if active and str(r.receipt).is_empty() and int(r.stage_labor)!=0:return false
		if r.status=="cancelled":
			if int(r.crew)!=0 or not str(r.receipt).is_empty() or int(r.cancelled_stage)!=i or str(r.cancelled_receipt_status) not in ["","released"]:return false
			if int(r.stage_labor)>0 and r.cancelled_receipt_status!="released":return false
	if r.status!="cancelled" and (int(r.cancelled_stage)!=-1 or not str(r.cancelled_receipt_status).is_empty()):return false
	if completed:
		if i!=d.stages.size() or int(r.stage_labor)!=0:return false
		if r.status=="complete" and (bool(r.repair_active) or int(r.repair_labor)!=0 or (int(r.crew)!=0 and not Portable.active(r)) or not str(r.receipt).is_empty()):return false
		if r.status=="repairing":
			if not bool(r.repair_active) or int(r.repair_serial)<1 or int(r.condition)>=MAX_CONDITION or int(r.repair_labor)>maxi(8,int(d.stages[0].labor_hours)/4):return false
			if not str(r.receipt).is_empty() and str(r.receipt)!=_repair_receipt(str(r.id),int(r.repair_serial)):return false
			if str(r.receipt).is_empty() and int(r.repair_labor)>0:return false
	var expected_logs:=int(r.repair_serial)-(1 if bool(r.repair_active) else 0)
	if expected_logs!=r.repair_log.size():return false
	var previous_day:=int(r.created_day)
	for j in r.repair_log.size():
		var ev=r.repair_log[j]
		if not ev is Dictionary or not _whole(ev.get("serial",null)) or int(ev.serial)!=j+1 or not _whole(ev.get("day",null)) or int(ev.day)<previous_day or int(ev.day)>int(r.last_day):return false
		previous_day=int(ev.day)
	return _valid_delivery_rows(r,d) and Portable.valid_record(r,_world,d,day)

func _save_seed_matches(value,version:int)->bool:
	if version>=2:
		return value is String and value.length()<=20 and value.is_valid_int() and str(value.to_int())==value and value.to_int()==_world_seed
	# Version 1 used JSON numbers. Reject every legacy value that could have
	# been rounded during serialization/parsing, including values beyond 2^53-1.
	if not (value is int or value is float):return false
	var numeric:=float(value)
	if not is_finite(numeric) or absf(numeric)>float(9007199254740991) or floor(numeric)!=numeric:return false
	return int(numeric)==_world_seed

func restore(data:Dictionary)->bool:
	# Validate incoming building state and existing production escrow without changing either.
	# Caller must configure same world and restore production before construction.
	if _world==null or _stock==null or not _whole(data.get("schema_version",null)) or int(data.schema_version) not in [1,2,SAVE_SCHEMA,MATERIAL_PLAN_SAVE_SCHEMA,TILE_SAVE_SCHEMA,UPGRADE_SAVE_SCHEMA]:return false
	var has_upgrades:=int(data.schema_version)==UPGRADE_SAVE_SCHEMA
	if has_upgrades!=(data.get("upgrade_policy")==Upgrades.POLICY) or (not has_upgrades and data.has("upgrade_policy")):return false
	var has_tiles:=int(data.schema_version)==TILE_SAVE_SCHEMA or (has_upgrades and data.has("tile_policy"))
	if has_tiles!=(data.get("tile_policy")==Tiles.POLICY) or (not has_tiles and data.has("tile_policy")):return false
	var has_plans:=int(data.schema_version)==MATERIAL_PLAN_SAVE_SCHEMA or ((has_tiles or has_upgrades) and data.has("material_plan_policy"))
	if has_plans and data.get("material_plan_policy") not in [MaterialPlans.POLICY,MaterialPlans.ADOBE_POLICY]:return false
	if not has_plans and data.has("material_plan_policy"):return false
	var incoming_fingerprint:=str(data.get("catalog_fingerprint",""))
	var predecessor_ids:Dictionary={}
	if incoming_fingerprint!=catalog_fingerprint():
		predecessor_ids=_predecessor_definition_ids(incoming_fingerprint)
		if predecessor_ids.is_empty():return false
	if not _save_seed_matches(data.get("world_seed",null),int(data.schema_version)):return false
	if not data.get("calendar_enabled",null) is bool or not _whole(data.get("calendar_offset",null)):return false
	for k in ["day","serial","crew_capacity","recipe_serial"]:
		if not _whole(data.get(k,null)):return false
	if int(data.recipe_serial)<0 or int(data.day)<0 or int(data.serial)<0 or int(data.serial)>MAX_INSTANCES or int(data.crew_capacity)<0 or int(data.crew_capacity)>(MAX_CREW if camp_center.is_empty() else MAX_CITY_WORKFORCE if tile_placement_enabled() else MAX_WORKFORCE):return false
	if not data.get("buildings",null) is Array or data.buildings.size()!=int(data.serial) or not data.get("pending",null) is Dictionary:return false
	var auto:Variant=data.get("auto_project",{})
	if not auto is Dictionary:return false
	if not auto.is_empty():
		if auto.size()!=3+int(auto.has("clear_target"))+int(auto.has("clear_paused")) or auto.get("policy")!=AUTO_PROJECT_POLICY or not auto.get("starter_yard") is String or not auto.get("stocked") is Array or auto.stocked.size()>STARTER_SUPPLY_IDS.size() or not tile_placement_enabled() or camp_center.size()!=2:return false
		var checked:Array=[]
		for res in auto.stocked:
			if res not in STARTER_SUPPLY_IDS or res in checked:return false
			checked.append(res)
		if str(auto.starter_yard).is_empty() and not checked.is_empty():return false
		if auto.has("clear_paused") and (auto.clear_paused!=true or auto.has("clear_target") or not str(auto.starter_yard).is_empty()):return false
		if auto.has("clear_target"):
			var point:Variant=auto.clear_target
			if not str(auto.starter_yard).is_empty() or not point is Array or point.size()!=2 or not (point[0] is float or point[0] is int) or not (point[1] is float or point[1] is int) or not _coord_valid(float(point[0]),float(point[1])) or _world.distance_m(float(point[0]),float(point[1]),camp_center[0],camp_center[1])>BasketStorage.REACH_M:return false
	var records:Dictionary={};var destinations:Dictionary={};var seen_portable:=false
	var day:=int(data.day);var used_crew:=0;var seen_plans:=false;var seen_adobe:=false;var seen_tiles:=false;var seen_upgrades:=false
	for r in data.buildings:
		if not r is Dictionary or not _valid_record(r,day,int(data.serial)) or records.has(r.id) or (r.has("delivered_units") and auto.is_empty()):return false
		if r.has("starter_provision_bins") and (r.starter_provision_bins!=true or auto.is_empty() or auto.get("starter_yard")!=r.id or r.definition_id!=Plots.STORAGE_YARD):return false
		if not predecessor_ids.is_empty() and not predecessor_ids.has(r.definition_id):return false
		if r.has("material_plan"):
			if not has_plans:return false
			seen_plans=true
			if MaterialPlans.is_adobe(str(r.material_plan)):
				seen_adobe=true
				if not predecessor_ids.is_empty() and (not predecessor_ids.has(MasonryCatalog.PREP) or not predecessor_ids.has(MasonryCatalog.ADOBE)):return false
		var orientation:Variant=r.get("orientation_deg",0)
		if Footpath.is_route(str(r.definition_id)) and int(data.schema_version)<SAVE_SCHEMA:return false
		if not valid_orientation(orientation) or (int(data.schema_version)>=SAVE_SCHEMA and not r.has("orientation_deg")) or (int(data.schema_version)<SAVE_SCHEMA and int(orientation)!=0):return false
		var copy:Dictionary=r.duplicate(true)
		if r.has("delivered_units"):copy.delivered_units=int(r.delivered_units)
		for delivery in copy.get("delivery_rows",[]):
			delivery.stage=int(delivery.stage);delivery.serial=int(delivery.serial);delivery.day=int(delivery.day)
			for res in delivery.requirements:delivery.requirements[res]=int(delivery.requirements[res])
			for source in delivery.sources:source.units=int(source.units)
		if r.has("construction_upgrade") or r.has("demolition") or r.has("training_completed_day"):
			if not has_upgrades:return false
			seen_upgrades=true
		if r.has("construction_upgrade"):
			for k in ["speed_pct","material_pct"]:copy.construction_upgrade[k]=int(copy.construction_upgrade[k])
			copy.labor_remainder=int(copy.labor_remainder)
		if r.has("training_completed_day"):copy.training_completed_day=int(copy.training_completed_day)
		if r.has("demolition"):
			for k in ["day","hour","refund_pct"]:copy.demolition[k]=int(copy.demolition[k])
			for k in copy.demolition.resources:copy.demolition.resources[k]=int(copy.demolition.resources[k])
		if r.has("tiles"):
			if not has_tiles:return false
			seen_tiles=true
			for key in copy.tiles:copy.tiles[key]=int(copy.tiles[key])
			if Plots.is_plot(str(r.definition_id)):copy.plot_width=int(copy.plot_width);copy.plot_depth=int(copy.plot_depth)
		copy["orientation_deg"]=int(orientation)
		for key in ["created_day","last_day","stage_index","stage_labor","crew","condition","repair_serial","repair_labor","cancelled_stage"]:copy[key]=int(copy[key])
		for key in ["lat","lon","height_m"]:copy[key]=float(copy[key])
		if copy.has("tiles"):
			var center:Array=_world.from_global_meters(float(copy.tiles.x)+float(copy.tiles.width)/2,float(copy.tiles.z)+float(copy.tiles.depth)/2)
			copy.lat=center[0];copy.lon=center[1]
		if copy.has("residential_parcel"):copy.residential_parcel=int(copy.residential_parcel)
		for event in copy.repair_log:event.serial=int(event.serial);event.day=int(event.day)
		Portable.normalize_record(copy,_world)
		records[r.id]=copy
		if r.has("portable_moves"):
			seen_portable=true
			if Portable.active(r):
				if destinations.size()>=Portable.MAX_ACTIVE:return false
				var destination:Dictionary=copy.portable_moves.back().to.duplicate(true)
				destination["definition_id"]=r.definition_id
				if _sites_overlap(r,destination):return false
				destinations[r.id]=destination
		if r.status in ["planned","building","repairing"] or Portable.active(r):used_crew+=int(r.crew)
	if seen_portable!=(data.get("portable_policy")==Portable.Policy) or (not seen_portable and data.has("portable_policy")):return false
	if has_plans!=seen_plans or has_tiles!=seen_tiles or has_upgrades!=seen_upgrades or seen_adobe!=(data.get("material_plan_policy")==MaterialPlans.ADOBE_POLICY):return false
	var demolition_ids:Dictionary={}
	var external:Dictionary={}
	if _stock.has_method("snapshot"):
		# All demolition credits remain visible to the orphan check, without
		# marshalling unrelated lifetime receipts, jobs and reservations.
		var stock_state:Dictionary=_stock.validation_external_snapshot("demolition:") if _stock.has_method("validation_external_snapshot") else _stock.snapshot()
		external=stock_state.get("external",{})
	for r in records.values():
		if r.has("construction_upgrade") and not str(r.construction_upgrade.training_source).is_empty():
			var source:Dictionary=records.get(r.construction_upgrade.training_source,{})
			if source.is_empty() or not source.has("training_completed_day") or int(source.training_completed_day)>int(r.created_day) or str(source.definition_id) not in Upgrades.TRAINING_IDS:return false
		if r.has("demolition"):
			if not _stock.has_method("snapshot"):return false
			if bool(data.calendar_enabled) and int(r.demolition.hour)!=int(data.calendar_offset)+int(r.demolition.day)*24:return false
			for res in r.demolition.resources:
				var rid:=Upgrades.receipt(str(r.id),str(res))
				var credit:Dictionary=external.get(rid,{})
				if credit.get("resource")!=res or int(credit.get("quantity",-1))!=int(r.demolition.resources[res]) or int(credit.get("hour",-1))!=int(r.demolition.hour):return false
				demolition_ids[rid]=true
	for rid in external:
		if str(rid).begins_with("demolition:") and not demolition_ids.has(rid):return false
	if _stock.has_method("jobs_snapshot"):
		var compact:bool=_stock.has_method("validation_job_ids") and _stock.has_method("validation_job")
		var actual_jobs:Dictionary={} if compact else _stock.jobs_snapshot()
		var job_ids:Array=_stock.validation_job_ids() if compact else actual_jobs.keys()
		var count:=0
		for jid in job_ids:
			var job:Dictionary=_stock.validation_job(str(jid)) if compact else actual_jobs[jid]
			if job.is_empty():return false
			if str(jid).begins_with("BUILDJOB-"):
				count+=1
				var job_n:=str(jid).substr(9)
				if job_n.length()!=8 or not job_n.is_valid_int() or int(job_n)<1 or int(job_n)>int(data.recipe_serial):return false
				var inst:=str(job.get("station_instance",""))
				if not records.has(inst) or Industry.station(str(records[inst].definition_id))!=str(job.get("station_type","")) or not Industry.supports_recipe(str(records[inst].definition_id),str(job.get("recipe_id",""))) or records[inst].status not in ["complete","repairing"]:return false
				if Glass.has(str(records[inst].definition_id)):
					if not tile_placement_enabled() or not Glass.matches(_defs[Glass.ID]) or not Glass.accepts(_stock.catalog.recipe(str(job.get("recipe_id","")))):return false
					var final_stage:Dictionary=_stock.reservation(_stage_receipt(inst,Glass.definition(Glass.ID).stages.size()-1))
					if final_stage.get("status")!="consumed" or int(final_stage.get("hour",-1))<0 or int(job.get("started_at",-1))<int(final_stage.hour):return false
				if WoodTool.has(str(records[inst].definition_id)):
					if not tile_placement_enabled() or not WoodTool.matches(_defs[WoodTool.ID]) or not WoodTool.accepts(_stock.catalog.recipe(str(job.get("recipe_id","")))):return false
					var final_stage:Dictionary=_stock.reservation(_stage_receipt(inst,WoodTool.definition(WoodTool.ID).stages.size()-1))
					if final_stage.get("status")!="consumed" or int(final_stage.get("hour",-1))<0 or int(job.get("started_at",-1))<int(final_stage.hour):return false
				if WoodTub.has(str(records[inst].definition_id)):
					if not tile_placement_enabled() or not WoodTub.matches(_defs[WoodTub.ID]) or not WoodTub.accepts(_stock.catalog.recipe(str(job.get("recipe_id","")))):return false
					var final_stage:Dictionary=_stock.reservation(_stage_receipt(inst,WoodTub.definition(WoodTub.ID).stages.size()-1))
					if final_stage.get("status")!="consumed" or int(final_stage.get("hour",-1))<0 or int(job.get("started_at",-1))<int(final_stage.hour):return false
				if Cobbler.has(str(records[inst].definition_id)):
					if not tile_placement_enabled() or not Cobbler.matches(_defs[Cobbler.ID]) or not Cobbler.accepts(_stock.catalog.recipe(str(job.get("recipe_id","")))):return false
					var final_stage:Dictionary=_stock.reservation(_stage_receipt(inst,Cobbler.definition(Cobbler.ID).stages.size()-1))
					if final_stage.get("status")!="consumed" or int(final_stage.get("hour",-1))<0 or int(job.get("started_at",-1))<int(final_stage.hour):return false
				var physical:=str(records[inst].definition_id)
				if PaidMetallurgy.has(physical):
					if not PaidMetallurgy.accepts(_defs[physical],_stock.catalog.recipe(str(job.get("recipe_id",""))),tile_placement_enabled()) or "research."+PaidMetallurgy.gate(physical) not in records[inst].accepted_techs:return false
					var metal_stage:Dictionary=_stock.reservation(_stage_receipt(inst,_defs[physical].stages.size()-1))
					if metal_stage.get("status")!="consumed" or int(metal_stage.get("hour",-1))<0 or int(job.get("started_at",-1))<int(metal_stage.hour):return false
				if ManualWorkshops.has(physical):
					if not tile_placement_enabled() or not ManualWorkshops.matches(_defs[physical]) or not ManualWorkshops.accepts(physical,_stock.catalog.recipe(str(job.get("recipe_id","")))) or "research."+ManualWorkshops.gate(physical) not in records[inst].accepted_techs:return false
					var final_stage:Dictionary=_stock.reservation(_stage_receipt(inst,_defs[physical].stages.size()-1))
					if final_stage.get("status")!="consumed" or int(final_stage.get("hour",-1))<0 or int(job.get("started_at",-1))<int(final_stage.hour):return false
				if Tailor.has(str(records[inst].definition_id)):
					if not tile_placement_enabled() or not Tailor.matches(_defs[Tailor.ID]) or not Tailor.accepts(_stock.catalog.recipe(str(job.get("recipe_id","")))) or "research."+Tailor.GATE not in records[inst].accepted_techs:return false
					var final_stage:Dictionary=_stock.reservation(_stage_receipt(inst,_defs[Tailor.ID].stages.size()-1))
					if final_stage.get("status")!="consumed" or int(final_stage.get("hour",-1))<0 or int(job.get("started_at",-1))<int(final_stage.hour):return false
				if records[inst].definition_id==Winnowing.ID:
					if not tile_placement_enabled() or not Winnowing.matches(_defs[Winnowing.ID]) or not Winnowing.accepts_recipe(_stock.catalog.recipe(str(job.get("recipe_id","")))):return false
				var blockers:Array=_defs[records[inst].definition_id].get("operation_blockers",[])
				if not blockers.is_empty() and not PaidKiln.accepts(_defs[records[inst].definition_id],_stock.catalog.recipe(str(job.get("recipe_id",""))),tile_placement_enabled()):
					var utility=_water_provider()
					var power=_power_provider()
					if Aromatic.accepts(_defs[records[inst].definition_id],_stock.catalog.recipe(str(job.recipe_id)),tile_placement_enabled()):
						var built:Dictionary=_stock.reservation(_stage_receipt(inst,_defs[Aromatic.STATION].stages.size()-1))
						if built.get("status")!="consumed" or int(built.hour)>int(job.started_at):return false
					elif Power.accepts(_defs[records[inst].definition_id],_stock.catalog.recipe(str(job.get("recipe_id",""))),tile_placement_enabled()):
						if power==null or not power.can_restore_job(job):return false
					elif utility==null or records[inst].definition_id!="BLD-000100" or blockers!=["Process water and cloth washing are not yet simulated"] or not utility.can_restore_felt(job):return false
			if str(job.get("status","")) in ["running","blocked_output"]:used_crew+=int(job.get("workers",0))
		if count!=int(data.recipe_serial):return false
	if used_crew>int(data.crew_capacity):return false
	if not auto.is_empty() and not str(auto.starter_yard).is_empty():
		var yard:Dictionary=records.get(auto.starter_yard,{})
		if yard.is_empty() or yard.definition_id!=Plots.STORAGE_YARD or not yard.has("delivered_units") or yard.get("starter_provision_bins")!=true:return false
	var restored_priorities:Dictionary={}
	if data.has("work_priorities"):
		var saved_priority:Variant=data.work_priorities
		if not saved_priority is Dictionary or saved_priority.size()!=2 or saved_priority.get("policy")!=WORK_PRIORITY_POLICY or not saved_priority.get("entries") is Dictionary or saved_priority.entries.is_empty() or saved_priority.entries.size()>MAX_WORK_PRIORITIES:return false
		for id in saved_priority.entries:
			if not id is String or not _whole(saved_priority.entries[id]) or int(saved_priority.entries[id]) not in [0,2]:return false
			if not records.has(id):
				if not id.begins_with("BUILDJOB-"):return false
				var serial:String=id.substr(9)
				if serial.length()!=8 or not serial.is_valid_int() or int(serial)<1 or int(serial)>int(data.recipe_serial) or id!="BUILDJOB-%08d"%int(serial):return false
				var job:Dictionary=_stock.job(id)
				if job.is_empty() or not records.has(str(job.station_instance)):return false
			restored_priorities[id]=int(saved_priority.entries[id])
	var pending:Dictionary=data.pending
	if bool(data.calendar_enabled):
		var now:=int(_stock.clock);var boundary:=int(data.calendar_offset)+day*24
		if now<boundary or now>boundary+24 or (not pending.is_empty() and now!=boundary+24):return false
	var processed:Dictionary={}
	if not pending.is_empty():
		if not _whole(pending.get("day",null)) or int(pending.day)!=day+1 or not pending.get("ids",null) is Array or not _whole(pending.get("cursor",null)):return false
		var ids:Array=records.keys();ids.sort()
		if pending.has("order_policy"):
			if pending.size()!=4 or pending.order_policy!=MATERIAL_PRIORITY_ORDER:return false
			var ordered:=_material_order(records,restored_priorities)
			if ordered==ids:return false
			ids=ordered
		elif pending.size()!=3:return false
		if pending.ids!=ids or int(pending.cursor)<0 or int(pending.cursor)>ids.size():return false
		for i in int(pending.cursor):processed[pending.ids[i]]=true
	for k in records:
		var a:Dictionary=records[k]
		if a.status!="cancelled" and int(a.last_day)!=day+(1 if processed.has(k) else 0):return false
	# Check historical placement overlap using only temporary derived buckets;
	# no live index is published until all state/stock validation passes.
	var ids:Array=records.keys();ids.sort()
	if _world is SphereWorld:
		var checked_cells:Dictionary={}
		var rank:=0
		for id in ids:
			var a:Dictionary=records[id]
			if a.status=="cancelled":continue
			for previous in _overlap_candidates(float(a.lat),float(a.lon),checked_cells,records):
				var b:Dictionary=records[previous]
				if _sites_overlap(a,b):return false
			_insert_candidate(checked_cells,id,a,rank)
			rank+=1
	else:
		for i in ids.size():
			var a:Dictionary=records[ids[i]]
			if a.status=="cancelled":continue
			for j in range(i+1,ids.size()):
				var b:Dictionary=records[ids[j]]
				if b.status=="cancelled":continue
				if _sites_overlap(a,b):return false
	for id in destinations:
		var target:Dictionary=destinations[id]
		for other in records:
			if other==id or records[other].status=="cancelled":continue
			if _sites_overlap(target,records[other]):return false
		for other in destinations:
			if other!=id and _sites_overlap(target,destinations[other]):return false
	var expected:=_expected_receipts(records)
	for receipt in expected:
		if not _reserved(receipt,expected[receipt].requirements,expected[receipt].status):return false
	if _stock.has_method("reservations_snapshot"):
		var all_receipt_ids:Array=_stock.validation_reservation_ids_matching("build:") if _stock.has_method("validation_reservation_ids_matching") else (_stock.validation_reservation_ids() if _stock.has_method("validation_reservation_ids") else _stock.reservations_snapshot().keys())
		for receipt in all_receipt_ids:
			if str(receipt).begins_with("build:") and not expected.has(receipt):return false
	if not _validate_delivery_sources(records,bool(data.calendar_enabled),int(data.calendar_offset)):return false
	var basket=BasketStorage.new()
	if not basket.restore(_stock,records,day,int(data.calendar_offset)):return false
	if data.has("storage_filters"):
		if data.storage_filters=={} or not basket.restore_filters(_stock,records,data.storage_filters):return false
	_basket_storage=basket
	automatic_construction=not auto.is_empty();starter_yard_id=str(auto.get("starter_yard",""));starter_stocked=auto.get("stocked",[]).duplicate();starter_clear_target=auto.get("clear_target",[]).duplicate();starter_auto_clear_paused=bool(auto.get("clear_paused",false))
	_delivery_sources={};_delivery_source_day=-1;_starter_stock_routes={};_starter_stock_route_day=-1
	_records=records;_work_priorities=restored_priorities;_portable_destinations=destinations;_occupied_cells.clear();_clear_nearest_cache();_occupation_rank=0;_path_layout_revision+=1
	_named_workday=-1;_named_crew_caps={}
	for id in _records:_index_occupation(id)
	_day=day;_serial=int(data.serial);_recipe_serial=int(data.recipe_serial);_calendar_enabled=bool(data.calendar_enabled);_calendar_offset=int(data.calendar_offset);_crew_total=int(data.crew_capacity);_pending=pending.duplicate(true)
	if not _pending.is_empty():_pending.day=int(_pending.day);_pending.cursor=int(_pending.cursor)
	return true

func catalog_fingerprint()->String:
	# Exact same immutable copied catalog bytes as all earlier save versions.
	# Avoid serializing thousands of definitions for every blueprint review
	# and save. configure() is the sole writer and invalidates this cache.
	if _catalog_hash.is_empty():_catalog_hash=JSON.stringify(_catalog).sha256_text()
	return _catalog_hash

func _predecessor_definition_ids(fingerprint:String)->Dictionary:
	# No arbitrary legacy hash allowlist. Recompute exact prior catalog from unchanged prefix,
	# including prior top-level metadata and its own earlier prefix declarations.
	var prior_counts:Array=[]
	for count in _catalog.get("compatible_prefix_counts",[]):
		var prior:=_catalog.duplicate(true)
		prior.records=_catalog.records.slice(0,int(count))
		if prior_counts.is_empty():prior.erase("compatible_prefix_counts")
		else:prior.compatible_prefix_counts=prior_counts.duplicate()
		if JSON.stringify(prior).sha256_text()==fingerprint:
			var allowed:Dictionary={}
			for row in prior.records:allowed[row.id]=true
			return allowed
		prior_counts.append(count)
	# Exact alternate current compact writer; normal prefix checks remain
	# primary and the helper authorizes only its reconstructed known IDs.
	return V1PaidAliases.developer_predecessor_ids(_catalog,fingerprint)

# The session owns the service and stock; weak reference avoids a cycle.
var _power_service:WeakRef
func set_power_service(provider)->void:_power_service=weakref(provider) if provider!=null else null
func _power_provider():return _power_service.get_ref() if _power_service!=null else null
func power_status(hub:String)->Dictionary:
	var power=_power_provider()
	return power.view(hub) if power!=null else {}
func power_quote(hub:String,day:int,techs:Array,era:String,type:String=Power.LOAD)->Dictionary:
	var power=_power_provider()
	return power.quote_for_hub(hub,day,techs,era,type) if power!=null else {}

func set_utility_service(provider)->void:
	## Trusted independent-session adapter only, never a player command.
	_utility_service=weakref(provider) if provider!=null else null

func _water_provider():
	# Session owns the utility; the back-reference must not cycle RefCounts.
	return _utility_service.get_ref() if _utility_service!=null else null

func solar_site_climate(id:String,day:int)->Dictionary:
	if not _records.has(id) or day<0 or day>_day:return {}
	var row:Dictionary=_records[id]
	if not SolarLight.matches(_defs.get(str(row.definition_id),{}),self):return {}
	var sample:Dictionary=_world.sample(float(row.lat),float(row.lon),day)
	var climate:Variant=sample.get("climate")
	return climate if climate is Dictionary else {}

var _outdoor_lighting_ref:WeakRef
func set_outdoor_lighting(provider)->void:
	_outdoor_lighting_ref=weakref(provider) if provider!=null else null
func local_light_view(instance_id:String,lat:float,lon:float,day:int)->Dictionary:
	if _outdoor_lighting_ref==null:return {}
	var service=_outdoor_lighting_ref.get_ref()
	var row:Dictionary=_records.get(instance_id,{})
	if service==null or row.is_empty() or (not Lights.has(str(row.definition_id)) and not SolarLight.matches(_defs.get(str(row.definition_id),{}),self) and not OilExtras.matches(_defs.get(str(row.definition_id),{}),self)):return {}
	var data:Dictionary=service.state(instance_id)
	if data.is_empty():return {}
	data["ready"]=_cache_boundary(day) and service.last_day==day and _coord_valid(lat,lon) and _world.distance_m(lat,lon,row.lat,row.lon)<=160.0
	return data

var _snack_market_ref:WeakRef
func set_snack_market(provider)->void:
	_snack_market_ref=weakref(provider) if provider!=null else null
func local_snack_market_view(instance_id:String,day:int)->Dictionary:
	if _snack_market_ref==null:return {}
	var service=_snack_market_ref.get_ref()
	var row:Dictionary=_records.get(instance_id,{})
	if service==null or row.is_empty() or not SnackCatalog.has(str(row.definition_id)):return {}
	var products:Dictionary=SnackCatalog.products(str(row.definition_id))
	var stock_rows:Array=[]
	for product in products:
		stock_rows.append({"resource":str(_stock.resource(product).get("name",product)),"owned":_stock.available(product),"price":int(products[product])})
	var sales:int=0;var coin:=0
	for sale in service.sales_on_day(day):
		if sale.station==instance_id:sales+=1;coin+=int(sale.price)
	return {"operational":is_operational(instance_id),"settled":_cache_boundary(day) and service.last_day==day,"sales":sales,"coin":coin,"products":stock_rows}

var _surface_worksites_ref:WeakRef
func set_surface_worksites(provider)->void:
	_surface_worksites_ref=weakref(provider) if provider!=null else null
func local_surface_view(instance_id:String,lat:float,lon:float,day:int,era:String)->Dictionary:
	if _surface_worksites_ref==null:return {}
	var service=_surface_worksites_ref.get_ref()
	if service==null:return {}
	return service.view(instance_id,lat,lon,day,era)

var _raw_tanks_ref:WeakRef
func set_raw_tanks(provider)->void:
	_raw_tanks_ref=weakref(provider) if provider!=null else null

func local_water_view(instance_id:String,lat:float,lon:float,day:int)->Dictionary:
	if _raw_tanks_ref!=null and RawWaterCatalog.supports(self,_defs.get(str(_records.get(instance_id,{}).get("definition_id","")),{})):
		var tanks=_raw_tanks_ref.get_ref()
		if tanks!=null:return tanks.ui_view(instance_id,lat,lon,day) if tanks.has_method("ui_view") else tanks.view(instance_id)
	var utility=_water_provider()
	return utility.view(instance_id,lat,lon,day) if utility!=null else {}

## Read-only local store report. Exact same reservation owner as deposit,
## retrieval and cargo. No inventory copy and no persistent counter.
const STORAGE_REPORT_RADIUS_M:=2000.0
const STORAGE_REPORT_PAGE:=12
func storage_sites_overview(lat:float,lon:float,day:int,cursor:String="",direction:String="after",limit:int=STORAGE_REPORT_PAGE)->Dictionary:
	if not _coord_valid(lat,lon) or not _cache_boundary(day) or limit<1 or limit>STORAGE_REPORT_PAGE or direction not in ["before","after"]:return {}
	if not cursor.is_empty() and (cursor.length()!=14 or not cursor.begins_with("BUILD-") or not cursor.substr(6).is_valid_int() or int(cursor.substr(6))<1):return {}
	var candidates:Array[String]=[]
	var totals:Dictionary={"sites":0,"capacity":0,"held":0,"lots":0,"incoming_slots":0,"free":0,"operational":0}
	var first:="";var last:=""
	# Existing occupation index prunes distant records. On legacy fixture
	# owners without the metric index, the existing fallback remains exact.
	for bucket in _local_center_buckets(lat,lon):
		for id in bucket:
			var row:Dictionary=_records[id]
			if row.status not in ["complete","repairing"] or not BasketStorage.supports(str(row.definition_id)) or not _approved_supply_custody(row):continue
			var distance:=float(_world.distance_m(lat,lon,float(row.lat),float(row.lon)))
			if not is_finite(distance) or distance>STORAGE_REPORT_RADIUS_M:continue
			var summary:Dictionary=_basket_storage.summary(str(id),str(row.definition_id),row)
			totals.sites+=1;totals.capacity+=int(summary.capacity);totals.held+=int(summary.used);totals.lots+=int(summary.lots);totals.incoming_slots+=int(summary.incoming)
			totals.free+=int(summary.capacity)-int(summary.used)-int(summary.incoming)
			if is_operational(str(id)):totals.operational+=1
			var key:=str(id)
			if first.is_empty() or key<first:first=key
			if last.is_empty() or key>last:last=key
			if not cursor.is_empty() and ((direction=="after" and key<=cursor) or (direction=="before" and key>=cursor)):continue
			candidates.insert(candidates.bsearch(key),key)
			if candidates.size()>limit:
				if direction=="before":candidates.pop_front()
				else:candidates.pop_back()
	var rows:Array[Dictionary]=[]
	for id in candidates:
		var row:Dictionary=_records[id]
		var summary:Dictionary=_basket_storage.summary(id,str(row.definition_id),row)
		var distance:=float(_world.distance_m(lat,lon,row.lat,row.lon))
		rows.append({"id":id,"definition_id":str(row.definition_id),"name":str(_defs[row.definition_id].name),"distance_m":roundi(distance),"capacity":int(summary.capacity),"held":int(summary.used),"lots":int(summary.lots),"incoming_slots":int(summary.incoming),"free":int(summary.capacity)-int(summary.used)-int(summary.incoming),"operational":is_operational(id),"in_reach":distance<=BasketStorage.REACH_M})
	var head:String=candidates.front() if not candidates.is_empty() else ""
	var tail:String=candidates.back() if not candidates.is_empty() else ""
	return {"day":day,"radius_m":int(STORAGE_REPORT_RADIUS_M),"totals":totals,"rows":rows,"first":head,"last":tail,"has_previous":not head.is_empty() and first<head,"has_next":not tail.is_empty() and last>tail}

# Pre-activation exterior shells can survive an old save. A shell without
# its historical paid research token does not acquire custody by loading it;
# normal fresh placements already carry the exact gate from the live owner.
func _approved_supply_custody(row:Dictionary)->bool:
	var type:=str(row.get("definition_id",""))
	if not StorageBuildings.aux_guarded(type):return true
	var gate:=StorageBuildings.aux_gate(type)
	return tile_placement_enabled() and StorageBuildings.aux_matches(_defs.get(type,{})) and StorageBuildings.CoastalDepot.site_admitted(_world,row) and (not research_active() or (research_family(type)==gate and "research."+gate in row.get("accepted_techs",[])))

func guarded_haul_endpoint_admitted(id:String)->bool:
	var row:Dictionary=_records.get(id,{})
	return StorageBuildings.aux_guarded(str(row.get("definition_id",""))) and _approved_supply_custody(row)

func local_cache_view(id:String,lat:float,lon:float,day:int)->Dictionary:
	var record:Dictionary=_records.get(id,{})
	var custody:=_approved_supply_custody(record)
	var liquid:=StorageBuildings.LiquidReservoir.liquid(_world,record,day)
	var view:Dictionary=_basket_storage.view(_world,_stock,record,is_operational(id) and custody and liquid,_cache_boundary(day),lat,lon)
	if custody and not liquid and not view.is_empty():view["reason"]="Frozen reservoir: held stock is conserved, access resumes after thaw."
	if not custody and not view.is_empty():view["reason"]="Historical exterior only. Build the paid researched supply store to access custody."
	if not view.is_empty() and StarterMarket.has(str(view.definition_id)) and _starter_distribution!=null:
		var owner=_starter_distribution.get_ref()
		if owner!=null:view["distribution"]=owner.view(id)
	return view

func _cache_boundary(day:int)->bool:
	return day==_day and not pending_work() and not _stock.is_tick_pending() and int(_stock.clock)==_calendar_offset+_day*24

func transfer_local_cache(raw:Dictionary,lat:float,lon:float,day:int)->Dictionary:
	if raw.get("api")!=1 or not raw.get("instance_id") is String:return _result(false,"Invalid cache command.")
	if not _stock.has_method("validation_reservation_ids"):return _result(false,"Storage unavailable for this backend.")
	var id:String=raw.instance_id
	var record:Dictionary=_records.get(id,{})
	if not _approved_supply_custody(record):return _result(false,"Historical exterior only. Build the paid researched supply store to access custody.")
	if not StorageBuildings.LiquidReservoir.liquid(_world,record,day):return _result(false,"Frozen reservoir: held stock is conserved, access resumes after thaw.")
	return _basket_storage.transfer(_world,_stock,record,is_operational(id),_cache_boundary(day),raw,lat,lon)

# A historical empty exterior can still load, but may not acquire a new
# tailoring job without its original paid Neolithic entitlement.
func _approved_tailoring(record:Dictionary)->bool:
	return Tailor.has(str(record.get("definition_id",""))) and tile_placement_enabled() and Tailor.matches(_defs.get(Tailor.ID,{})) and research_family(Tailor.ID)==Tailor.GATE and "research."+Tailor.GATE in record.get("accepted_techs",[])

# A pre-activation empty exterior stays inert without its historical paid
# placement token; a recipe still needs the independent current method.
func _approved_manual_workshop(record:Dictionary)->bool:
	var id:=str(record.get("definition_id",""))
	return ManualWorkshops.has(id) and tile_placement_enabled() and ManualWorkshops.matches(_defs.get(id,{})) and research_family(id)==ManualWorkshops.gate(id) and "research."+ManualWorkshops.gate(id) in record.get("accepted_techs",[])

func recipe_quote(instance_id:String,recipe_id:String,techs:Array,era:String,workers:int=1)->Dictionary:
	if not is_operational(instance_id):return {"ready":false,"reasons":["Building must be complete and operational"],"missing":{}}
	if pending_work():return {"ready":false,"reasons":["Construction clock busy"],"missing":{}}
	if not Industry.supports_recipe(str(_records[instance_id].definition_id),recipe_id):return {"ready":false,"reasons":["Recipe is not supported by this specialized workplace"],"missing":{}}
	if Glass.has(str(_records[instance_id].definition_id)):
		if not tile_placement_enabled() or not Glass.matches(_defs[Glass.ID]) or not Glass.accepts(_stock.catalog.recipe(recipe_id)) or "research."+Glass.GATE not in techs:
			return {"ready":false,"reasons":["Requires the exact paid Industrial glass workshop, canonical pane recipe and Industrial Industry research."],"missing":{}}
	if WoodTool.has(str(_records[instance_id].definition_id)):
		if not tile_placement_enabled() or not WoodTool.matches(_defs[WoodTool.ID]) or not WoodTool.accepts(_stock.catalog.recipe(recipe_id)) or "research."+WoodTool.GATE not in techs:
			return {"ready":false,"reasons":["Requires the exact paid Industrial wooden tool workshop, canonical flax-tool recipe and Industrial Industry research."],"missing":{}}
	if WoodTub.has(str(_records[instance_id].definition_id)):
		if not tile_placement_enabled() or not WoodTub.matches(_defs[WoodTub.ID]) or not WoodTub.accepts(_stock.catalog.recipe(recipe_id)) or "research."+WoodTub.GATE not in techs:
			return {"ready":false,"reasons":["Requires the exact paid Industrial wooden container workshop, canonical wash-tub recipe and Industrial Industry research."],"missing":{}}
	if Cobbler.has(str(_records[instance_id].definition_id)):
		if not tile_placement_enabled() or not Cobbler.matches(_defs[Cobbler.ID]) or not Cobbler.accepts(_stock.catalog.recipe(recipe_id)) or "research."+Cobbler.GATE not in techs:
			return {"ready":false,"reasons":["Requires the exact paid Industrial cobbler workshop, canonical wooden-clog recipe and Industrial Industry research."],"missing":{}}
	var physical:=str(_records[instance_id].definition_id)
	if PaidMetallurgy.has(physical):
		var family:=PaidMetallurgy.gate(physical)
		if not PaidMetallurgy.accepts(_defs[physical],_stock.catalog.recipe(recipe_id),tile_placement_enabled()) or research_family(physical)!=family or "research."+family not in _records[instance_id].accepted_techs or "research."+family not in techs:
			return {"ready":false,"reasons":["Requires the exact completed paid material workshop, original research and owned manual stock recipe."],"missing":{}}
	if ManualWorkshops.has(physical):
		if not _approved_manual_workshop(_records[instance_id]) or not ManualWorkshops.accepts(physical,_stock.catalog.recipe(recipe_id)) or "research."+ManualWorkshops.gate(physical) not in techs:
			return {"ready":false,"reasons":["Requires the original paid researched workshop and one exact existing manual recipe."],"missing":{}}
	if Tailor.has(str(_records[instance_id].definition_id)):
		if not _approved_tailoring(_records[instance_id]) or not Tailor.accepts(_stock.catalog.recipe(recipe_id)) or "research."+Tailor.GATE not in techs:
			return {"ready":false,"reasons":["Requires the original paid researched tailor workshop and an exact existing Neolithic linen garment recipe."],"missing":{}}
	if _records[instance_id].definition_id==Winnowing.ID:
		if not tile_placement_enabled() or not Winnowing.matches(_defs[Winnowing.ID]) or not Winnowing.accepts_recipe(_stock.catalog.recipe(recipe_id)) or "research."+Winnowing.GATE not in techs:
			return {"ready":false,"reasons":["Winnowing requires its exact paid yard, manual wheat recipe and original Neolithic research entitlement"],"missing":{}}
	# Structural condition is not proof that powered/cold/clean process services exist.
	var operational_blockers:Array=_defs[_records[instance_id].definition_id].get("operation_blockers",[])
	var service:Dictionary={}
	var power=_power_provider()
	var commissioned:=Power.accepts(_defs[_records[instance_id].definition_id],_stock.catalog.recipe(recipe_id),tile_placement_enabled())
	if commissioned and (power==null or not power.recipe_allowed(instance_id)):
		return {"ready":false,"reasons":["Electricity unavailable: commission the exact paid solar feeder and equipment first."],"missing":{}}
	var aromatic:=Aromatic.accepts(_defs[_records[instance_id].definition_id],_stock.catalog.recipe(recipe_id),tile_placement_enabled())
	if aromatic and (not research_active() or "research."+research_family(Aromatic.STATION) not in techs):
		return {"ready":false,"reasons":["Research the extraction workshop first"],"missing":{}}
	if not operational_blockers.is_empty() and not commissioned and not aromatic and not PaidKiln.accepts(_defs[_records[instance_id].definition_id],_stock.catalog.recipe(recipe_id),tile_placement_enabled()):
		var utility=_water_provider()
		if utility==null or not utility.exact_felt_type(instance_id,recipe_id,operational_blockers):return {"ready":false,"reasons":operational_blockers.duplicate(),"missing":{}}
		service=utility.quote_felt(instance_id)
		if not service.ok:return {"ready":false,"reasons":[str(service.reason)],"missing":{},"water_service":service}
	if workers<1 or workers+_sum_crew()>_crew_total:return {"ready":false,"reasons":["Insufficient assigned manual workforce"],"missing":{}}
	if not _stock.has_method("quote"):return {"ready":false,"reasons":["Production engine unavailable"],"missing":{}}
	var result:Dictionary=_stock.quote(recipe_id,Industry.station(str(_records[instance_id].definition_id)),techs,era,workers,instance_id)
	if aromatic:
		var space:Dictionary=_stock.aromatic_space(instance_id)
		result["process_storage"]=space
		result["process_supplies"]=Aromatic.SUPPLIES.duplicate()
		if int(space.free)<=0:result.reasons.append("Sealed process storage full")
		for key in Aromatic.SUPPLIES:
			var need:=int(Aromatic.SUPPLIES[key])-int(_stock.available(key))
			if need>0:result.missing[key]=need
		if not result.missing.is_empty():result.reasons.append("Requires feedstock, two rainwater, two dry firewood and a clay pot")
		result.ready=result.reasons.is_empty()
	if not service.is_empty():result["water_service"]=service
	if commissioned:result["power_service"]="Commissioned full duty only; weather or absent willing workers may pause this job. No guaranteed next-day output."
	return result

func start_recipe(instance_id:String,recipe_id:String,techs:Array,era:String,workers:int=1)->Dictionary:
	var q:=recipe_quote(instance_id,recipe_id,techs,era,workers)
	if not q.ready:return _result(false,"recipe_blocked",{"quote":q})
	if _recipe_serial>=99999999:return _result(false,"recipe_id_capacity")
	var job_id:="BUILDJOB-%08d"%(_recipe_serial+1)
	var has_service:bool=q.has("water_service")
	var utility=_water_provider()
	if has_service and (utility==null or not utility.begin_felt(job_id,instance_id)):return _result(false,"local_water_service_unavailable")
	var accepted:bool=_stock.start(recipe_id,job_id,Industry.station(str(_records[instance_id].definition_id)),techs,workers,era,instance_id)
	if has_service:utility.finish_felt(job_id,accepted)
	if not accepted:return _result(false,str(_stock.last_error))
	_recipe_serial+=1
	return _result(true,"",{"job_id":job_id,"job":_stock.job(job_id)})

## A requested shift is a maximum, not a command to named citizens. Both
## manual building crews and workshop jobs consume this same finite pool.
## The actual next-day career authorization remains the workforce owner.
func recipe_crew_quote(job_id:String)->Dictionary:
	if pending_work() or _stock.is_tick_pending():return _result(false,"Wait for the completed workday.")
	if not job_id.begins_with("BUILDJOB-"):return _result(false,"Unknown local production job.")
	var serial:=job_id.substr(9)
	if serial.length()!=8 or not serial.is_valid_int() or int(serial)<1 or int(serial)>_recipe_serial or job_id!="BUILDJOB-%08d"%int(serial):return _result(false,"Unknown local production job.")
	var job:Dictionary=_stock.job(job_id)
	if job.is_empty() or job.status not in ["running","blocked_output"] or job_id not in _stock.active_jobs():return _result(false,"Production job is no longer active.")
	var local:Dictionary=_records.get(str(job.station_instance),{})
	if local.is_empty() or local.status not in ["complete","repairing"]:return _result(false,"Unknown local production workplace.")
	var definition_id:=str(local.definition_id)
	var recipe:Dictionary=_stock.recipe(str(job.recipe_id))
	if recipe.is_empty() or Industry.station(definition_id)!=str(job.station_type) or str(recipe.workstation)!=str(job.station_type) or not Industry.supports_recipe(definition_id,str(job.recipe_id)):return _result(false,"Production job does not belong to this workplace.")
	var current:=int(job.workers)
	var remaining:=_crew_total-(_sum_crew()-current)
	if remaining<current:return _result(false,"Invalid shared workforce allocation.")
	var maximum:=mini(int(recipe.max_workers),remaining)
	# A damaged station may release requested crew, but cannot request more.
	if not is_operational(str(job.station_instance)):maximum=mini(maximum,current)
	return _result(true,"",{"job_id":job_id,"day":_day,"workers":current,"max_workers":maximum,"recipe_max_workers":int(recipe.max_workers),"available":remaining-current})

func set_recipe_workers(job_id:String,count:int,expected_day:int,expected_workers:int)->Dictionary:
	var q:=recipe_crew_quote(job_id)
	if not q.ok:return q
	if expected_day!=int(q.day) or expected_workers!=int(q.workers):return _result(false,"Job allocation changed; refresh and retry.")
	if count<0 or count>int(q.max_workers):return _result(false,"Requested crew exceeds the available workforce or recipe maximum.")
	if not _stock.set_workers(job_id,count):return _result(false,str(_stock.last_error))
	return _result(true,"Labor paused; reserved materials remain held." if count==0 else "Requested crew set to %d; citizens select willing shifts."%count,{"job_id":job_id,"workers":count})

func cancel_recipe(job_id:String)->Dictionary:
	if pending_work() or not job_id.begins_with("BUILDJOB-"):return _result(false,"invalid_job_or_clock_busy")
	var job:Dictionary=_stock.job(job_id)
	if job.is_empty() or not _records.has(str(job.station_instance)):return _result(false,"unknown_local_job")
	return _result(_stock.cancel(job_id),str(_stock.last_error))

## Bounded read-only settlement queue: current-stage requirements only,
## never aggregate a shared available unit independently across projects.
## No historical job scan or mutable record exposure.
const NEEDS_LIMIT:=16
func _needs_before(a:Dictionary,b:Dictionary)->bool:
	if a.priority!=b.priority:return int(a.priority)<int(b.priority)
	return str(a.id)<str(b.id)

func _needs_offer(rows:Array[Dictionary],row:Dictionary,limit:int)->void:
	if limit==0:return
	if rows.size()==limit and not _needs_before(row,rows[-1]):return
	rows.insert(rows.bsearch_custom(row,_needs_before),row)
	if rows.size()>limit:rows.pop_back()

func settlement_needs_snapshot(limit:int=NEEDS_LIMIT)->Dictionary:
	if limit<0 or limit>NEEDS_LIMIT or _stock==null or not _stock.has_method("active_jobs") or pending_work() or (_stock.has_method("is_tick_pending") and _stock.is_tick_pending()):
		return {"ok":false,"reason":"Workshop has not completed its current work boundary."}
	var rows:Array[Dictionary]=[]
	var projects:=0;var production:=0;var attention:=0;var repair_needs:=0;var cache_count:=0;var cache_used:=0;var cache_full:=0;var cache_rows:=0
	for r in _records.values():
		var status:String=r.status
		if status=="cancelled":continue
		var d:Dictionary=_record_definition(r)
		if BasketStorage.supports(str(r.definition_id)) and status in ["complete","repairing"]:
			var stored:Dictionary=_basket_storage.summary(r.id,str(r.definition_id),r)
			cache_count+=1;cache_used+=int(stored.used)
			if int(stored.used)>0:
				var full:bool=int(stored.used)==int(stored.capacity)
				cache_rows+=1
				if full:cache_full+=1;attention+=1
				_needs_offer(rows,{"kind":"cache","id":str(r.id),"name":str(d.name),"title":"Cache full" if full else "Stock stored locally","stage":"%d/%d units (not available to craft)"%[stored.used,stored.capacity],"priority":1 if full else 3,"crew":0,"missing":[],"more_missing":0},limit)
		var priority:=3;var title:="";var missing:Dictionary={};var stage:=""
		var crew:=int(r.crew)
		if status in ["planned","building","repairing"]:
			projects+=1
			var req:Dictionary
			if status=="repairing":req=d.maintenance;stage="Maintenance"
			else:
				var current:Dictionary=d.stages[int(r.stage_index)]
				req=_stage_materials(r,d,int(r.stage_index));stage=str(current.name)
			if str(r.receipt).is_empty():
				if status=="repairing":missing=_missing(req)
				else:missing=_local_construction_missing(r,_partial_remaining(r,req) if r.has("delivery_rows") else req)
			if not missing.is_empty():priority=0;title="Missing materials"
			elif crew==0:priority=1;title="Waiting for idle citizens" if automatic_work_requested(r) else "Awaiting crew"
			elif str(r.blocker).begins_with("ledger"):priority=0;title="Ledger check requires attention"
			else:title="Work queued" if status=="planned" else "Work in progress"
		elif status=="complete" and int(r.condition)<MIN_OPERATIONAL_CONDITION:
			repair_needs+=1;priority=1;title="Repair required";stage="Condition %.1f%%"%(float(r.condition)/100.0)
		else:continue
		if priority<3:attention+=1
		var shortage:Array[Dictionary]=[]
		var keys:=missing.keys();keys.sort()
		for i in mini(keys.size(),6):
			var k:String=keys[i]
			shortage.append({"id":k,"units":int(missing[k]),"name":str(_stock.resource(k).get("name",k))})
		_needs_offer(rows,{"kind":"project","id":str(r.id),"name":str(d.name),"title":title,"stage":stage,"priority":priority,"crew":crew,
			"missing":shortage,"more_missing":maxi(0,keys.size()-shortage.size())},limit)
	for id in _stock.active_jobs():
		if not str(id).begins_with("BUILDJOB-"):continue
		var j:Dictionary=_stock.job(id)
		if j.is_empty() or j.status not in ["running","blocked_output"]:continue
		var recipe:Dictionary=_stock.recipe(str(j.recipe_id))
		var crew:=int(j.workers)
		var priority:=3;var title:="Crafting"
		if j.status=="blocked_output":priority=0;title="Output stock limit reached"
		elif crew==0:priority=1;title="Production paused: no crew"
		production+=1
		if priority<3:attention+=1
		_needs_offer(rows,{"kind":"job","id":str(id),"name":str(recipe.get("name",j.recipe_id)),"title":title,
			"stage":"%d/%d crew-hours"%[int(j.labor_done),int(recipe.get("labor_hours",0))],"priority":priority,"crew":crew,
			"missing":[],"more_missing":0},limit)
	# Damaged completed buildings requiring repairs are additional needs,
	# not counted as active construction projects.
	return {"ok":true,"day":_day,"projects":projects,"production":production,"repair_needs":repair_needs,
		"attention":attention,"matches":projects+production+repair_needs+cache_rows,"cache_count":cache_count,"cache_used":cache_used,"cache_full":cache_full,"rows":rows}

## Only the V2 resident survival owner changes community staffing capacity.
## Preserve projects and material reservations while releasing surplus
## assigned labor, newest projects/jobs first, at a completed day boundary.
func reconcile_city_workforce(capacity:int)->bool:
	if not tile_placement_enabled() or camp_center.is_empty() or pending_work() or capacity<0 or capacity>MAX_CITY_WORKFORCE:return false
	var excess:=maxi(0,_sum_crew()-capacity)
	var ids:Array=_records.keys();ids.sort();ids.reverse()
	for id in ids:
		if excess<=0:break
		var row:Dictionary=_records[id]
		if row.status not in ["planned","building","repairing"] and not Portable.active(row):continue
		var release:=mini(excess,int(row.crew));row.crew-=release;excess-=release
		if release>0 and int(row.crew)==0 and automatic_construction and row.has("delivered_units") and row.status in ["planned","building"]:
			row["automatic_waiting"]=true
	if excess>0:
		var jobs:Array=_stock.active_jobs();jobs.sort();jobs.reverse()
		for id in jobs:
			if excess<=0:break
			var job:Dictionary=_stock.job(id)
			var workers:=int(job.get("workers",0));var remove:=mini(excess,workers)
			if remove>0 and not _stock.set_workers(id,workers-remove):return false
			excess-=remove
	if excess>0:return false
	_crew_total=capacity
	return true

func workforce_snapshot()->Dictionary:
	var used:=_sum_crew()
	return {"capacity":_crew_total,"used":used,"available":maxi(0,_crew_total-used)}

func _valid_techs(techs)->bool:
	if not techs is Array or techs.size()>256:return false
	for t in techs:
		if not t is String or t.is_empty() or t.length()>120:return false
	return true

func execute_command(cmd:Dictionary)->Dictionary:
	# Stable command boundary, suitable for replacement with a future native adapter.
	# caller, not presenter/UI, supplies current technology and era entitlement.
	if not _whole(cmd.get("api",null)) or int(cmd.api)!=SCHEMA:return _result(false,"unsupported_command_api")
	match str(cmd.get("action","")):
		"place":
			if not _valid_techs(cmd.get("techs",null)) or not cmd.get("accept_conditional",false) is bool or not cmd.get("definition_id",null) is String or not cmd.get("era","Stone Age") is String or not _whole(cmd.get("day",null)) or not (cmd.get("lat",null) is int or cmd.get("lat",null) is float) or not (cmd.get("lon",null) is int or cmd.get("lon",null) is float):return _result(false,"invalid_command")
			if not cmd.get("material_plan",MaterialPlans.STANDARD) is String:return _result(false,"invalid_material_plan")
			return place(str(cmd.get("definition_id","")),float(cmd.lat),float(cmd.lon),int(cmd.day),cmd.techs,bool(cmd.get("accept_conditional",false)),str(cmd.get("era","Stone Age")),cmd.get("orientation_deg",0),str(cmd.get("material_plan",MaterialPlans.STANDARD)),cmd.get("plot_width",0),cmd.get("plot_depth",0))
		"set_crew":
			if not _whole(cmd.get("workers",null)):return _result(false,"invalid_command")
			return set_crew(str(cmd.get("instance_id","")),int(cmd.workers))
		"transfer_project_worker":
			if cmd.size()!=7 or not cmd.get("source_id") is String or not cmd.get("target_id") is String or not _whole(cmd.get("day")) or not _whole(cmd.get("expected_source")) or not _whole(cmd.get("expected_target")):return _result(false,"invalid_command")
			return transfer_project_worker(cmd.source_id,cmd.target_id,int(cmd.day),int(cmd.expected_source),int(cmd.expected_target))
		"set_automatic_work":
			if cmd.size()!=7 or not cmd.get("instance_id") is String or not cmd.get("enabled") is bool or not _whole(cmd.get("day")) or not _whole(cmd.get("expected_crew")) or not cmd.get("expected_waiting") is bool:return _result(false,"invalid_command")
			return set_automatic_work(cmd.instance_id,cmd.enabled,int(cmd.day),int(cmd.expected_crew),cmd.expected_waiting)
		"set_work_priority":
			if cmd.size()!=6 or not cmd.get("work_id") is String or not _whole(cmd.get("priority")) or not _whole(cmd.get("day")) or not _whole(cmd.get("expected_priority")):return _result(false,"invalid_command")
			return set_work_priority(cmd.work_id,int(cmd.priority),int(cmd.day),int(cmd.expected_priority))
		"cancel":return cancel(str(cmd.get("instance_id","")))
		"demolish":
			if not cmd.get("instance_id") is String or not _valid_techs(cmd.get("techs")):return _result(false,"invalid_command")
			return demolish(cmd.instance_id,cmd.techs)
		"repair":return request_repair(str(cmd.get("instance_id","")))
		"redevelop_housing_appearance":
			if not cmd.get("instance_id") is String or not cmd.get("target_definition_id") is String or not _whole(cmd.get("day")) or not _valid_techs(cmd.get("techs")) or not cmd.get("era") is String:return _result(false,"invalid_command")
			return redevelop_housing_appearance(cmd.instance_id,cmd.target_definition_id,int(cmd.day),cmd.techs,cmd.era)
		"start_recipe":
			if not _valid_techs(cmd.get("techs",null)) or not cmd.get("instance_id",null) is String or not cmd.get("recipe_id",null) is String or not cmd.get("era","Stone Age") is String or not _whole(cmd.get("workers",null)):return _result(false,"invalid_command")
			return start_recipe(str(cmd.get("instance_id","")),str(cmd.get("recipe_id","")),cmd.techs,str(cmd.get("era","Stone Age")),int(cmd.workers))
		"set_recipe_workers":
			if cmd.size()!=6 or not cmd.get("job_id") is String or not _whole(cmd.get("workers")) or not _whole(cmd.get("day")) or not _whole(cmd.get("expected_workers")):return _result(false,"invalid_command")
			return set_recipe_workers(cmd.job_id,int(cmd.workers),int(cmd.day),int(cmd.expected_workers))
		"cancel_recipe":return cancel_recipe(str(cmd.get("job_id","")))
	return _result(false,"unknown_action")

func advance_calendar(target_day:int,budget:int)->Dictionary:
	# Recommended production integration: one authoritative ordered calendar.
	# Each day first completes its 24 workshop hours; then all building work,
	# maintenance wear and station availability are committed in deterministic
	# material-priority order (stable IDs for equal priority).
	# UI cannot mutate between the two boundaries. No wall-clock dependence.
	if not _stock.has_method("advance_budget") or _stock.get("clock")==null:return _result(false,"production_calendar_unavailable")
	if target_day<_day or (pending_work() and target_day<=_day) or target_day>40000000 or budget<1 or budget>100000:return _result(false,"invalid_calendar_target")
	if not _calendar_enabled:
		if not _pending.is_empty() or _stock.is_tick_pending() or int(_stock.clock)!=_calendar_offset+_day*24:return _result(false,"calendar_sync_required")
		_calendar_enabled=true
	var work:=0
	while work<budget and (_day<target_day or pending_work()):
		var boundary:=_calendar_offset+(_day+1)*24
		if boundary>SAFE_NUMBER:return _result(false,"production_clock_limit",{"day":_day,"work":work})
		if int(_stock.clock)<boundary or _stock.is_tick_pending():
			# A condition-failed station may not start the next production day.
			# Return escrow through the production authority. On capacity failure,
			# preserve job and pause calendar explicitly rather than advancing it.
			if not _stock.is_tick_pending():
				for jid in _stock.active_jobs():
					var j:Dictionary=_stock.job(jid)
					if str(jid).begins_with("BUILDJOB-") and not is_operational(str(j.station_instance)):
						if not _stock.cancel(jid):return _result(false,"damaged_station_has_unresolved_escrow",{"job_id":jid,"day":_day,"work":work})
			var q:Dictionary=_stock.advance_budget(boundary,budget-work)
			work+=int(q.work)
			if not q.complete:break
		if work>=budget:break
		var b:=advance_budget(_day+1,budget-work)
		if not b.ok:return b
		work+=int(b.work)
		if bool(b.pending):break
	return _result(true,"",{"day":_day,"work":work,"pending":_day<target_day or pending_work(),"production_clock":int(_stock.clock)})

## The caller owns this optional simulation and advances it once per game day.
func create_workforce(hub: Array, region: int, count: int, assets: Dictionary, stores: Dictionary) -> RefCounted:
	var workforce = preload("res://game/scripts/originai_workforce.gd").new()
	if workforce.start(self, _world, hub, region, count, assets, stores):
		return workforce
	return null

## The independent session retains the district. Advance exactly once per completed day.
# The attached workforce may not advance merely because a caller knows the
# owner reference and target day. Only this active owner dispatch grants it.
func permits_district_tick(district: RefCounted, target_day: int) -> bool:
	return _district_tick_target==target_day and target_day==_day+1 and _daily_workforce!=null and _daily_workforce.get_ref()==district

func follow_calendar(district:RefCounted)->bool:
	if district==null:
		_daily_workforce=null
		return true
	if _daily_workforce!=null and _daily_workforce.get_ref()!=district:
		return false
	if not district.bind_calendar(self,_day):
		return false
	_daily_workforce=weakref(district)
	return true
