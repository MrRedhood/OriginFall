class_name OriginFallIndependentSession
extends RefCounted
## Replaceable standalone authority for the development preview. The production
## and construction owners are not a second OriginAI engine. View consumers see
## copies of stable IDs + versioned commands. A future adapter must replace these
## local owners, never run two authoritative ledgers for the same stock.
const RouteStrip=preload("res://game/scripts/route_strip_planner.gd")
const Blueprint=preload("res://game/scripts/city_blueprint_planner.gd")
const PlanningCoverage=preload("res://game/scripts/city_planning_coverage.gd")
const ProductionCatalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Gather=preload("res://game/scripts/natural_gathering.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const WaterService=preload("res://game/scripts/local_water_service.gd")
const SiteClearance=preload("res://game/scripts/site_vegetation_assessment.gd")
const Cultivation=preload("res://game/scripts/cultivation.gd")
const CropFarms=preload("res://game/scripts/city_crop_farms.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const RecipeVariants=preload("res://game/scripts/city_recipe_variants.gd")
const RawWaterCatalog=preload("res://game/scripts/city_raw_water_catalog.gd")
const OilExtras=preload("res://game/scripts/city_oil_fixture_extras.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const OutdoorLighting=preload("res://game/scripts/city_outdoor_lighting.gd")
const RawTanks=preload("res://game/scripts/city_raw_water_tanks.gd")
const Haul=preload("res://game/scripts/city_local_haul.gd")
const Winnowing=preload("res://game/scripts/city_winnowing_yard.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const PaidMetallurgy=preload("res://game/scripts/city_paid_metallurgy.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const StorageBuildings=preload("res://game/scripts/city_storage_catalog.gd")
const TrainingBuildings=preload("res://game/scripts/city_training_buildings.gd")
const PublicSafety=preload("res://game/scripts/city_public_safety.gd")
const CommissionedPower=preload("res://game/scripts/city_commissioned_power.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const CityMoney=preload("res://game/scripts/city_citizen_money.gd")
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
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
const MasonryCatalog=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const AdobePlans=preload("res://game/scripts/city_adobe_material_plans.gd")
const StarterDistribution=preload("res://game/scripts/city_starter_distribution.gd")
const SnackMarket=preload("res://game/scripts/city_snack_market.gd")
const SurfaceWorksites=preload("res://game/scripts/city_surface_worksites.gd")
const HygieneCatalog=preload("res://game/scripts/city_hygiene_catalog.gd")
const Sewer=preload("res://game/scripts/city_sewer_network.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_care.gd")
const Leisure=preload("res://game/scripts/city_communal_leisure.gd")
const CitizenEducation=preload("res://game/scripts/city_citizen_education.gd")
const CULTIVATION_SCHEMA:=6
const QUOTA_SCHEMA:=7
const Quota=preload("res://game/scripts/production_quota.gd")
const SCHEMA:=4
const SUPPLEMENTAL_SCHEMA:=5
const WorldFlora=preload("res://planet_world.gd")
const LEGACY_SCHEMA:=3
const MAX_PAYLOAD:=48000000
const MAX_ENVELOPE:=MAX_PAYLOAD*2+4096
const SAVE_ENVELOPE_CHUNK_CHARS:=16384
const MAX_JSON_DEPTH:=64
const MAX_GAME_DAY:=40000000
const ERA:="Stone Age"
## Preview-only basic handcraft knowledge; not a canonical research/founder rule.
const TECHS=["stone_tools","wood.basic","wood.drying","stone.cut","stone.aggregate","fiber.prepare","fiber.rope","food.hearth"]
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
var research
const Camp=preload("res://game/scripts/settler_camp.gd")
var camp:Camp
var survival
var safety
var education
var civic
var hygiene
var sewer
var surface_worksites
var snack_market
var starter_distribution
var leisure
var haul
var lighting
var careers
var money
var player_trade
var commissioned_power
const ResidentialAllocation=preload("res://game/scripts/city_residential_allocation.gd")
var residential_allocation=ResidentialAllocation.new()
var workday:=-1
var workday_preused:=0
var workday_hunt_used:=0

func living_population()->int:return survival.living_count() if survival!=null else (camp.residents.size() if camp!=null else 0)
func living_residents()->Array:return survival.living_residents() if survival!=null else (camp.residents.duplicate(true) if camp!=null else [])
func extinct()->bool:return survival!=null and survival.living_count()==0

# Read-only diagnostics; fixed number of O(1) owner counts. An exhausted
# optional owner doesn't necessarily pause the whole calendar. Last reasons
# remain distinct from occupancy warnings and are not a new authority.
static func _ledger_headroom(used:int,limit:int)->Dictionary:
	var remaining:=maxi(0,limit-used)
	return {"used":used,"limit":limit,"remaining":remaining,
		"status":"full" if remaining==0 else ("warning" if remaining*10<=limit else "ok")}

func ledger_capacity_report()->Dictionary:
	if production==null:return {}
	var counts:Dictionary=production.ledger_capacity_counts()
	var owners:Dictionary={
		"production_receipts":_ledger_headroom(counts.receipts,Production.MAX_RECEIPTS),
		"production_jobs":_ledger_headroom(counts.jobs,Production.MAX_JOBS),
		"production_active_jobs":_ledger_headroom(counts.active_jobs,Production.MAX_ACTIVE)}
	var reasons:Dictionary={}
	if not production.last_error.is_empty():reasons["production"]=production.last_error
	if gathering!=null:
		owners["gathering_receipts"]=_ledger_headroom(gathering.receipts.size(),Gather.MAX_RECEIPTS)
		if gathering.ecology!=null and gathering.ecology.husbandry!=null:
			var husbandry=gathering.ecology.husbandry
			owners["livestock_history"]=_ledger_headroom(husbandry.history.size(),husbandry.MAX_HISTORY)
			if not husbandry.last_error.is_empty():reasons["livestock"]=husbandry.last_error
	if loose!=null:owners["loose_source_receipts"]=_ledger_headroom(loose.receipts.size(),Loose.MAX_RECEIPTS)
	if farms!=null:owners["crop_history"]=_ledger_headroom(farms.rows.size(),CropFarms.MAX_HISTORY)
	if haul!=null:owners["haul_work_history"]=_ledger_headroom(haul.worker_history.size(),Haul.MAX_HISTORY)
	if surface_worksites!=null:owners["surface_work_history"]=_ledger_headroom(surface_worksites._history.size(),SurfaceWorksites.MAX_HISTORY)
	if hygiene!=null:owners["hygiene_history"]=_ledger_headroom(hygiene._history.size(),Hygiene.MAX_HISTORY)
	if lighting!=null:owners["lighting_receipts"]=_ledger_headroom(lighting._receipts.size(),OutdoorLighting.MAX_RECEIPTS)
	if money!=null:owners["trade_receipts"]=_ledger_headroom(money._trade_receipts.size(),CityMoney.MAX_TRADES)
	if starter_distribution!=null:owners["starter_market_history"]=_ledger_headroom(starter_distribution._history.size(),StarterDistribution.MAX_HISTORY)
	if survival!=null:
		owners["thermal_fuel_history"]=_ledger_headroom(survival.thermal._fuel_count,survival.thermal.MAX_FUEL_HISTORY)
		owners["thermal_clothing_history"]=_ledger_headroom(survival.thermal.clothing.history.size(),survival.thermal.clothing.MAX_HISTORY)
		# Count reserved gestational identity slots too; no roster projection.
		var families=survival.families
		owners["lifetime_citizen_slots"]=_ledger_headroom(families.people.size()+families.gestations.size(),families.MAX_LIFETIME)
	var warnings:Array[String]=[]
	for severity:String in ["full","warning"]:
		for id:String in owners:
			if owners[id].status==severity:warnings.append(id)
	if not last_error.is_empty():reasons["session"]=last_error
	return {"owners":owners,"warnings":warnings,"last_reasons":reasons,
		"warning_threshold_percent_used":90,"capacity_extended":false}

func current_era()->String:return camp.era if camp!=null else ERA
func current_techs()->Array:return research.techs() if research!=null else (camp.skills if camp!=null else TECHS)

func found_camp(lat:float,lon:float,difficulty:String="normal",auto_projects:bool=false)->bool:
	# Current playable V2 worlds get the finite starter reserve exactly once.
	# Archived geography and explicit development fixtures retain the old
	# receipt policy. Restore never calls founding and never credits stock.
	var policy:int=Camp.OPENING_POLICY_CURRENT if world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and not _development_fixture else Camp.OPENING_POLICY_LEGACY
	var supplies:=Camp.opening_supplies(difficulty,policy)
	if supplies.is_empty():return false
	if not ready or camp!=null or district!=null or not synchronized(0) or construction.instance_count()!=0 or production.clock!=0:return false
	if not Camp.site(world,lat,lon).is_empty() or not production.inventory_snapshot().is_empty():return false
	var ledger:Dictionary=production.economy_index_snapshot()
	if ledger.is_empty() or not ledger.external.is_empty() or not ledger.reservations.is_empty() or not ledger.jobs.is_empty():return false
	for id in supplies:
		if not production.can_credit_external(id,supplies[id],"camp:"+id):return false
	for id in supplies:
		if not production.credit_external(id,supplies[id],"camp:"+id):return false
	camp=Camp.new();camp.populate(lat,lon,difficulty,policy);construction.assign_camp(camp.point)
	if Tiles.enabled(world) and not _development_fixture:
		survival=Survival.new(world,production,construction,camp)
		safety=PublicSafety.new(world,production,construction,camp)
		if gathering!=null:gathering.set_ranger_safety(safety)
		education=CitizenEducation.new(construction)
		civic=Civic.new(world,production,construction)
		hygiene=Hygiene.new(world,production,construction,camp)
		sewer=Sewer.new(world,construction,production,hygiene)
		if not construction.set_wastewater_service(sewer):return false
		starter_distribution=StarterDistribution.new(world,production,construction,camp)
		construction.set_starter_distribution(starter_distribution)
		snack_market=SnackMarket.new(world,production,construction,camp)
		construction.set_snack_market(snack_market)
		if loose!=null and not _initialize_surface_worksites(0):return false
		leisure=Leisure.new(world,production,construction,camp)
		haul=Haul.new(world,production,construction,construction._basket_storage)
		lighting=OutdoorLighting.new()
		if not lighting.configure(construction,production,0):return false
		construction.set_outdoor_lighting(lighting)
		careers=Careers.new(world,construction)
		money=CityMoney.new(world,construction)
		if not money.initialize(survival):return false
		player_trade=MaterialTrade.new(world,production,construction,money,haul,survival)
		commissioned_power=CommissionedPower.new(world,construction,production);construction.set_power_service(commissioned_power)
		if auto_projects and not construction.enable_automatic_construction():return false
	_refresh_age()
	return true

func _refresh_age()->void:
	if camp==null:return
	camp.update(construction,catalog,TECHS)
	quotas._techs=current_techs();quotas._era=camp.era

var catalog
var production
var construction
var district:RefCounted
var world
const WildlifeObservations=preload("res://game/scripts/wildlife_observations.gd")
var wildlife_observations=WildlifeObservations.new()
var definitions:Dictionary={}
var last_error:=""
var ready:=false
var gathering
var gather_serial:=0
var site_clearance
var _site_read_guard:Callable
var _site_async_enabled:=false
var loose
var loose_serial:=0
var water_service
var raw_tanks
var cultivation
var farms
var quotas
var save_status:Dictionary={}
var _development_fixture:=false
var _recovery_path:=""
var _recovery_previous_hash:=""
var _recovery_current_token:=""
var _verified_path:=""
var _verified_token:=""
var _verified_identity:=""
var _staged_token:=""

func _init(development_fixture:bool=false)->void:
	# QA caller only, never serialized and never exposed through player commands.
	_development_fixture=development_fixture

func configure(w,catalog_override=null)->bool:
	residential_allocation=ResidentialAllocation.new()
	world=w
	camp=null
	research=null
	pasture_trip={};pasture_notice="";area_order={};area_queue=[];area_progress={};_area_daily_shift={};area_report="";search_walks={}
	clearance_order={};_clearance_daily_shift={};clearance_notice="";_worker_clearance_adapter=null;_clearance_visuals=[]
	_starter_yard_cursor=0;_starter_yard_day=-1;_starter_yard_clear_candidate={};_starter_yard_clear_attempt_day=-1
	farms=null
	survival=null
	safety=null
	education=null
	civic=null
	hygiene=null
	sewer=null
	surface_worksites=null
	snack_market=null
	starter_distribution=null
	leisure=null
	haul=null
	lighting=null
	raw_tanks=null
	careers=null
	money=null;player_trade=null;commissioned_power=null
	workday=-1;workday_preused=0;workday_hunt_used=0
	wildlife_observations=WildlifeObservations.new()
	district=null
	_clear_recovery();_verified_path="";_verified_token="";_verified_identity=""
	catalog=catalog_override if catalog_override!=null else ProductionCatalog.new()
	var d=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	if not d is Dictionary or not catalog.valid:return false
	var routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
	definitions=preload("res://game/scripts/early_workplace_catalog.gd").expand(routes.expand_road(routes.expand(preload("res://game/scripts/campus_catalog.gd").expand(d))))
	definitions=preload("res://game/scripts/river_workplace_catalog.gd").expand(definitions)
	definitions=preload("res://game/scripts/civic_catalog.gd").expand(definitions)
	# The V1 planar session opts into append-only exact housing variants.
	if w.has_method("virtual_contract") and w.virtual_contract() in ["originfall.virtual_square.v1","originfall.virtual_square.v2","originfall.virtual_square.v3"]:
		definitions=preload("res://game/scripts/v1_variant_catalog.gd").expand(definitions)
	if Tiles.enabled(w):definitions=SnackCatalog.expand_specialty(CivicVariants.expand_public_leisure(PortableCatalog.expand(SnackCatalog.expand_meals(MasonryCatalog.expand(SnackCatalog.expand(SurfaceCatalog.expand(PracticalSchool.expand(SpecialStorage.expand_late(HygieneCatalog.expand(Lights.expand(RawWaterCatalog.expand(RecipeVariants.expand(HaulCatalog.expand(CivicVariants.expand_leisure(SpecialStorage.expand(CivicVariants.expand(ExtraHousing.expand(Industry.expand(StorageBuildings.expand(TrainingBuildings.expand(SafetyBuildings.expand(Plots.expand(definitions)))))))))))))))))))))))
	if Tiles.enabled(w):definitions=Exteriors.expand(definitions)
	if Tiles.enabled(w):definitions=Plots.expand_storage_yard(definitions)
	if Tiles.enabled(w):definitions=StarterMarket.expand(definitions)
	if Tiles.enabled(w):definitions=MetalWorks.expand(definitions)
	if Tiles.enabled(w):
		if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
			definitions=V1PaidAliases.expand(definitions)
			if definitions.is_empty():return false
		else:
			definitions=Census.expand(definitions)
			definitions=Grain.expand(definitions)
			definitions=Reserve.expand(definitions)
			definitions=Glass.expand(definitions)
			definitions=Segmented.expand(definitions)
			definitions=SeedBank.expand(definitions)
			definitions=WoodTool.expand(definitions)
			definitions=WoodTub.expand(definitions)
			definitions=Cobbler.expand(definitions)
	if Tiles.enabled(w):
		definitions=routes.Paved.expand(definitions)
		if definitions.is_empty():return false
	production=Production.new(catalog)
	construction=Construction.new()
	ready=construction.configure(world,production,definitions,0,2)
	close_site_clearance()
	site_clearance=null
	if ready:
		construction.require_site_clearance()
		water_service=WaterService.new(world,production,construction)
		ready=water_service.valid
		if ready:
			construction.set_utility_service(water_service)
			if Tiles.enabled(world):
				raw_tanks=RawTanks.new(world,production,construction,water_service)
				construction.set_raw_tanks(raw_tanks)
		cultivation=Cultivation.new(world,production,construction,water_service)
		if Tiles.enabled(world):
			farms=CropFarms.new(world,production,construction)
			if not farms.valid:ready=false
		quotas=Quota.new(construction,production,TECHS,ERA)
		if w.has_method("virtual_contract") and w.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and not _development_fixture:
			research=Research.new();research.bind(construction,catalog,TECHS)
	return ready

## Explicit opening population and separate reserves, no fabricated settlers.
func start_district(hub:Array, region:int, residents:int, assets:Dictionary, stores:Dictionary)->bool:
	if not ready or camp!=null or district!=null or construction.pending_work() or (quotas!=null and not quotas.rows.is_empty()):return false
	district=construction.create_workforce(hub,region,residents,assets,stores)
	if district==null:return false
	if not construction.follow_calendar(district):
		district=null
		return false
	return true

func ensure_gathering(ecology)->bool:
	if not ready or ecology==null or ecology.world!=world:return false
	if gathering==null or gathering.ecology!=ecology:
		gathering=Gather.new(ecology,production)
		loose=Loose.new(ecology,production)
	gathering.set_ranger_safety(safety)
	if survival!=null and surface_worksites==null and not _initialize_surface_worksites(survival.last_day):return false
	if site_clearance==null or site_clearance.ecology!=ecology:
		_bind_site_clearance(ecology)
	return gathering.valid and loose!=null and loose.valid

func _initialize_surface_worksites(day:int)->bool:
	if surface_worksites!=null:return true
	surface_worksites=SurfaceWorksites.new()
	if not surface_worksites.configure(world,production,construction,loose,day):surface_worksites=null;return false
	construction.set_surface_worksites(surface_worksites)
	if survival!=null:survival.bind_occupational_surface(surface_worksites)
	return true

func set_site_read_guard(guard:Callable)->void:
	# The preview owner supplies its actual focus-worker and calendar guard.
	_site_read_guard=guard
	if gathering!=null and gathering.ecology!=null:_bind_site_clearance(gathering.ecology)

func set_site_async_generation(enabled:bool)->void:
	_site_async_enabled=enabled
	if site_clearance!=null:site_clearance.set_async_generation(enabled)

# Opening dry stockyard is an actual auto-placed ordinary paid blueprint.
# One bounded candidate per settled UI poll; an outstanding asynchronous
# terrain/vegetation proof is never bypassed. Existing saves without the
# explicit new-player policy never acquire a new unsolicited site.
const STARTER_YARD_RINGS:=[12.0,22.0,34.0,48.0]
const STARTER_YARD_ANGLES:=8
var _starter_yard_cursor:=0
var _starter_yard_day:=-1
var _starter_yard_clear_candidate:Dictionary={}
var _starter_yard_clear_attempt_day:=-1

# A fallback must be otherwise suitable, fully and exactly surveyed, and
# every obstruction must be an actually reachable mapped whole tree.
func _starter_yard_clearable(q:Dictionary,day:int)->bool:
	if q.get("reason")!="vegetation_clearance_required" or not q.has("tiles") or not q.get("blockers",[]).is_empty():return false
	var vegetation:Dictionary=q.get("vegetation",{})
	var rows:Array=vegetation.get("obstructions",[])
	if rows.is_empty() or bool(vegetation.get("truncated",true)) or rows.size()!=int(vegetation.get("obstruction_count",-1)):return false
	for row in rows:
		if not bool(row.can_attempt_fell) or world.distance_m(q.lat,q.lon,row.latitude,row.longitude)>Gather.REACH_M or not Ecology.AnimalSites.accessible(world,row.latitude,row.longitude,day):return false
	return true

func _consider_starter_yard_clearance(q:Dictionary,day:int)->void:
	if not _starter_yard_clearable(q,day):return
	var count:int=int(q.vegetation.obstruction_count)
	if _starter_yard_clear_candidate.is_empty() or count<int(_starter_yard_clear_candidate.count):
		_starter_yard_clear_candidate={"point":[float(q.lat),float(q.lon)],"count":count}

func _starter_yard_quote(point:Array,day:int,side:int)->Dictionary:
	return construction.assess(Plots.STORAGE_YARD,float(point[0]),float(point[1]),day,current_techs(),current_era(),0,"standard",side,side)

func _starter_yard_pending_quote(q:Dictionary)->bool:
	return q.get("reason")=="site_clearance_unavailable" and str(q.get("vegetation",{}).get("reason","")).begins_with("Preparing exact seeded")

func _place_starter_yard(point:Array,day:int,side:int)->bool:
	# The ordinary player command also checks cultivation, research and
	# current day. Automatic placement never bypasses another owner.
	var result:Dictionary=command({"api":1,"action":"place","definition_id":Plots.STORAGE_YARD,"lat":float(point[0]),"lon":float(point[1]),"accept_conditional":true,"plot_width":side,"plot_depth":side},day)
	return bool(result.get("ok",false)) and construction.mark_starter_yard(str(result.instance.id))

func _queue_starter_yard_clearance(point:Array,day:int,side:int)->bool:
	if construction.starter_auto_clear_paused or not clearance_order.is_empty() or _starter_yard_clear_attempt_day==day:return false
	var q:Dictionary=_starter_yard_quote(point,day,side)
	if not _starter_yard_clearable(q,day):return false
	var order:Dictionary=queue_site_clearance(gathering.ecology,Plots.STORAGE_YARD,float(q.lat),float(q.lon),day,0,side,side)
	if not order.get("ok",false):return false
	_starter_yard_clear_attempt_day=day
	return construction.remember_starter_clear_target([float(q.lat),float(q.lon)])

func _try_starter_yard()->bool:
	if camp==null or construction==null or not construction.automatic_construction or not construction.starter_yard_id.is_empty() or site_clearance==null:return false
	var day:int=construction.current_day()
	if not synchronized(day) or not site_clearance._at_boundary(day):return false
	var side:=7 if camp.difficulty=="easy" else 6
	# Resume the exact auto-cleared target even after save/reload. The
	# existing named clearance owner completes first; then re-survey.
	if not construction.starter_clear_target.is_empty():
		if not clearance_order.is_empty():return false
		var target:Array=construction.starter_clear_target.duplicate()
		var verified:=_starter_yard_quote(target,day,side)
		if verified.ok and _place_starter_yard(target,day,side):return true
		if _starter_yard_pending_quote(verified):return false
		if _starter_yard_clearable(verified,day):
			if _queue_starter_yard_clearance(target,day,side):return true
			if _starter_yard_clear_attempt_day==day:return false
		# Terrain/occupation or unsupported vegetation changed. Never clear
		# or place at an invalid site; search legitimate alternatives.
		construction.starter_clear_target=[]
		_starter_yard_cursor=0;_starter_yard_clear_candidate={}
	if _starter_yard_cursor>=STARTER_YARD_RINGS.size()*STARTER_YARD_ANGLES:
		# Only after all bounded clear alternatives were tried may the
		# best fully clearable site be submitted to normal worker clearing.
		if not _starter_yard_clear_candidate.is_empty() and not construction.starter_auto_clear_paused:
			if not clearance_order.is_empty():return false
			var target:Array=_starter_yard_clear_candidate.point
			var current:=_starter_yard_quote(target,day,side)
			if current.ok and _place_starter_yard(target,day,side):return true
			if _starter_yard_pending_quote(current):return false
			if _starter_yard_clearable(current,day) and _queue_starter_yard_clearance(target,day,side):return true
			_starter_yard_clear_candidate={}
		if day==_starter_yard_day:return false
		_starter_yard_cursor=0;_starter_yard_clear_candidate={}
	_starter_yard_day=day
	var ring:int=_starter_yard_cursor/STARTER_YARD_ANGLES
	var angle:float=TAU*float(_starter_yard_cursor%STARTER_YARD_ANGLES)/STARTER_YARD_ANGLES
	var distance:float=STARTER_YARD_RINGS[ring]
	var point:Array=world.geodesic(camp.point[0],camp.point[1],cos(angle)*distance,sin(angle)*distance)
	var quote:=_starter_yard_quote(point,day,side)
	if quote.ok and _place_starter_yard(point,day,side):return true
	if _starter_yard_pending_quote(quote):return false
	if not construction.starter_auto_clear_paused:_consider_starter_yard_clearance(quote,day)
	_starter_yard_cursor+=1
	return false
func poll_site_clearance()->bool:
	if site_clearance==null:return false
	var changed:bool=site_clearance.poll()
	return _try_starter_yard() or changed

func close_site_clearance()->void:
	if site_clearance!=null:
		if site_clearance.ecology!=null and site_clearance.ecology.plants!=null:site_clearance.ecology.plants.set_occupation_guard()
		site_clearance.close()

func _bind_site_clearance(ecology)->void:
	construction.livestock_count=Callable(ecology,"pasture_count")
	construction.livestock_status=Callable(ecology,"pasture_view")
	close_site_clearance()
	site_clearance=SiteClearance.new()
	site_clearance.bind(world,ecology,gathering,_site_read_guard)
	site_clearance.bind_occupation(construction)
	if loose!=null and loose.has_method("set_wild_seed_occupation_guard"):loose.set_wild_seed_occupation_guard(Callable(construction,"vegetation_occupation"))
	site_clearance.set_async_generation(_site_async_enabled)
	# An invalid bounds manifest blocks placements but never disables unrelated resource gathering.
	construction.require_site_clearance(Callable(site_clearance,"assess"))

func clear_site_obstruction(ecology,definition_id:String,site_lat:float,site_lon:float,source_id:String,actor_lat:float,actor_lon:float,day:int,orientation_deg:Variant=0,plot_width:Variant=0,plot_depth:Variant=0)->Dictionary:
	# The preview dispatcher supplies its trusted current player/viewpoint coordinates
	# and game day. Never accept a caller-supplied fake candidate or inventory amount.
	if not ensure_gathering(ecology) or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):
		return {"ok":false,"reason":"Wait for the authoritative plant and workshop boundary"}
	if source_id.is_empty() or source_id.length()>160:
		return {"ok":false,"reason":"Invalid obstruction identity"}
	var site:Dictionary=construction.assess(definition_id,site_lat,site_lon,day,current_techs(),current_era(),orientation_deg,"standard",plot_width,plot_depth)
	if str(site.get("reason",""))!="vegetation_clearance_required":
		return {"ok":false,"reason":"Current proposed site does not have an eligible clearance assessment; resolve other blockers first"}
	for obstruction in site.get("vegetation",{}).get("obstructions",[]):
		if str(obstruction.id)!=source_id:continue
		if not bool(obstruction.can_attempt_fell):return {"ok":false,"reason":str(obstruction.reason)}
		# Existing finite mapped whole-tree transfer; no new stock source or clearance shortcut.
		var receipt:=gather_plant(ecology,obstruction.candidate,"wood",actor_lat,actor_lon)
		if not receipt.ok:receipt["reason"]=str(receipt.get("error","Clearing transfer refused"))
		return receipt
	return {"ok":false,"reason":"Selected source no longer overlaps the proposed site; refresh assessment"}

func collect_carcass(ecology,source_id:String,actor_lat:float,actor_lon:float)->Dictionary:
	# No user-supplied resource type, quantity, owner or source coordinates.
	if not ensure_gathering(ecology) or not synchronized(int(ecology.tick)/Ecology.DAY_TICKS) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"error":"Wait for the authoritative ecology and workshop boundary"}
	return ecology.collect_carcass(source_id,actor_lat,actor_lon,production,current_era(),true)

func record_wildlife_observation(ecology,source_id:String,actor_lat:float,actor_lon:float)->Dictionary:
	if not ensure_gathering(ecology) or not synchronized(int(ecology.tick)/Ecology.DAY_TICKS) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"error":"Wait for authoritative local observation boundary"}
	return wildlife_observations.record(ecology,source_id,actor_lat,actor_lon)

func feed_managed_animal(ecology,source_id:String,actor_lat:float,actor_lon:float)->Dictionary:
	# No player admission or ownership grant. Only the existing adapter
	# receipt can authorize a managed individual; the reserve spends actual stock.
	if not ensure_gathering(ecology) or not synchronized(int(ecology.tick)/Ecology.DAY_TICKS) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"error":"Wait for authoritative ecology and workshop boundary"}
	var acquired:=0
	for r in gathering.receipts.values():
		if r.get("resource_id")==Ecology.HAND_FEED_RESOURCE:acquired+=int(r.units)
	if acquired<=ecology.hand_feed_receipts.size():return {"ok":false,"error":"No verified acquired duckweed biomass for hand feeding"}
	return ecology.offer_hand_feed(source_id,actor_lat,actor_lon,production,current_era(),true)

func gather_plant(ecology,item:Dictionary,kind:String,actor_lat:float,actor_lon:float)->Dictionary:
	if not ensure_gathering(ecology) or not synchronized(int(ecology.tick)/Ecology.DAY_TICKS):return {"ok":false,"error":"Wait for game calendar"}
	if not ecology.plant_locations.has(item.get("id","")):
		if not gathering.register_candidate(item,actor_lat,actor_lon,true):return {"ok":false,"error":gathering.last_registration_error if not gathering.last_registration_error.is_empty() else "Selected plant is not an eligible reachable source"}
	var lane:="wood" if kind=="wood_reserve" else kind
	var quote:Dictionary=gathering.quote(item.id,lane,actor_lat,actor_lon,current_era(),true)
	if not quote.ready:return {"ok":false,"error":quote.reason}
	var units:int=int(quote.source_stock) if quote.whole else mini(10,int(quote.available))
	var serial:=gather_serial+1
	var command:Dictionary={"api":1,"action":"gather_plant","request_id":"manual:"+str(serial),"source_id":item.id,"quantity":units,"kind":lane}
	if kind=="wood_reserve":command["retain_mature"]=true
	var receipt:Dictionary=gathering.gather(command,actor_lat,actor_lon,current_era(),true)
	if receipt.ok:gather_serial=serial
	return receipt

## Explicit visible-plant action. The owner resolves the exact canonical loose
## source and verifies geographic identity before materialization; never grant
## stock or manufacture raw source records from an arbitrary UI payload.
func gather_selected_loose(ecology,item:Dictionary,resource_id:String,actor_lat:float,actor_lon:float)->Dictionary:
	if not ensure_gathering(ecology) or not synchronized(int(ecology.tick)/Ecology.DAY_TICKS):return {"ok":false,"error":"Wait for game calendar"}
	if not item.get("asset") is String or resource_id not in loose._plant_litter_resources(item.asset):return {"ok":false,"error":"No verified loose-resource mapping for this species"}
	if not gathering.register_candidate(item,actor_lat,actor_lon,true,true):return {"ok":false,"error":gathering.last_registration_error}
	var d:Dictionary=loose._branch_definition(item.id,resource_id,ecology.plant_locations)
	if d.is_empty():return {"ok":false,"error":"No verified loose-resource source"}
	return gather_loose(d.id,actor_lat,actor_lon,int(ecology.tick)/Ecology.DAY_TICKS)

func discover_nearby(actor_lat:float,actor_lon:float)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if loose==null or gathering==null or not synchronized(int(gathering.ecology.tick)/Ecology.DAY_TICKS) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return out
	out=loose.discover(actor_lat,actor_lon,current_era(),true)
	if not Ecology.CitizenHunting.enabled(world) or Ecology.CitizenHunting.feather_ready(construction,production,current_techs(),current_era()):
		out.append_array(gathering.ecology.shed_stock.discover(gathering.ecology,actor_lat,actor_lon,production,current_era(),true))
	out.sort_custom(func(a,b):return a.distance_m<b.distance_m if a.distance_m!=b.distance_m else a.id<b.id)
	return out

func gather_loose(source_id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if loose==null or not synchronized(day):return {"ok":false,"error":"Wait for game calendar"}
	if source_id.begins_with("SHED:"):
		if Ecology.CitizenHunting.enabled(world) and not Ecology.CitizenHunting.feather_ready(construction,production,current_techs(),current_era()):return {"ok":false,"error":"Requires Animal Processing Methods, Bronze Age textile workshop and owned stone blank"}
		if gathering==null or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"error":"Wait for the authoritative local collection boundary"}
		return gathering.ecology.shed_stock.collect(gathering.ecology,source_id,actor_lat,actor_lon,production,current_era(),true)
	var q:Dictionary=loose.quote(source_id,actor_lat,actor_lon,current_era(),true)
	if not q.ready:return {"ok":false,"error":q.reason}
	var serial:=loose_serial+1
	var result:Dictionary=loose.gather({"api":1,"action":"gather_loose","request_id":"manual:"+str(serial),"source_id":source_id,"quantity":mini(10,int(q.available))},actor_lat,actor_lon,current_era(),true)
	if result.ok:loose_serial=serial
	return result

func context(lat:float,lon:float)->Dictionary:
	var gates:Dictionary={}
	if research!=null:
		for id in research.gates:
			var lock:String=research.locked_building(id)
			if not lock.is_empty():gates[id]=lock
	return {"clearance_pending":clearance_order.get("sources",[]).size(),"clearance_notice":clearance_notice,"flora_revision":world.flora_revision() if world!=null and world.has_method("flora_revision") else 0,"city_v2":Tiles.enabled(world),"origincoin":money.purchase_state() if money!=null else {},"research_enabled":research!=null,"research_gates":gates,"camp":camp!=null,"milestone":camp.milestone(Construction.ERA_ORDER) if camp!=null else "","lat":lat,"lon":lon,"day":construction.current_day() if ready else 0,"techs":current_techs().duplicate(),"era":current_era(),"quota_enabled":ready and district==null and quotas!=null,"quota_rules":quotas.configuration() if ready and district==null and quotas!=null else {},"raw_tank_boundary":synchronized(construction.current_day()) if ready else false,"quota_boundary":synchronized(construction.current_day()) if ready else false}

# Selected Projects pane asks for a bounded read-only list, not a new
# workforce authority. Preference candidates must be eligible for next
# day's idle shift; actual assignment still depends on that day's jobs.
func livestock_keeper_options(pen:String)->Dictionary:
	if survival==null or gathering==null or gathering.ecology==null:return {}
	var h=gathering.ecology.husbandry
	if not h.pens.has(pen):return {}
	var preferred:String=h.preferred_keeper(pen)
	var options:Array=[{"id":"","name":"Automatic"}]
	var day:int=construction.current_day()+1
	var other_preferences:Dictionary={}
	for id in h.pens:
		if id!=pen and not h.preferred_keeper(id).is_empty():other_preferences[h.preferred_keeper(id)]=true
	for id in _idle_searchers(day,[]).slice(0,h.MAX_KEEPERS):
		if other_preferences.has(id):continue
		var person:Dictionary=survival.resident_profile(id)
		if not person.is_empty():options.append({"id":id,"name":str(person.display_name)})
	var preferred_name:=""
	if not preferred.is_empty():
		var person:Dictionary=survival.resident_profile(preferred)
		preferred_name=str(person.get("display_name",preferred))
		if not options.any(func(row):return row.id==preferred):options.append({"id":preferred,"name":preferred_name+" (unavailable)"})
	var actual:Array=[]
	for id in h.pens[pen].keepers:
		var person:Dictionary=survival.resident_profile(id)
		actual.append(str(person.get("display_name",id)))
	return {"options":options,"preferred":preferred,"preferred_name":preferred_name,"actual":actual}

# Explicit one-pen planning request; no daily scheduling, stock debit or
# second workforce allocation. Current willing candidates are not promised.
func livestock_supply_check(pen:String)->Dictionary:
	var day:int=construction.current_day()
	if survival==null or not synchronized(day) or gathering==null or gathering.ecology==null or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the completed settlement day."}
	var life=gathering.ecology
	return life.husbandry.supply_check(construction.get_instance(pen),life,construction,production,current_era(),day,_idle_searchers(day+1,[]).slice(0,life.husbandry.MAX_KEEPERS))

func _base_synchronized(day:int)->bool:
	return ready and construction.current_day()==day and not construction.pending_work() and not production.is_tick_pending() and (loose==null or (loose.clock==day and not loose.pending)) and water_service!=null and water_service.clock==day and not water_service.pending and (raw_tanks==null or raw_tanks.synchronized(day)) and (cultivation==null or cultivation.synchronized(day)) and (farms==null or farms.synchronized(day))

func _livestock_synchronized(day:int)->bool:
	return research==null or camp==null or gathering==null or gathering.ecology==null or gathering.ecology.husbandry.pens.is_empty() or gathering.ecology.husbandry.last_day==day

func synchronized(day:int)->bool:
	return _base_synchronized(day) and _livestock_synchronized(day) and (safety==null or safety.synchronized(day)) and (education==null or education.synchronized(day)) and (civic==null or civic.synchronized(day)) and (hygiene==null or hygiene.synchronized(day)) and (sewer==null or sewer.settled(day)) and (commissioned_power==null or commissioned_power.settled(day)) and (surface_worksites==null or surface_worksites.synchronized(day)) and (snack_market==null or snack_market.synchronized(day)) and (starter_distribution==null or starter_distribution.synchronized(day)) and (leisure==null or leisure.synchronized(day)) and (haul==null or haul.last_day==day) and (lighting==null or lighting.last_day==day) and (careers==null or careers.synchronized(day)) and (money==null or money.synchronized(day)) and (survival==null or survival.synchronized(day)) and (research==null or camp==null or research.last_day==day) and (quotas==null or quotas.settled(day))

func research_view(category:String="All",offset:int=0,limit:int=80,search:String="",branch:String="",status_filter:String="all")->Dictionary:
	if research==null or camp==null or not ready or production==null:return {}
	var out:Dictionary=research.query(construction,camp.rank,living_population(),category,offset,limit,search,branch,education.practical_staffed_ids() if education!=null else [],status_filter)
	# Presentation-only owner identity changes when a save replaces research.
	out["owner_key"]=str(research.get_instance_id())
	var counts:Dictionary=production.ledger_capacity_counts()
	out["horizon"]=Research.horizon_summary(out.get("tiers",[]),research.last_day,maxi(0,Production.MAX_RECEIPTS-int(counts.receipts)))
	return out

func _already_spent_workers(day:int)->int:
	if workday!=day:return 0
	return maxi(0,workday_preused-int(construction.workforce_snapshot().used))

func _research_day(day:int)->void:
	if research==null or camp==null or not _base_synchronized(day) or synchronized(day):return
	var named:bool=careers!=null and careers.has_workday(day)
	if named and not careers.finish_base_work(day,production,farms):last_error="Named daily work reconciliation failed";return
	var used:int=_already_spent_workers(day)+(farms.crew_spent_today if farms!=null else 0)
	if day>0 and gathering!=null and gathering.ecology!=null and Ecology.CitizenHunting.enabled(world):
		var attempts:int=int(gathering.ecology.hunting_state.attempts)
		var hunt_capacity:int=(2 if careers.authorize_hunt(day,gathering.ecology.hunting_state) else 0) if named else -1
		gathering.ecology.advance_citizen_hunt(camp,construction,production,current_techs(),current_era(),day,0 if named else used,hunt_capacity)
		if int(gathering.ecology.hunting_state.attempts)>attempts:workday_hunt_used=2
		used+=workday_hunt_used
	if named and not careers.record_hunt(day,workday_hunt_used==2,gathering.ecology.hunting_state if gathering!=null and gathering.ecology!=null else {}):last_error="Named hunting work reconciliation failed";return
	if named:
		var target_water:int=2*survival.living_count()
		var held_water:=0
		for resource in Survival.WATER_IDS:
			if catalog.has_resource(resource):held_water+=production.available(resource)
		held_water+=int(construction.accessible_starter_rations().get("rainwater",0))
		var offers:=32 if water_service!=null and not water_service.basins.is_empty() and held_water<target_water else 0
		var water_workers:Array=careers.authorize_water(day,offers)
		if water_service!=null:
			var collected:Dictionary=water_service.collect_for_workers(day,water_workers,float(camp.point[0]),float(camp.point[1]),target_water)
			if not collected.ok:last_error=str(collected.reason);return
		if not careers.record_water(day,water_service):last_error="Named water collection reconciliation failed";return
	var occupied:Array=careers.occupied_work_ids(day) if named else []
	# A bounded area shift may already have committed before a later owner
	# returned pending/error. Preserve its actual consumed worker slots.
	if named and int(_area_daily_shift.get("day",-1))==day:
		for id in _area_daily_shift.workers:
			if id not in occupied:occupied.append(id)
	if named and int(_clearance_daily_shift.get("day",-1))==day:
		for assignment in _clearance_daily_shift.assignments:
			if assignment.worker not in occupied:occupied.append(assignment.worker)
	if named:used=0
	if safety!=null and not safety.synchronized(day):
		var order:Dictionary=safety.advance_day(day,survival,current_techs(),current_era(),used,careers,occupied)
		if not order.ok:last_error=str(order.reason);return
	if safety!=null:
		for duty in safety.staff_assignments():occupied.append(str(duty.entity_id))
	if education!=null and not education.synchronized(day):
		var learning:Dictionary=education.advance_day(day,survival,current_techs(),current_era(),used,careers,occupied)
		if not learning.ok:last_error=str(learning.reason);return
	if education!=null:
		for teacher in education.teacher_assignments():occupied.append(str(teacher.entity_id))
		for student in education.view().attendance:occupied.append(str(student.entity_id))
	if civic!=null and not civic.synchronized(day):
		var support:Dictionary=civic.advance_day(day,survival,current_techs(),current_era(),used,careers,occupied)
		if not support.ok:last_error=str(support.reason);return
	var care_patients:Array=civic.benefits().keys() if civic!=null else []
	if civic!=null:
		for duty in civic.staff_assignments():occupied.append(str(duty.entity_id))
	if hygiene!=null and not hygiene.synchronized(day):
		var comfort:Dictionary=hygiene.advance_day(day,survival,current_techs(),current_era(),occupied,care_patients,careers)
		if not comfort.ok:last_error=str(comfort.reason);return
	if sewer!=null and not sewer.settled(day):
		var flow:Dictionary=sewer.advance_day(day)
		if not flow.ok:last_error=str(flow.reason);return
	if hygiene!=null:
		for duty in hygiene.staff_assignments():occupied.append(str(duty.entity_id))
		occupied.append_array(hygiene.benefits().keys())
	if haul!=null and haul.last_day!=day:
		var blocked:=occupied.duplicate()
		if civic!=null:
			blocked.append_array(civic.benefits().keys())
			for staff in civic.staff_assignments():blocked.append(str(staff.entity_id))
		var candidates:Array=careers.haul_candidates(day,blocked,survival,education,32) if haul.needs_workers() and careers!=null and careers.has_method("haul_candidates") else []
		var delivery:Dictionary=haul.advance_day(day,candidates)
		if not delivery.ok:last_error=str(delivery.reason);return
	if haul!=null:
		for shift in haul.daily_assignments(day):occupied.append(str(shift.entity_id))
	if surface_worksites!=null and not surface_worksites.synchronized(day):
		var blocked:=occupied.duplicate()
		blocked.append_array(care_patients)
		var collectors:Array=careers.surface_candidates(day,blocked,survival,education,32) if surface_worksites.needs_workers(current_era()) and careers!=null else []
		var collected:Dictionary=surface_worksites.advance_day(day,collectors,current_era(),loose_serial)
		if int(collected.get("serial",-1))>=loose_serial:loose_serial=int(collected.serial)
		if not collected.ok:last_error=str(collected.reason);return
	if surface_worksites!=null:
		for duty in surface_worksites.daily_assignments(day):occupied.append(str(duty.entity_id))
	if snack_market!=null and not snack_market.synchronized(day):
		var benefit_ids:Array=care_patients.duplicate()
		if hygiene!=null:benefit_ids.append_array(hygiene.benefits().keys())
		var retail:Dictionary=snack_market.advance_day(day,survival,current_techs(),current_era(),occupied,benefit_ids,careers,money)
		if not retail.ok:last_error=str(retail.reason);return
	if snack_market!=null:
		for duty in snack_market.staff_assignments(day):occupied.append(str(duty.entity_id))
		occupied.append_array(snack_market.benefits().keys())
	if named and (not pasture_trip.is_empty() or not area_order.is_empty() or not clearance_order.is_empty()) and not careers.synchronized(day):
		var excluded:=occupied.duplicate()
		excluded.append_array(care_patients)
		var searchers:=_idle_searchers(day,excluded)
		if not pasture_trip.is_empty():_pasture_shift(day,searchers,occupied)
		else:
			_clearance_shift(day,searchers,occupied)
			# A clearance shift takes only actual successful workers. Existing
			# queued wilderness searches use all remaining eligible adults.
			var cleared_walks:=search_walks.duplicate()
			_area_shift(day,searchers,occupied)
			if int(_clearance_daily_shift.get("day",-1))==day:
				for assignment in _clearance_daily_shift.assignments:
					if cleared_walks.has(assignment.worker):search_walks[assignment.worker]=cleared_walks[assignment.worker]
	if careers!=null and not careers.synchronized(day):
		var placement:Dictionary=careers.advance_day(day,survival,education,safety,civic,haul,hygiene,surface_worksites,snack_market)
		if not placement.ok:last_error=str(placement.reason);return
	if money!=null and not money.synchronized(day):
		var finances:Dictionary=money.advance_day(day,survival,careers,safety)
		if not finances.ok:last_error=str(finances.reason);return
	if survival!=null and not survival.synchronized(day):
		var tax:int=0
		var benefits:Dictionary=civic.benefits() if civic!=null else {}
		if hygiene!=null:
			for person in hygiene.benefits():benefits[person]=hygiene.benefits()[person]
		if snack_market!=null:
			for person in snack_market.benefits():benefits[person]=snack_market.benefits()[person]
		if leisure!=null:
			if not leisure.synchronized(day):
				if civic!=null:
					for staff in civic.staff_assignments():occupied.append(str(staff.entity_id))
				var visit:Dictionary=leisure.advance_day(day,survival,current_techs(),current_era(),occupied,benefits.keys())
				if not visit.ok:last_error=str(visit.reason);return
			var relief:Dictionary=leisure.benefits()
			for id in relief:benefits[id]=maxi(int(benefits.get(id,0)),int(relief[id]))
		# Actual completed sanitation visits and positive OriginCoin tax
		# payments, not mere facility ownership or a nominal tax setting.
		var washed:Array=hygiene.washed_ids() if hygiene!=null else []
		var taxed:Array=money.taxed_ids(day) if money!=null else []
		construction.release_starter_rations(day,survival)
		if starter_distribution!=null:
			var excluded:=occupied.duplicate()
			excluded.append_array(benefits.keys())
			if careers!=null:excluded.append_array(careers.view().actual_shifts.keys())
			if not pasture_trip.is_empty() and not str(pasture_trip.get("worker","")).is_empty():excluded.append(str(pasture_trip.worker))
			var supplied:Dictionary=starter_distribution.advance_day(day,survival,excluded,money!=null and money.active())
			if not supplied.ok:last_error=str(supplied.reason);return
			if not str(supplied.worker).is_empty():occupied.append(str(supplied.worker))
		var context:Dictionary={"techs":current_techs(),"shifts":careers.view().actual_shifts if careers!=null else {},"visits":leisure.view().visits_today if leisure!=null else [],"travellers":_area_daily_shift.get("workers",[]) if int(_area_daily_shift.get("day",-1))==day else []}
		var travellers:Array=context.travellers.duplicate()
		if int(_clearance_daily_shift.get("day",-1))==day:
			for row in _clearance_daily_shift.assignments:
				if str(row.worker) not in travellers:travellers.append(str(row.worker))
		if starter_distribution!=null and not starter_distribution.assignment(day).is_empty() and starter_distribution.assignment(day) not in travellers:travellers.append(starter_distribution.assignment(day))
		context.travellers=travellers
		var ration:Dictionary=survival.advance_day(day,tax,benefits,washed,taxed,context)
		if not ration.ok:last_error=str(ration.reason);return
		if construction.automatic_construction and not construction.starter_yard_id.is_empty():
			var excluded:=occupied.duplicate()
			excluded.append_array(benefits.keys())
			excluded.append_array(travellers)
			if careers!=null:excluded.append_array(careers.view().actual_shifts.keys())
			# Run only after the one authoritative ration commit for this
			# day. Re-entry cannot repeat this optional dry-stock movement.
			var stored_workers:Array=construction.stock_starter_yard(day,_idle_searchers(day,excluded))
			occupied.append_array(stored_workers)
	if starter_distribution!=null and not starter_distribution.assignment(day).is_empty() and starter_distribution.assignment(day) not in occupied:occupied.append(starter_distribution.assignment(day))
	if survival!=null and construction.crew_capacity()!=survival.workforce_capacity():
		if not construction.reconcile_city_workforce(survival.workforce_capacity()):last_error="Unable to reconcile surviving workforce";return
	if lighting!=null and lighting.last_day!=day:
		var result:Dictionary=lighting.advance_day(day)
		if not result.ok:last_error=str(result.reason);return
	# Human rations/services have already settled. Allocate only remaining
	# voluntary idle labor and owned stock to tomorrow's animal rations.
	if gathering!=null and gathering.ecology!=null and Tiles.enabled(world):
		var keepers_excluded:=occupied.duplicate()
		keepers_excluded.append_array(care_patients)
		if leisure!=null:keepers_excluded.append_array(leisure.benefits().keys())
		var keepers:=_idle_searchers(day,keepers_excluded)
		if not gathering.ecology.husbandry.prepare(day,gathering.ecology,construction,production,keepers,current_era()):
			last_error="Livestock: "+str(gathering.ecology.husbandry.last_error);return
	if haul!=null and money!=null and living_population()>0:haul.schedule_regional_replenishment(day,money)
	research.advance_day(day,construction,living_population(),education.practical_staffed_ids() if education!=null else [])

func residential_view(day:int)->Dictionary:
	if not ResidentialAllocation.eligible(self) or not synchronized(day):return {}
	var homes:Array=[]
	for id in ResidentialAllocation.HOMES:
		if research.locked_building(id).is_empty():homes.append({"id":id,"name":construction.definition(id).name,"capacity":construction.housing_capacity_for_definition(id)})
	var parcels:Array=[]
	for row in residential_allocation.rows:
		var status:="Disabled" if not row.enabled else "Awaiting demand and supplies"
		if not str(row.site).is_empty():status=str(construction.get_instance(row.site).get("status","Unavailable")).capitalize()
		parcels.append({"id":row.id,"name":construction.definition(row.definition_id).name,"status":status,"enabled":row.enabled,"site":row.site})
	return {"homes":homes,"parcels":parcels,"parcel_limit":ResidentialAllocation.MAX_PARCELS,"demand":residential_allocation.demand(self,day)}

func residential_review(id:String,point:Variant,orientation:int,day:int)->Dictionary:return residential_allocation.review(self,id,point,orientation,day)

func evaluate_residential(day:int)->bool:
	return not residential_allocation.evaluate(self,day).is_empty()

func quota_view()->Array[Dictionary]:
	return quotas.view() if quotas!=null and district==null and synchronized(construction.current_day()) else []

func advance(day:int,budget:int=48)->Dictionary:
	if not ready or budget<=0:return {"ok":false,"reason":"Workshop not initialized or invalid budget"}
	if day<construction.current_day():return {"ok":false,"reason":"Invalid calendar target"}
	if synchronized(day):
		evaluate_residential(day)
		return {"ok":true,"day":day,"pending":false}
	var current:int=construction.current_day()
	if commissioned_power!=null and commissioned_power.pending() and not construction.pending_work() and production.clock==current*24 and not production.is_tick_pending() and not commissioned_power.finish_day(current):return {"ok":false,"reason":"Commissioned power work reconciliation failed","pending":true}
	_research_day(current)
	if synchronized(current):evaluate_residential(current)
	if synchronized(day):
		return {"ok":true,"day":day,"pending":false}
	if _base_synchronized(current) and (not _livestock_synchronized(current) or (safety!=null and not safety.synchronized(current)) or (education!=null and not education.synchronized(current)) or (civic!=null and not civic.synchronized(current)) or (hygiene!=null and not hygiene.synchronized(current)) or (sewer!=null and not sewer.settled(current)) or (surface_worksites!=null and not surface_worksites.synchronized(current)) or (snack_market!=null and not snack_market.synchronized(current)) or (leisure!=null and not leisure.synchronized(current)) or (haul!=null and haul.last_day!=current) or (lighting!=null and lighting.last_day!=current) or (careers!=null and not careers.synchronized(current)) or (money!=null and not money.synchronized(current)) or (survival!=null and (not survival.synchronized(current) or construction.crew_capacity()!=survival.workforce_capacity()))):return {"ok":false,"reason":last_error,"day":current,"pending":true}
	# Finish an interrupted repeat pass before the next production day; it
	# consumes the same caller-owned budget and cannot re-run earlier rows.
	if _base_synchronized(current) and quotas!=null and not quotas.settled(current):
		var daily:Dictionary=quotas.advance(current,budget)
		if daily.ok and synchronized(current):evaluate_residential(current)
		return {"ok":daily.ok,"reason":daily.get("reason",""),"day":current,"work":daily.work,"pending":not synchronized(day)}
	# Never advance buildings beyond a local source/service day's obligation.
	# This keeps climate, wear and haul reconciliation on the same real day.
	var step_day:int=construction.current_day()
	if water_service.clock==step_day and not water_service.pending and (raw_tanks==null or raw_tanks.synchronized(step_day)) and (loose==null or (loose.clock==step_day and not loose.pending)) and (cultivation==null or cultivation.synchronized(step_day)) and (farms==null or farms.synchronized(step_day)):
		step_day=mini(day,step_day+1)
	if construction.pending_work():step_day=construction.current_day()+1
	if step_day>day or day<construction.current_day():return {"ok":false,"reason":"Invalid calendar target"}
	if Tiles.enabled(world) and workday!=step_day:
		workday=step_day;workday_preused=int(construction.workforce_snapshot().used);workday_hunt_used=0
		if careers!=null and step_day==construction.current_day()+1 and not construction.pending_work() and not careers.prepare_educated_workday(step_day,survival,production,farms,education):
			workday=-1
			return {"ok":false,"reason":"Could not prepare voluntary daily workforce","pending":true}
	if careers!=null and careers.has_workday(step_day) and (construction.current_day()<step_day or construction.pending_work() or production.is_tick_pending()) and not careers.apply_workday(step_day,production):return {"ok":false,"reason":"Could not restore daily workforce authorization","pending":true}
	if commissioned_power!=null and step_day>construction.current_day() and not commissioned_power.prepare_day(step_day,current_techs(),current_era()):return {"ok":false,"reason":"Could not prepare exact commissioned power duty","pending":true}
	var r:Dictionary=construction.advance_calendar(step_day,budget)
	if r.ok and commissioned_power!=null and not construction.pending_work() and construction.current_day()==step_day and not commissioned_power.finish_day(step_day):return {"ok":false,"reason":"Commissioned power work reconciliation failed","pending":true}
	_refresh_age()
	if not r.ok:last_error=str(r.get("reason","Calendar advancement failed"));return r
	var used:int=int(r.get("work",0))
	if loose!=null and loose.clock<step_day and not construction.pending_work() and construction.current_day()==step_day:
		if budget-used<=0:r["pending"]=true;return r
		var q:Dictionary=loose.advance_budget(step_day,budget-used)
		used+=int(q.work);r["work"]=used
		if not q.complete:r["pending"]=true;return r
	if not construction.pending_work() and construction.current_day()==step_day and (loose==null or (loose.clock==step_day and not loose.pending)) and water_service.clock<step_day:
		if budget-used<=0:r["pending"]=true;return r
		var q:Dictionary=water_service.advance_budget(step_day,budget-used)
		used+=int(q.work);r["work"]=used
		if not q.complete:r["pending"]=true;return r
	if raw_tanks!=null and water_service.clock==step_day and not water_service.pending and not construction.pending_work() and construction.current_day()==step_day and not raw_tanks.synchronized(step_day):
		if budget-used<=0:r["pending"]=true;return r
		var tanks:Dictionary=raw_tanks.advance_day(step_day)
		if not tanks.ok:last_error=str(tanks.reason);return tanks
		used+=1;r["work"]=used
	if cultivation!=null and water_service.clock==step_day and not water_service.pending and not construction.pending_work() and construction.current_day()==step_day and not cultivation.synchronized(step_day):
		if budget-used<=0:r["pending"]=true;return r
		var q:Dictionary=cultivation.advance_budget(step_day,budget-used)
		used+=int(q.work);r["work"]=used
		if not q.complete:r["pending"]=true;return r
	if farms!=null and water_service.clock==step_day and not water_service.pending and not construction.pending_work() and construction.current_day()==step_day and cultivation.synchronized(step_day) and not farms.synchronized(step_day):
		if budget-used<=0:r["pending"]=true;return r
		var named:bool=careers!=null and careers.has_workday(step_day)
		var q:Dictionary=farms.advance_budget(step_day,budget-used,0 if named else _already_spent_workers(step_day),careers.farm_capacity(step_day) if named else -1,current_techs(),current_era())
		used+=int(q.work);r["work"]=used
		if not q.complete:r["pending"]=true;return r
	_research_day(step_day)
	if _base_synchronized(step_day) and quotas!=null and not quotas.settled(step_day) and budget-used>0:
		var daily:Dictionary=quotas.advance(step_day,budget-used)
		if not daily.ok:return daily
		r["work"]=used+int(daily.work)
	r["pending"]=not synchronized(day)
	if synchronized(step_day):evaluate_residential(step_day)
	return r

func collect_rainwater(instance_id:String,actor_lat:float,actor_lon:float,day:int,units:int=10)->Dictionary:
	if water_service==null or not synchronized(day):return {"ok":false,"reason":"Wait for game calendar"}
	var q:Dictionary=water_service.basin_quote(instance_id,actor_lat,actor_lon,day)
	if not q.ok:return q
	return water_service.collect(instance_id,mini(units,int(q.available)),actor_lat,actor_lon,day,water_service.collection_serial+1)

func haul_rainwater(source:String,destination:String,actor_lat:float,actor_lon:float,day:int,units:int=10)->Dictionary:
	if water_service==null or not synchronized(day):return {"ok":false,"reason":"Wait for game calendar"}
	var q:Dictionary=water_service.haul_quote(source,destination,actor_lat,actor_lon,day)
	if not q.ok:return q
	return water_service.haul(source,destination,mini(units,int(q.available)),actor_lat,actor_lon,day,water_service.delivery_serial+1)

func cancel_water_haul(id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if water_service==null or not synchronized(day):return {"ok":false,"reason":"Wait for game calendar"}
	return water_service.cancel_haul(id,actor_lat,actor_lon,day)

func command_local_water(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	# Trusted root dispatcher supplies actual viewpoint/day. The request cannot
	# inject coordinates, stock, amount or knowledge permission.
	if raw.get("api")!=1 or raw.get("action")!="collect_rainwater" or not raw.get("instance_id") is String:
		return {"ok":false,"reason":"Invalid local water command"}
	return collect_rainwater(raw.instance_id,actor_lat,actor_lon,day,WaterService.MAX_TRANSFER)

const EXACT_SOURCE_TASKS:=["spring_water","halite"]+Loose.MineralOutcrop.ALL_RESOURCES+Loose.CoastalDebris.RESOURCES
const EXACT_SOURCE_CAMP_REACH_M:=160.0
const SEARCH_TASKS:=["wood","stone","seeds","crops","herbs","animals"]+EXACT_SOURCE_TASKS
# Transient presentation feed. No stock, worker or save ownership.
var search_walks:Dictionary={}
# Legacy head remains exactly the six-field area_order. Additional entries,
# progress and the completed current-day worker proof are optional save rows.
const MAX_AREA_ORDERS:=8
const MAX_AREA_VISITS_PER_DAY:=64
var area_order:Dictionary={}
var area_queue:Array=[]
var area_progress:Dictionary={} # stable order key -> checked raw cell prefix
var _area_daily_shift:Dictionary={}
var area_report:=""
const MAX_CLEARANCE_WORKERS:=4
const CLEARANCE_CAMP_REACH_M:=160.0
var clearance_order:Dictionary={}
var _clearance_daily_shift:Dictionary={}
var clearance_notice:=""
var _clearance_visuals:Array=[] # bounded presentation-only current shift
var _worker_clearance_adapter

func _clearance_center(order:Dictionary)->Array:
	var tile:Dictionary=order.tiles
	return world.from_global_meters(float(tile.x)+float(tile.width)/2.0,float(tile.z)+float(tile.depth)/2.0)

# Only a local, confirmed, ordinary city footprint. Derive its dimensions
# from construction, not saved arbitrary widths. Exact natural IDs are
# re-surveyed before each transfer, never converted directly into stock.
func _valid_clearance_order(raw:Variant,day:int,owner,settlement,adapter)->bool:
	if not raw is Dictionary:return false
	if raw.is_empty():return true
	if not Tiles.enabled(world) or settlement==null or raw.size()!=7 or not raw.get("definition") is String or not _whole(raw.get("day"),0,day) or not owner.valid_orientation(raw.get("orientation")) or not _whole(raw.get("plot_width"),0,200) or not _whole(raw.get("plot_depth"),0,200) or not Tiles.valid_rectangle(raw.get("tiles")):return false
	if not raw.get("sources") is Array or raw.sources.is_empty() or raw.sources.size()>SiteClearance.MAX_OBSTRUCTIONS:return false
	var d:Dictionary=owner.placement_definition(raw.definition,raw.plot_width,raw.plot_depth)
	if d.is_empty():return false
	var dims:=Tiles.dimensions(d,int(raw.orientation));var tile:Dictionary=raw.tiles
	if int(tile.width)!=dims.x or int(tile.depth)!=dims.y or tile.x+tile.width>world.side_length_m or tile.z+tile.depth>world.side_length_m:return false
	var center:=_clearance_center(raw)
	if center.size()!=2 or world.distance_m(center[0],center[1],settlement.point[0],settlement.point[1])>CLEARANCE_CAMP_REACH_M:return false
	var seen:Dictionary={}
	# Even a previously felled/aged source remains in the deterministic
	# geographic candidate roster. A fresh live assessment is stricter.
	var found:Dictionary=adapter._collect_candidates(center[0],center[1],float(tile.width)/2.0,float(tile.depth)/2.0)
	if not found.ok:return false
	var valid_sources:Dictionary={}
	for item in adapter._cache_rows:
		if not adapter.gathering.bindings.get(item.asset,{}).get("lanes",{}).has("wood") or not adapter._models.has(item.asset):continue
		var pos:Array=adapter._offset(center[0],center[1],item.lat,item.lon)
		var model:Dictionary=adapter._models[item.asset];var radius:=float(model.states.R1.radius_m)*float(item.scale)+SiteClearance.CLEARANCE_PADDING_M
		if world.distance_m(center[0],center[1],item.lat,item.lon)>Gather.REACH_M:continue
		if adapter._circle_rect(pos[0],pos[1],float(tile.width)/2.0,float(tile.depth)/2.0,radius):valid_sources[item.id]=true
	for id in raw.sources:
		if not id is String or id.length()>160 or seen.has(id) or not valid_sources.has(id):return false
		seen[id]=true
	return true

func queue_site_clearance(ecology,definition_id:String,site_lat:float,site_lon:float,day:int,orientation:Variant=0,plot_width:Variant=0,plot_depth:Variant=0)->Dictionary:
	if not Tiles.enabled(world) or camp==null or survival==null or not ensure_gathering(ecology) or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the settled local city calendar"}
	if not clearance_order.is_empty():return {"ok":false,"reason":"One clearance order is already pending; cancel it or wait"}
	var a:Dictionary=construction.assess(definition_id,site_lat,site_lon,day,current_techs(),current_era(),orientation,"standard",plot_width,plot_depth)
	if a.get("reason")!="vegetation_clearance_required" or not a.has("tiles"):return {"ok":false,"reason":"Review an actually obstructed, otherwise suitable site first"}
	var center:Array=[a.lat,a.lon]
	if world.distance_m(center[0],center[1],camp.point[0],camp.point[1])>CLEARANCE_CAMP_REACH_M:return {"ok":false,"reason":"Worker clearance is local: choose a site within 160 m of the camp"}
	var sources:Array=[]
	for row in a.vegetation.obstructions:
		if bool(row.can_attempt_fell) and world.distance_m(center[0],center[1],row.latitude,row.longitude)<=Gather.REACH_M and Ecology.AnimalSites.accessible(world,row.latitude,row.longitude,day):sources.append(str(row.id))
	if sources.is_empty():return {"ok":false,"reason":"No reachable mapped whole-tree obstruction can be felled by workers"}
	sources.sort()
	clearance_order={"definition":definition_id,"tiles":a.tiles.duplicate(true),"orientation":int(orientation),"plot_width":int(plot_width),"plot_depth":int(plot_depth),"day":day,"sources":sources}
	clearance_notice="Queued %d exact tree source(s); willing idle citizens can clear up to %d per game day. Review and place after the site is clear."%[sources.size(),MAX_CLEARANCE_WORKERS]
	return {"ok":true,"reason":clearance_notice,"pending":sources.size()}

func cancel_site_clearance(day:int)->Dictionary:
	if not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for a completed city day"}
	if clearance_order.is_empty():return {"ok":false,"reason":"No pending worker clearance"}
	if construction.automatic_construction and not construction.starter_clear_target.is_empty() and clearance_order.definition==Plots.STORAGE_YARD:
		var center:=_clearance_center(clearance_order)
		if world.distance_m(center[0],center[1],construction.starter_clear_target[0],construction.starter_clear_target[1])<.001:
			construction.cancel_starter_clear_target()
			_starter_yard_clear_candidate={}
	clearance_order={};_worker_clearance_adapter=null
	clearance_notice="Cancelled pending clearance; already gathered finite wood remains owned."
	return {"ok":true,"reason":clearance_notice}

func _worker_clearance_assess(day:int)->Dictionary:
	if _worker_clearance_adapter==null:
		_worker_clearance_adapter=SiteClearance.new()
		if not _worker_clearance_adapter.bind(world,gathering.ecology,gathering):return {}
	var center:=_clearance_center(clearance_order)
	# Use the dedicated bounded, synchronous geography cache inside this
	# already-settled base owner day. No UI guard is weakened or reused.
	construction.require_site_clearance(Callable(_worker_clearance_adapter,"assess"))
	var a:Dictionary=construction.assess(clearance_order.definition,center[0],center[1],day,current_techs(),current_era(),clearance_order.orientation,"standard",clearance_order.plot_width,clearance_order.plot_depth)
	construction.require_site_clearance(Callable(site_clearance,"assess"))
	return a

func _clearance_shift(day:int,workers:Array,occupied:Array)->void:
	if clearance_order.is_empty() or day<=int(clearance_order.day) or int(_clearance_daily_shift.get("day",-1))==day or workers.is_empty() or not _base_synchronized(day) or not gathering._boundary():return
	var permitted:Dictionary={}
	for id in _idle_searchers(day,occupied):permitted[id]=true
	var pool:Array=[]
	for id in workers:
		if permitted.has(id):pool.append(id);permitted.erase(id)
	if pool.is_empty():return
	workers=pool
	var a:=_worker_clearance_assess(day)
	if a.is_empty() or a.get("reason")=="site_clearance_unavailable":return
	if a.get("reason")!="vegetation_clearance_required":
		clearance_notice="Clearance finished or the site changed; review placement afresh."
		clearance_order={};_worker_clearance_adapter=null;return
	var rows:Dictionary={}
	for row in a.vegetation.obstructions:rows[row.id]=row
	var center:=_clearance_center(clearance_order)
	var assignments:Array=[];var pending:Array=[];_clearance_visuals=[]
	var protected_wait:=0
	for id in clearance_order.sources:
		if not rows.has(id):
			# A truncated list cannot prove the absent source is gone.
			if bool(a.vegetation.get("truncated",false)):pending.append(id)
			continue
		var row:Dictionary=rows[id]
		if not bool(row.can_attempt_fell) or assignments.size()>=mini(MAX_CLEARANCE_WORKERS,workers.size()) or not Ecology.AnimalSites.accessible(world,row.latitude,row.longitude,day):
			pending.append(id);continue
		if not gathering.ecology.plant_locations.has(id) and not gathering.register_candidate(row.candidate,center[0],center[1],true):
			pending.append(id);continue
		var q:Dictionary=gathering.quote(id,"wood",center[0],center[1],current_era(),true)
		if not q.get("ready",false) or not q.get("whole",false):
			pending.append(id);continue
		var worker:String=workers[assignments.size()]
		var request:="manual:"+str(gather_serial+1)+":clear:"+str(day)+":"+worker
		var command:Dictionary={"api":1,"action":"gather_plant","request_id":request,"source_id":id,"quantity":int(q.source_stock),"kind":"wood"}
		if q.has("ranger_protection"):command["retain_mature"]=true
		var receipt:Dictionary=gathering.gather(command,center[0],center[1],current_era(),true)
		if not receipt.ok or receipt.get("replayed",false):
			if q.has("ranger_protection"):protected_wait+=1
			pending.append(id);continue
		gather_serial+=1
		_clearance_visuals.append({"source":id,"asset":receipt.asset})
		assignments.append({"worker":worker,"receipt":request,"source":id})
		occupied.append(worker)
		search_walks[worker]={"point":[row.latitude,row.longitude],"day":day,"task":"wood"}
	if not assignments.is_empty():_clearance_daily_shift={"day":day,"assignments":assignments}
	clearance_notice="Worker clearance: %d actual trees felled today; %d exact sources pending. Review site before placing."%[assignments.size(),pending.size()]
	if protected_wait>0:clearance_notice+=" %d protected tree(s) need two other standing mature trees."%protected_wait
	if pending.is_empty():clearance_order={};_worker_clearance_adapter=null
	else:clearance_order.sources=pending

func take_clearance_visuals()->Array:
	var out:=_clearance_visuals
	_clearance_visuals=[]
	return out

func _valid_clearance_shift(raw:Variant,day:int,people,receipts:Dictionary,busy:Array)->bool:
	if not raw is Dictionary:return false
	var expected:Dictionary={}
	# The receipt key binds the named worker and day to the exact plant
	# transaction, including older workdays. Current shift cannot be erased
	# while retaining its production credit. One read-only restore pass.
	for request in receipts:
		if str(request).get_slice(":",2)!="clear":continue
		var r:Dictionary=receipts[request]
		var receipt_day:=int(r.get("ecology_tick",-1))/Ecology.DAY_TICKS
		var prefix:="manual:"+str(request).get_slice(":",1)+":clear:"+str(receipt_day)+":"
		if receipt_day<1 or receipt_day>day or not str(request).begins_with(prefix) or people==null:return false
		var id:String=str(request).substr(prefix.length())
		if not people.states.has(id) or r.get("kind")!="wood" or int(r.get("production_hour",-1))!=receipt_day*24:return false
		var st:Dictionary=people.states[id];var p:Dictionary=people.families.people[id]
		if int(p.joined_day)>=receipt_day or not people.families.adult(id,receipt_day) or int(st.death_day)>=0 and int(st.death_day)<receipt_day:return false
		if receipt_day==day:expected[id]=str(request)
	if raw.is_empty():return expected.is_empty()
	if raw.size()!=2 or not _whole(raw.get("day"),day,day) or day<1 or people==null or not raw.get("assignments") is Array or raw.assignments.is_empty() or raw.assignments.size()>MAX_CLEARANCE_WORKERS or raw.assignments.size()!=expected.size():return false
	var seen:Dictionary={}
	for a in raw.assignments:
		if not a is Dictionary or a.size()!=3 or not a.get("worker") is String or not a.get("receipt") is String or not a.get("source") is String:return false
		var id:String=a.worker
		if seen.has(id) or id in busy or expected.get(id)!=a.receipt:return false
		var receipt:Dictionary=receipts[a.receipt]
		if receipt.get("source_id")!=a.source:return false
		seen[id]=true
	return true

func _valid_area(order:Variant,day:int)->bool:
	if not order is Dictionary:return false
	if order.is_empty():return true
	if order.size()!=6 or order.get("task") not in SEARCH_TASKS or not Tiles.enabled(world):return false
	if order.task in Loose.MineralOutcrop.NativeRock.RESOURCES and not Loose.MineralOutcrop.NativeRock.enabled(world):return false
	for key in ["x","z","w","h","day"]:
		var value:Variant=order.get(key)
		if not (value is int or value is float) or not is_finite(value) or value<0 or value>100000000 or value!=int(value):return false
	return order.day<=day and order.w>=1 and order.w<=6 and order.h>=1 and order.h<=6 and (order.x+order.w)*32<=world.side_length_m and (order.z+order.h)*32<=world.side_length_m

## New exact source orders use the existing local worker queue, but
## do not let a worker teleport to a far-off camera position. Check all
## rectangle corners against the authoritative saved camp on enqueue/restore.
func _exact_source_area_local(order:Dictionary,settlement)->bool:
	if order.task not in EXACT_SOURCE_TASKS:return true
	if settlement==null or settlement.point.size()!=2:return false
	for x in [float(order.x)*32.0+.5,(float(order.x)+float(order.w))*32.0-.5]:
		for z in [float(order.z)*32.0+.5,(float(order.z)+float(order.h))*32.0-.5]:
			var p:Array=world.from_global_meters(x,z)
			if p.size()!=2 or world.distance_m(p[0],p[1],settlement.point[0],settlement.point[1])>EXACT_SOURCE_CAMP_REACH_M:return false
	return true

func _validate_area_queue(head:Variant,tail:Variant,progress:Variant,day:int,escort:bool,settlement=null)->Dictionary:
	if not _valid_area(head,day) or not tail is Array or tail.size()>=MAX_AREA_ORDERS or not progress is Dictionary or progress.size()>MAX_AREA_ORDERS:return {}
	if head.is_empty() and (not tail.is_empty() or not progress.is_empty()):return {}
	var all:Array=[] if head.is_empty() else [head]+tail
	if escort and not all.is_empty():return {}
	var normalized:Array=[];var checked:Dictionary={};var keys:Dictionary={};var previous:=-1
	for row in all:
		if not _valid_area(row,day) or row.is_empty() or int(row.day)<previous or (row.task=="animals" and all.size()!=1) or not _exact_source_area_local(row,settlement):return {}
		for other in normalized:
			if _area_overlap(other,row):return {}
		previous=int(row.day);var order:=_normalize_area(row);normalized.append(order);keys[_area_key(order)]=int(order.w)*int(order.h)
	for key in progress:
		if not key is String or not keys.has(key) or not _whole(progress[key],1,int(keys[key])-1):return {}
		checked[key]=int(progress[key])
	return {"head":normalized[0] if not normalized.is_empty() else {},"tail":normalized.slice(1),"progress":checked}

func _valid_area_shift(raw:Variant,day:int,people,serial:int,receipts:Dictionary,busy:Array)->bool:
	if not raw is Dictionary:return false
	# Loose ownership already validates monotone serial chronology. A newly
	# named source receipt must not survive erasure of its same-day worker
	# proof, nor become free to be collected by a second assigned shift.
	var named:Dictionary={}
	for n in range(serial,0,-1):
		var r:Dictionary=receipts.get("manual:"+str(n),{})
		if r.is_empty() or int(r.get("day",-1))!=day:break
		if r.has("worker_id"):named[r.worker_id]=n
	if raw.is_empty():return named.is_empty()
	if raw.size()!=4 or people==null or not _whole(raw.get("day"),day,day) or day<1 or not raw.get("workers") is Array or raw.workers.is_empty() or raw.workers.size()>Survival.Families.MAX_LIVING:return false
	if not _whole(raw.get("first_receipt"),1,serial+1) or not _whole(raw.get("last_receipt"),0,serial) or int(raw.first_receipt)>int(raw.last_receipt)+1 or int(raw.last_receipt)-int(raw.first_receipt)+1>MAX_AREA_VISITS_PER_DAY*3:return false
	var seen:Dictionary={}
	for id in raw.workers:
		if not id is String or seen.has(id) or id in busy or not people.states.has(id):return false
		var st:Dictionary=people.states[id];var p:Dictionary=people.families.people[id]
		if int(p.joined_day)>=day or not people.families.adult(id,day) or int(st.death_day)>=0 and int(st.death_day)<day:return false
		seen[id]=true
	for id in named:
		if not seen.has(id) or int(named[id])<int(raw.first_receipt) or int(named[id])>int(raw.last_receipt):return false
	for n in range(int(raw.first_receipt),int(raw.last_receipt)+1):
		var receipt:Dictionary=receipts.get("manual:"+str(n),{})
		if receipt.is_empty() or int(receipt.get("day",-1))!=day:return false
	return true

func _area_orders()->Array:
	return ([area_order]+area_queue) if not area_order.is_empty() else []
func pending_area_count()->int:return 0 if area_order.is_empty() else 1+area_queue.size()
func _area_key(order:Dictionary)->String:
	return "%s:%d:%d:%d:%d:%d"%[str(order.task),int(order.x),int(order.z),int(order.w),int(order.h),int(order.day)]
func _area_overlap(a:Dictionary,b:Dictionary)->bool:
	return int(a.x)<int(b.x)+int(b.w) and int(b.x)<int(a.x)+int(a.w) and int(a.z)<int(b.z)+int(b.h) and int(b.z)<int(a.z)+int(a.h)
func _normalize_area(order:Dictionary)->Dictionary:
	var out:=order.duplicate(true)
	for field in ["x","z","w","h","day"]:out[field]=int(out[field])
	return out
func _set_area_orders(orders:Array)->void:
	area_order=orders[0] if not orders.is_empty() else {}
	area_queue=orders.slice(1) if orders.size()>1 else []
	var retained:Dictionary={}
	for order in orders:
		var key:=_area_key(order)
		if area_progress.has(key):retained[key]=area_progress[key]
	area_progress=retained

func queue_area(task:String,lat:float,lon:float,w:int,h:int,day:int)->Dictionary:
	if not ready or camp==null or gathering==null or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the settlement to finish its day"}
	var existing:=_area_orders()
	if existing.size()>=MAX_AREA_ORDERS:return {"ok":false,"reason":"Search queue full (%d pending)"%MAX_AREA_ORDERS}
	# Livestock capture/escort has its own staged authority and remains
	# exclusive until completed. Resource work orders may run in parallel.
	if not pasture_trip.is_empty() or (task=="animals" and not existing.is_empty()) or existing.any(func(row):return row.task=="animals"):return {"ok":false,"reason":"Complete the single animal-search/escort order first"}
	var cell:String=Ecology.AnimalSites.cell_id(world,lat,lon)
	if cell.is_empty():return {"ok":false,"reason":"Tap wilderness on the map"}
	var parts:=cell.split(":")
	var order:={"x":int(parts[2]),"z":int(parts[3]),"w":w,"h":h,"day":day,"task":task}
	if not _valid_area(order,day):return {"ok":false,"reason":"Choose an area inside the world"}
	if task in Loose.MineralOutcrop.ALL_RESOURCES and not catalog.era_allows(current_era(),str(catalog.resource(task).get("era",""))):return {"ok":false,"reason":"Reach the resource era before collecting this mineral"}
	if not _exact_source_area_local(order,camp):return {"ok":false,"reason":"Exact source searches must stay within 160 m of the settlement marker"}
	for row in existing:
		if _area_overlap(row,order):return {"ok":false,"reason":"Search area overlaps a pending order; choose distinct terrain"}
	if task=="animals" and not construction.list_instances().any(func(r):return not Plots.pen_record(r).is_empty() and construction.structurally_ready(r.id)):
		return {"ok":false,"reason":"Finish a compatible pasture first"}
	existing.append(order);_set_area_orders(existing)
	area_report="";pasture_notice=""
	return {"ok":true,"reason":"Queued • %s • %d/%d pending; idle adults share next workday"%[task,pending_area_count(),MAX_AREA_ORDERS],"pending":pending_area_count()}

func cancel_area_orders(day:int)->Dictionary:
	if not ready or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the settlement to finish its day"}
	var count:=pending_area_count()
	if count==0:return {"ok":false,"reason":"No pending wilderness area orders"}
	_set_area_orders([])
	area_report="Cancelled %d pending search order(s); collected resources and completed work remain."%count
	return {"ok":true,"reason":area_report,"pending":0}

func _idle_searchers(day:int,excluded:Array)->Array:
	return survival.idle_search_ids(day,excluded) if survival!=null else []

func _area_take(source:String,pt:Array,quantity:int,totals:Dictionary,worker:String="")->void:
	var q:Dictionary=loose.quote(source,pt[0],pt[1],current_era(),true,true)
	if not q.get("ready",false):return
	var n:=int(q.available) if q.kind=="wild_seed" else mini(quantity,int(q.available))
	var command:Dictionary={"api":1,"action":"gather_loose","request_id":"manual:"+str(loose_serial+1),"source_id":source,"quantity":n}
	if not worker.is_empty():command["worker_id"]=worker
	var result:Dictionary=loose.gather(command,pt[0],pt[1],current_era(),true,true)
	if result.ok:
		loose_serial+=1
		totals[q.resource_id]=int(totals.get(q.resource_id,0))+n

# Scan a bounded raw-cell prefix. Unsurveyed cells remain pending rather
# than granting every cell's yield to a single worker. Existing finite loose
# receipts and terrain eligibility are still the only stock source.
func _exact_source_walk_ok(task:String,point:Array,day:int)->bool:
	if task not in EXACT_SOURCE_TASKS or camp==null or point.size()!=2:return false
	var distance:float=world.distance_m(camp.point[0],camp.point[1],point[0],point[1])
	if not is_finite(distance) or distance>EXACT_SOURCE_CAMP_REACH_M:return false
	var segments:=maxi(1,ceili(distance/10.0))
	for i in range(segments+1):
		var t:=float(i)/float(segments)
		var lat:=lerpf(float(camp.point[0]),float(point[0]),t)
		var lon:=lerpf(float(camp.point[1]),float(point[1]),t)
		if task=="spring_water":
			if not Loose.SpringSeep.point_accessible(world,lat,lon,day):return false
		elif task=="halite":
			if not Loose.HaliteCoast.accessible(world,lat,lon,day):return false
		elif task in Loose.CoastalDebris.RESOURCES:
			if not Loose.CoastalDebris.accessible(world,lat,lon,day):return false
		elif not Loose.MineralOutcrop.accessible(world,lat,lon,day):return false
	return true

func _area_points(order:Dictionary,day:int,slots:int)->Dictionary:
	var key:=_area_key(order);var cursor:=int(area_progress.get(key,0));var points:Array=[]
	var total:=int(order.w)*int(order.h)
	while cursor<total and points.size()<slots:
		var x:=int(order.x)+cursor%int(order.w);var z:=int(order.z)+floori(float(cursor)/int(order.w));cursor+=1
		var pt:Array=world.from_global_meters(x*32+16,z*32+16)
		if pt.size()!=2:continue
		if order.task in EXACT_SOURCE_TASKS:
			# A 32m coastal cell can have an underwater center while
			# containing a real dry salt crust at another point. Search
			# its exact source coordinates, never the adjacent ocean.
			var exact:Dictionary=loose.exact_area_source(str(order.task),pt[0],pt[1])
			if not exact.is_empty():pt=[exact.lat,exact.lon]
			if not _exact_source_walk_ok(str(order.task),pt,day):continue
		if Ecology.AnimalSites.accessible(world,pt[0],pt[1],day) and construction.vegetation_occupation(pt[0],pt[1],2.0).is_empty():points.append(pt)
	return {"points":points,"cursor":cursor,"total":total}

func _area_collect(order:Dictionary,day:int,workers:Array,points:Array,occupied:Array)->String:
	occupied.append_array(workers)
	for i in workers.size():
		var destination:Array=points[i%points.size()]
		search_walks[workers[i]]={"point":destination.duplicate(),"day":day,"task":order.task}
	var totals:Dictionary={};var task:String=order.task;var life=gathering.ecology
	for i in points.size():
		var pt:Array=points[i]
		if task in EXACT_SOURCE_TASKS:
			var source:Dictionary=loose.exact_area_source(task,pt[0],pt[1])
			if not source.is_empty() and i<workers.size():
				# Exact source lookup does not grant anything. The same
				# authoritative quote verifies a safe route from the camp,
				# unoccupied ground, weather, stock and worker-day limits.
				var worker:String=workers[i]
				search_walks[worker]={"point":[source.lat,source.lon],"day":day,"task":task}
				_area_take(source.id,camp.point,loose.EXACT_SOURCE_WORKER_MAX,totals,worker)
			continue
		var cell:String=Ecology.AnimalSites.cell_id(world,pt[0],pt[1])
		# Every searched cell has at least one actual assigned citizen. Extra
		# coworkers at the same cell improve yield within the old caps.
		var crew:=1+floori(float(workers.size()-1-i)/points.size())
		_area_take("wood:"+cell,pt,mini(8,crew*(2 if task=="wood" else 1)),totals)
		_area_take("stone:"+cell,pt,mini(8,crew*(2 if task=="stone" else 1)),totals)
		if task=="seeds":_area_take(cell,pt,4,totals)
		if task in ["herbs","crops"]:_area_take(task+":"+cell,pt,crew,totals)
		if task=="animals" and pasture_trip.is_empty():
			var site:Dictionary=life.animal_discovery_site(pt[0],pt[1])
			if site.is_empty() or life.managed_receipts.has(site.receipt):continue
			pasture_trip={"lat":pt[0],"lon":pt[1],"day":day-1,"phase":0,"worker":"","pen":""}
			_pasture_shift(day,[workers[i%workers.size()]],[])
	var lines:=PackedStringArray()
	for key in totals:lines.append("%d %s"%[totals[key],catalog.resource_name(key)])
	var report:="%s • %d citizens • %d cells • %s"%[task,workers.size(),points.size(),", ".join(lines) if not lines.is_empty() else "no stock found"]
	if task in ["seeds","herbs","crops"] and totals.keys().all(func(k):return k in ["oak_branch","cobble"]):report+=" • no "+task+" found"
	if task=="animals" and pasture_trip.is_empty():report+=" • no compatible animal captured"
	return report

func _area_shift(day:int,workers:Array,occupied:Array)->void:
	if int(_area_daily_shift.get("day",-1))==day:
		for id in _area_daily_shift.workers:
			if id not in occupied:occupied.append(id)
		return
	if area_order.is_empty() or workers.is_empty() or not loose._boundary():return
	var allowed:Dictionary={}
	for id in _idle_searchers(day,occupied):allowed[id]=true
	var pool:Array=[]
	for id in workers:
		if allowed.has(id):pool.append(id);allowed.erase(id)
	if pool.is_empty():return
	var orders:=_area_orders();var due:Array=[]
	for order in orders:
		if day>int(order.day):due.append(order)
	if due.is_empty():return
	# Preserve FIFO queue identity; rotate daily admission among due orders
	# so a shortage of workers cannot give the oldest area every shift.
	var offset:=posmod(day-int(due[0].day)-1,due.size())
	due=due.slice(offset)+due.slice(0,offset)
	var all_workers:Array=[];var done:Dictionary={};var reports:Array[String]=[]
	var first_receipt:=loose_serial+1;var remaining_visits:=MAX_AREA_VISITS_PER_DAY;search_walks={}
	for index in due.size():
		if pool.is_empty() or remaining_visits<=0:break
		var order:Dictionary=due[index];var key:=_area_key(order)
		# Existing legacy scheduler probes may inspect future cells in
		# isolation. New named exact-source jobs may not issue a receipt
		# before their authoritative ecology/production source day.
		if order.task in EXACT_SOURCE_TASKS and int(loose.clock)!=day:continue
		var count:=ceili(float(pool.size())/float(due.size()-index))
		var slots:=mini(count,ceili(float(remaining_visits)/float(due.size()-index)))
		var surveyed:=_area_points(order,day,slots)
		if surveyed.points.is_empty():
			done[key]=true;reports.append(str(order.task)+" • no accessible remaining wilderness");continue
		remaining_visits-=surveyed.points.size()
		# Exact source jobs use one actual worker per visited cell, not
		# all idle citizens assigned to an already exclusive single spring.
		var assigned_count:=mini(count,surveyed.points.size()) if order.task in EXACT_SOURCE_TASKS else count
		var crew:Array=pool.slice(0,assigned_count);pool=pool.slice(assigned_count)
		all_workers.append_array(crew)
		var report:=_area_collect(order,day,crew,surveyed.points,occupied)
		if int(surveyed.cursor)>=int(surveyed.total) or not pasture_trip.is_empty():done[key]=true
		else:
			area_progress[key]=int(surveyed.cursor)
			report+=" • %d/%d cells checked; remaining queued"%[int(surveyed.cursor),int(surveyed.total)]
		reports.append(report)
	_set_area_orders(orders.filter(func(order):return not done.has(_area_key(order))))
	area_report="\n".join(reports)
	if not all_workers.is_empty():_area_daily_shift={"day":day,"workers":all_workers,"first_receipt":first_receipt,"last_receipt":loose_serial}

var pasture_trip:Dictionary={}
var pasture_notice:=""

func _pasture_report()->String:
	if not area_order.is_empty():
		var waiting:="%d/%d pending • next: %s (%d/%d cells checked)"%[pending_area_count(),MAX_AREA_ORDERS,str(area_order.task),int(area_progress.get(_area_key(area_order),0)),int(area_order.w)*int(area_order.h)]
		return (area_report+"\n"+waiting).strip_edges()
	if pasture_trip.is_empty():return (area_report+" "+pasture_notice).strip_edges()
	var phase:String=["Waiting for a citizen to search","Tracks found • capture pending","Captured • escorting home"][int(pasture_trip.phase)]
	return phase+" · "+str(pasture_trip.worker)

func search_wild_animals(actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if not ready or camp==null or gathering==null or not Tiles.enabled(world) or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):
		return {"ok":false,"reason":"Wait for settled wilderness search"}
	if not pasture_trip.is_empty() or not area_order.is_empty():return {"ok":false,"reason":_pasture_report()}
	if Ecology.AnimalSites.cell_id(world,actor_lat,actor_lon).is_empty() or not Ecology.AnimalSites.accessible(world,actor_lat,actor_lon,day):
		return {"ok":false,"reason":"Choose dry wilderness in clear weather"}
	if not construction.vegetation_occupation(actor_lat,actor_lon,2.0).is_empty():return {"ok":false,"reason":"Choose open wilderness away from buildings"}
	if not construction.list_instances().any(func(r):return not Plots.pen_record(r).is_empty() and construction.structurally_ready(r.id)):
		return {"ok":false,"reason":"Complete a pasture or animal shelter first"}
	pasture_trip={"lat":actor_lat,"lon":actor_lon,"day":day,"phase":0,"worker":"","pen":""}
	pasture_notice=""
	return {"ok":true,"reason":"Search queued for this wilderness area"}

func _pen_fits(r:Dictionary,species:String,life)->bool:
	r=Plots.pen_record(r)
	if r.is_empty() or not construction.structurally_ready(r.id):return false
	if Plots.PenAliases.has(str(r.definition_id)) and (not Plots.PenAliases.supported(construction.definition(r.definition_id),construction) or "research."+Plots.PenAliases.gate(r.definition_id) not in current_techs()):return false
	if not Plots.supports_species(r.definition_id,species):return false
	return life.pasture_count(r)<floori(float(r.plot_width*r.plot_depth)/20.0)

func _escort_route(r:Dictionary,site:Dictionary,day:int)->bool:
	var dist:float=world.distance_m(r.lat,r.lon,site.lat,site.lon)
	if dist>1500.0:return false
	var a:Array=world.global_meters(r.lat,r.lon)
	var b:Array=world.global_meters(site.lat,site.lon)
	var steps:=maxi(1,ceili(dist/16.0))
	for i in range(steps+1):
		var t:=float(i)/steps
		var pt:Array=world.from_global_meters(lerpf(a[0],b[0],t),lerpf(a[1],b[1],t))
		if pt.size()!=2 or not Ecology.AnimalSites.accessible(world,pt[0],pt[1],day):return false
	return true

func _end_trip(message:String)->void:
	pasture_notice=message
	pasture_trip={}

func _pasture_shift(day:int,workers:Array,occupied:Array)->void:
	if pasture_trip.is_empty() or day<=int(pasture_trip.day) or gathering==null:return
	var job:=pasture_trip
	if day-int(job.day)>14:_end_trip("Search expired • no animal delivered");return
	if workers.is_empty():return
	if job.worker=="":job.worker=workers[0]
	if job.worker not in workers:return
	occupied.append(job.worker)
	job.day=day
	var life=gathering.ecology
	var site:Dictionary=life.animal_discovery_site(job.lat,job.lon)
	if site.is_empty() or life.managed_receipts.has(site.receipt):
		var scan:Dictionary=life.search_wilderness_animals(job.lat,job.lon,day,construction)
		_end_trip("No capture • "+str(scan.reason));return
	if not construction.vegetation_occupation(site.lat,site.lon,2.0).is_empty() or not Ecology.AnimalSites.accessible(world,site.lat,site.lon,day):
		_end_trip("Search site obstructed • no animal delivered");return
	var species:String=life.profiles[site.model].species_key
	if job.phase==0:
		var best:=1500.01
		for record in construction.list_instances():
			if not _pen_fits(record,species,life):continue
			var dist:float=world.distance_m(record.lat,record.lon,site.lat,site.lon)
			if dist<best and _escort_route(record,site,day):
				best=dist;job.pen=record.id
		if job.pen=="":_end_trip("Found "+species+" • needs compatible space and a dry route within 1.5 km");return
		job.phase=1;return
	var pen:Dictionary=construction.get_instance(job.pen)
	if not _pen_fits(pen,species,life) or not _escort_route(pen,site,day):
		_end_trip("Return interrupted • no animal delivered");return
	if job.phase==1:
		job.phase=2
		search_walks={job.worker:{"point":[site.lat,site.lon],"via":[pen.lat,pen.lon],"day":day,"task":"escort"}}
		return
	var ids:Array=life.admit_managed(site.receipt,site.model,pen.lat,pen.lon,1,0,pen)
	if ids.is_empty():_end_trip("Admission failed • no animal delivered");return
	_end_trip(str(job.worker)+" brought "+species+" to "+Plots.livestock_name(pen.definition_id))

func _valid_pasture_trip(job:Variant,life,owner,people)->bool:
	if not job is Dictionary:return false
	if job.is_empty():return true
	if people==null or job.size()!=6 or not job.get("worker") is String or not job.get("pen") is String:return false
	for field in ["lat","lon","day","phase"]:
		if not (job.get(field) is int or job.get(field) is float) or not is_finite(float(job[field])):return false
	if job.phase!=int(job.phase) or int(job.phase) not in [0,1,2] or job.day!=int(job.day) or job.day<job.phase or job.day>owner.current_day():return false
	if Ecology.AnimalSites.cell_id(world,job.lat,job.lon).is_empty():return false
	if job.phase==0:return job.worker=="" and job.pen==""
	var site:Dictionary=life.animal_discovery_site(job.lat,job.lon)
	return not site.is_empty() and not life.managed_receipts.has(site.receipt) and not Plots.pen_record(owner.get_instance(job.pen)).is_empty() and people.all_residents().any(func(c):return c.entity_id==job.worker)

func search_wild_seeds(actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if not ready or camp==null or loose==null or not Tiles.enabled(world) or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for settled wilderness search"}
	var id:String=loose.wild_seed_search_id(actor_lat,actor_lon)
	if id.is_empty():return {"ok":false,"reason":"No valid wilderness search cell"}
	var result:=gather_loose(id,actor_lat,actor_lon,day)
	if not result.get("ok",false):return {"ok":false,"reason":str(result.get("error",result.get("reason","No seeds found")))}
	var rid:String=str(result.get("resource_id",""))
	result["reason"]="Discovered "+catalog.resource_name(rid)+" seeds or propagules"
	return result

func cultivation_view(actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if cultivation==null:return {}
	var result:Dictionary=cultivation.view(actor_lat,actor_lon,day,current_era(),current_techs())
	result["pasture_report"]=_pasture_report()
	result["pending_area_count"]=pending_area_count()
	result["max_area_orders"]=MAX_AREA_ORDERS
	result["native_rock_search"]=Loose.MineralOutcrop.NativeRock.enabled(world)
	result["seed_search"]=Tiles.enabled(world) and camp!=null and loose!=null
	result["seed_search_ready"]=bool(result.seed_search) and synchronized(day)
	if farms!=null:result["farms"]=farms.view(day,current_techs(),current_era())
	result["ready"]=bool(result.ready) and synchronized(day) and (not _site_read_guard.is_valid() or bool(_site_read_guard.call()))
	if not result.ready:
		for field in result.get("farms",{}).get("fields",[]):
			field.harvest_ready=false
			for crop in field.crops:crop.sow_ready=false
	return result

func command_cultivation(ecology,raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if raw.get("api")!=1 or not ensure_gathering(ecology) or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for authoritative living world and workshop boundary"}
	if int(ecology.tick)/Ecology.DAY_TICKS!=day or not ecology.pending.is_empty() or ecology.fast_day!=0 or ecology.plants.pending or int(ecology.plants.clock)!=day:return {"ok":false,"reason":"Wait for the actual ecology day boundary"}
	match raw.get("action"):
		"plant_hazel":
			return cultivation.plant(actor_lat,actor_lon,day,ecology)
		"plant_crop":
			if raw.get("asset") is String:return cultivation.plant_crop(raw.asset,actor_lat,actor_lon,day,ecology,current_era(),current_techs())
		"harvest_hazel":
			if raw.get("id") is String and cultivation.rows.has(raw.id) and not cultivation.rows.get(raw.id,{}).has("asset"):return cultivation.harvest(raw.id,actor_lat,actor_lon,day)
		"harvest_plot":
			if raw.get("id") is String:return cultivation.harvest(raw.id,actor_lat,actor_lon,day)
		"irrigate_crop":
			if raw.get("id") is String:return cultivation.irrigate(raw.id,actor_lat,actor_lon,day)
	return {"ok":false,"reason":"Invalid cultivation command"}

func planning_coverage(point:Variant,mode:String,day:int)->Dictionary:
	return PlanningCoverage.view(self,point,mode,day)

func blueprint_copy(a:Variant,b:Variant,day:int)->Dictionary:
	if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return Blueprint.fail("Wait for the authoritative living world boundary.")
	return Blueprint.copy(self,a,b,day)

func blueprint_quote(request:Variant,day:int)->Dictionary:
	if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return {"ok":false,"pending":true,"reason":"Wait for authoritative living world and workshop boundary","rows":[]}
	return Blueprint.quote(self,request,day)

## A local city owner must prove every live concern before a replacement
## can be reviewed, then re-evaluate it again on confirmation. The UI token
## contains the exact quote (including relevant stock, price, day and ID).
func density_redevelopment_quote(id:String,day:int)->Dictionary:
	if not synchronized(day) or extinct() or camp==null or survival==null or research==null or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the completed independent city day."}
	var target_id:String=construction.density_redevelopment_target(str(construction.get_instance(id).get("definition_id","")))
	if target_id.is_empty():return {"ok":false,"reason":"No supported density redevelopment for this exact home."}
	var lock:String=research.locked_building(target_id)
	if not lock.is_empty():return {"ok":false,"reason":"Research required: "+lock}
	var q:Dictionary=construction.density_redevelopment_quote(id,day,current_techs(),current_era(),living_population())
	if not q.ok:return q
	var row:Dictionary=q.candidate
	var definition:Dictionary=construction.placement_definition(target_id)
	if cultivation!=null and not cultivation.obstruction(float(row.lat),float(row.lon),construction._radius(definition),day).is_empty():return {"ok":false,"reason":"Active cultivation overlaps the replacement footprint."}
	q["origincoin_price"]=0;q["origincoin_available"]=0
	q["token"]=JSON.stringify(q,"",true,true).sha256_text()
	return q

func _confirm_density_redevelopment(raw:Dictionary,day:int)->Dictionary:
	if raw.size()!=4 or not raw.get("instance_id") is String or not raw.get("token") is String or str(raw.token).length()!=64:return {"ok":false,"reason":"Review the exact replacement first."}
	var q:=density_redevelopment_quote(raw.instance_id,day)
	if not q.ok:return q
	if raw.token!=q.token:return {"ok":false,"reason":"Replacement quote changed. Review again; original home preserved."}
	return construction._commit_density_redevelopment(q,money,int(q.origincoin_price),current_techs())

func route_strip_quote(request:Dictionary,day:int)->Dictionary:
	if (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"pending":true,"reason":"Wait for authoritative living world and workshop boundary","rows":[]}
	return RouteStrip.quote(self,request,day)

func command_portable_shelter(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if raw.get("api")!=1 or not raw.get("instance_id") is String or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for completed local day."}
	var row:Dictionary=construction.get_instance(raw.instance_id)
	if row.is_empty() or not PortableCatalog.has(str(row.definition_id)):return {"ok":false,"reason":"Select an actual portable home."}
	if raw.get("action")=="portable_cancel":return construction.cancel_portable_move(raw.instance_id)
	if raw.get("action")=="portable_relocate" and raw.get("accept_conditional") is bool:
		return construction.request_portable_move(raw.instance_id,actor_lat,actor_lon,day,current_techs(),current_era(),int(row.get("orientation_deg",0)),raw.accept_conditional)
	return {"ok":false,"reason":"Invalid portable shelter action."}

func command_surface_worksite(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if raw.get("api")!=1 or not raw.get("instance_id") is String or surface_worksites==null or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for a completed local game day."}
	if raw.get("action")=="surface_bind" and raw.get("source_id") is String:return surface_worksites.bind_source(raw.instance_id,raw.source_id,actor_lat,actor_lon,day,current_era())
	if raw.get("action")=="surface_clear":return surface_worksites.clear_source(raw.instance_id,actor_lat,actor_lon,day,current_era())
	return {"ok":false,"reason":"Invalid surface worksite command."}

func command_outdoor_light(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if raw.get("api")!=1 or raw.get("action") not in ["set_outdoor_light","commission_solar_light","retire_solar_light","commission_oil_fixture"] or not raw.get("instance_id") is String or lighting==null or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for a completed local game day."}
	var row:Dictionary=construction.get_instance(raw.instance_id)
	if row.is_empty() or (not Lights.has(str(row.definition_id)) and not SolarLight.matches(construction.definition(str(row.definition_id)),construction) and not OilExtras.matches(construction.definition(str(row.definition_id)),construction)) or not is_finite(actor_lat) or not is_finite(actor_lon) or world.distance_m(actor_lat,actor_lon,float(row.lat),float(row.lon))>160.0:return {"ok":false,"reason":"Move within 160 m of the installed lamp."}
	match raw.get("action"):
		"set_outdoor_light":
			if not raw.get("enabled") is bool:return {"ok":false,"reason":"Invalid lamp toggle."}
			return lighting.set_enabled(raw.instance_id,raw.enabled)
		"commission_oil_fixture":return lighting.commission_oil(raw.instance_id,current_techs(),current_era())
		"commission_solar_light":return lighting.solar.commission(raw.instance_id,current_techs(),current_era())
		"retire_solar_light":return lighting.solar.retire(raw.instance_id)
	return {"ok":false,"reason":"Unsupported lamp action."}

func command_raw_water_tank(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if raw.get("api")!=1 or raw_tanks==null or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the completed city day."}
	match raw.get("action"):
		"raw_tank_transfer":
			if raw.get("source") is String and raw.get("destination") is String and _whole(raw.get("units"),1,RawTanks.MAX_UNITS) and _whole(raw.get("serial"),1,RawTanks.MAX_TRANSFERS):return raw_tanks.transfer(raw.source,raw.destination,int(raw.units),actor_lat,actor_lon,day,int(raw.serial))
		"raw_tank_withdraw":
			if raw.get("transfer_id") is String and raw.get("destination") is String and raw_tanks.belongs_to_tank(raw.transfer_id,raw.destination):return raw_tanks.withdraw(raw.transfer_id,actor_lat,actor_lon,day)
		"raw_tank_cancel":
			if raw.get("transfer_id") is String and raw.get("destination") is String and raw_tanks.belongs_to_tank(raw.transfer_id,raw.destination):return raw_tanks.cancel(raw.transfer_id,actor_lat,actor_lon,day)
	return {"ok":false,"reason":"Invalid raw-water shipment."}

func storage_logistics_view(actor_lat:float,actor_lon:float,day:int,cursor:String="",direction:String="after")->Dictionary:
	if not ready or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {}
	var view:Dictionary=construction.storage_sites_overview(actor_lat,actor_lon,day,cursor,direction)
	if view.is_empty():return {}
	var cargo:Dictionary=haul.storage_cargo_overview(day) if haul!=null else {}
	view["cargo"]=cargo
	return view

func material_trade_view(instance_id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if player_trade==null or not ready or not synchronized(day) or extinct() or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the active completed local city day."}
	return player_trade.view(instance_id,actor_lat,actor_lon,day,current_techs(),current_era())

func material_trade_quote(instance_id:String,kind:String,resource:String,units:Variant,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if player_trade==null or not ready or not synchronized(day) or extinct() or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the active completed local city day."}
	return player_trade.quote(instance_id,kind,resource,units,actor_lat,actor_lon,day,current_techs(),current_era())

func command_material_trade(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if player_trade==null or not ready or not synchronized(day) or extinct() or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the active completed local city day."}
	return player_trade.commit(raw,actor_lat,actor_lon,day,current_techs(),current_era())

func material_barter_quote(instance_id:String,give:String,give_units:Variant,take:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if player_trade==null or not ready or not synchronized(day) or extinct() or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the active completed local city day."}
	return player_trade.barter_quote(instance_id,give,give_units,take,actor_lat,actor_lon,day,current_techs())

func command_material_barter(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if player_trade==null or not ready or not synchronized(day) or extinct() or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the active completed local city day."}
	return player_trade.commit_barter(raw,actor_lat,actor_lon,day,current_techs())

func notice_board_view(instance_id:String,actor_lat:float,actor_lon:float,day:int,journal)->Dictionary:
	if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return {"ok":false,"reason":"Wait for the local city boundary."}
	return preload("res://game/scripts/city_public_notice_board.gd").read(self,instance_id,actor_lat,actor_lon,day,journal)

func haul_view(actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if haul==null or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for an active settled city."}
	if Haul.Regional.enabled(world):
		return {"ok":true,"haul":haul.view(day),"endpoints":haul.endpoint_views(actor_lat,actor_lon,day)}
	var rows:Array=[]
	for b in construction.haul_building_view_nearest(actor_lat,actor_lon,320.0,48,true):
		if not Haul.Cache.haul_endpoint_supported(str(b.definition_id)) or b.status not in ["complete","repairing"] or haul._site(str(b.id),false).is_empty():continue
		var row:Dictionary=construction.local_cache_view(str(b.id),actor_lat,actor_lon,day)
		if not row.is_empty():rows.append(row)
	return {"ok":true,"haul":haul.view(day),"endpoints":rows}

func haul_quote(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if haul==null or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the completed city day."}
	match raw.get("action"):
		"haul_assemble_quote":
			if raw.get("depot") is String and raw.get("type") is String:return haul.assembly_quote(raw.depot,raw.type,actor_lat,actor_lon,day,current_techs(),current_era())
		"haul_request_quote":
			if raw.get("source") is String and raw.get("destination") is String and raw.get("lot_id") is String and raw.get("vehicle_id") is String:return haul.haul_quote(raw.source,raw.destination,raw.lot_id,raw.vehicle_id,actor_lat,actor_lon,day,money,raw.get("retain_units",0))
	return {"ok":false,"reason":"Invalid haul quote."}

func command_haul(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if raw.get("api")!=1 or haul==null or not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the completed city day."}
	match raw.get("action"):
		"haul_assemble":
			if raw.get("depot") is String and raw.get("type") is String and _whole(raw.get("serial"),1,Haul.MAX_VEHICLES):return haul.assemble(raw.depot,raw.type,actor_lat,actor_lon,day,int(raw.serial),current_techs(),current_era())
		"haul_cancel_assembly":
			if raw.get("vehicle_id") is String:return haul.cancel_assembly(raw.vehicle_id,actor_lat,actor_lon,day)
		"haul_request":
			if raw.get("source") is String and raw.get("destination") is String and raw.get("lot_id") is String and raw.get("vehicle_id") is String and _whole(raw.get("serial"),1,Haul.MAX_JOBS):return haul.request(raw.source,raw.destination,raw.lot_id,raw.vehicle_id,actor_lat,actor_lon,day,int(raw.serial),money,raw.get("retain_units",0))
		"haul_cancel":
			if raw.get("job_id") is String:return haul.cancel(raw.job_id,actor_lat,actor_lon,day)
		"haul_replenish_set":
			if raw.get("source") is String and raw.get("destination") is String and raw.get("resource") is String:return haul.set_replenishment(raw.source,raw.destination,raw.resource,raw.get("target"),raw.get("retain"),actor_lat,actor_lon,day)
		"haul_regional_replenish_set":
			if raw.get("source") is String and raw.get("destination") is String and raw.get("resource") is String:return haul.set_regional_replenishment(raw.source,raw.destination,raw.resource,raw.get("target"),raw.get("retain"),raw.get("fee_cap"),actor_lat,actor_lon,day,money)
		"haul_replenish_remove":
			if raw.get("rule_id") is String:return haul.remove_replenishment(raw.rule_id,day)
	return {"ok":false,"reason":"Invalid haul command."}

func command_local_cache(raw:Dictionary,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if not synchronized(day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the authoritative world and workshop boundary"}
	return construction.transfer_local_cache(raw,actor_lat,actor_lon,day)

func command(raw:Dictionary,expected_day:int)->Dictionary:
	if not synchronized(expected_day):return {"ok":false,"reason":"Wait for the game calendar to settle"}
	if extinct():return {"ok":false,"reason":"Settlement ended: no living citizens remain"}
	if raw.get("api")!=1:return {"ok":false,"reason":"Unsupported command version"}
	if raw.get("action")=="create_residential_parcel":return residential_allocation.create(self,raw,expected_day)
	if raw.get("action")=="disable_residential_parcel":
		if raw.size()!=3 or not _whole(raw.get("parcel"),1,ResidentialAllocation.MAX_SERIAL):return {"ok":false,"reason":"Select an existing enabled parcel."}
		return residential_allocation.disable(self,int(raw.parcel),expected_day)
	if raw.get("action") in ["commission_power","retire_power"]:
		if commissioned_power==null or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for the completed independent V2 city."}
		if raw.action=="commission_power":return commissioned_power.install(raw,expected_day,current_techs(),current_era())
		if raw.size()!=4 or not raw.get("hub") is String or not _whole(raw.get("day"),expected_day,expected_day):return {"ok":false,"reason":"Invalid exact feeder retirement."}
		return commissioned_power.retire(raw.hub,expected_day)

	if raw.get("action") in ["set_livestock_breeding_target","set_livestock_supply_priority","set_livestock_welfare_triage","set_livestock_protect_staples","set_livestock_preferred_keeper","set_livestock_care_target","set_livestock_collection_limit"]:
		if not Tiles.enabled(world) or raw.size()!=(5 if raw.action in ["set_livestock_care_target","set_livestock_collection_limit"] else 4) or not raw.get("instance_id") is String or gathering==null or gathering.ecology==null:
			return {"ok":false,"reason":"Select an established managed pen"}
		if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return {"ok":false,"reason":"Wait for the authoritative world boundary"}
		var life=gathering.ecology
		if life.fast_day!=0 or not life.pending.is_empty() or not life.plant_weather_ids.is_empty() or (life.plants!=null and life.plants.pending) or int(life.tick)!=expected_day*life.DAY_TICKS or production.clock!=expected_day*24 or life.husbandry.last_day!=expected_day:
			return {"ok":false,"reason":"Wait for the completed livestock day"}
		var id:String=raw.instance_id
		var record:Dictionary=construction.get_instance(id)
		if raw.action=="set_livestock_collection_limit":
			if not raw.get("resource_id") is String or production.resource(raw.resource_id).is_empty() or not construction.structurally_ready(id) or not life.husbandry.set_collection_limit(record,raw.resource_id,raw.get("limit")):
				return {"ok":false,"reason":"Select a completed managed pen, compatible product and whole collection limit"}
			var limit:int=life.husbandry.collection_limit(id,raw.resource_id)
			return {"ok":true,"reason":"Future collection limit updated; existing goods, feeding, breeding and animal health are unchanged.","resource_id":raw.resource_id,"limit":limit}
		if raw.action=="set_livestock_care_target":
			if life.test_mode or not raw.get("animal_id") is String or not construction.structurally_ready(id) or not life.husbandry.set_care_target(record,life.entities.get(raw.animal_id,{}),raw.get("enabled")):
				return {"ok":false,"reason":"Select a living animal in this completed managed pen and a valid care request."}
			return {"ok":true,"reason":"First ration priority updated for future ordinary keeper allocation. No extra stock or guaranteed recovery.","animal_id":life.husbandry.care_target(id)}
		if raw.action=="set_livestock_preferred_keeper":
			var keeper:Variant=raw.get("keeper_id")
			if survival==null or not keeper is String or not construction.structurally_ready(id):
				return {"ok":false,"reason":"Select a real completed managed pen and eligible citizen"}
			if not keeper.is_empty() and keeper not in _idle_searchers(expected_day+1,[]).slice(0,life.husbandry.MAX_KEEPERS):
				return {"ok":false,"reason":"This citizen is not currently eligible for a future idle keeper shift"}
			if not life.husbandry.set_preferred_keeper(record,keeper):
				return {"ok":false,"reason":"Keeper already preferred elsewhere or invalid pen"}
			return {"ok":true,"reason":"Preferred keeper updated for future available shifts; other jobs and refusal remain respected.","keeper_id":keeper}
		if raw.action=="set_livestock_protect_staples":
			if not construction.structurally_ready(id) or not life.husbandry.set_protect_staples(record,raw.get("enabled")):
				return {"ok":false,"reason":"Select a completed managed pen and a valid staple-protection preference"}
			var enabled:bool=life.husbandry.protect_staples(id)
			return {"ok":true,"reason":"Staple protection "+("enabled" if enabled else "disabled")+". Applies to future plant-feed stock allocation; low fodder may leave animals hungry.","enabled":enabled}
		if raw.action=="set_livestock_welfare_triage":
			if not construction.structurally_ready(id) or not life.husbandry.set_welfare_triage(record,raw.get("enabled")):
				return {"ok":false,"reason":"Select a completed managed pen and a valid welfare allocation preference"}
			var enabled:bool=life.husbandry.welfare_triage(id)
			return {"ok":true,"reason":"Welfare-first allocation "+("enabled" if enabled else "disabled")+". Applies to the next day's finite rations, not immediate treatment.","enabled":enabled}
		if raw.action=="set_livestock_supply_priority":
			if not construction.structurally_ready(id) or not life.husbandry.set_supply_priority(record,raw.get("priority")):
				return {"ok":false,"reason":"Select a completed managed pen and low, normal or high supply priority"}
			var priority:int=life.husbandry.supply_priority(id)
			return {"ok":true,"reason":"Livestock supply priority: %s. Applies to the next daily keeper, feed and water allocation."%["Low","Normal","High"][priority],"priority":priority}
		if not construction.structurally_ready(id) or not life.husbandry.set_breeding_target(record,raw.get("target")):
			return {"ok":false,"reason":"Select a completed managed pen and a whole target from zero to physical capacity"}
		var target:int=life.husbandry.breeding_target(id)
		var name:String=construction.definition(str(record.definition_id)).get("name","Livestock pen")
		return {"ok":true,"reason":name+": "+("New breeding paused." if target==0 else "New breeding target set to %d."%target)+" Existing pregnancies continue, subject to wellbeing and physical capacity.","target":target}
	if raw.get("action") in ["farm_sow","farm_harvest","farm_auto_harvest","farm_auto_sow","farm_survey","farm_harvest_early"]:
		if farms==null or camp==null or not raw.get("instance_id") is String:return {"ok":false,"reason":"Select an actual farm"}
		if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return {"ok":false,"reason":"Wait for the authoritative world boundary"}
		if raw.action=="farm_harvest_early":
			if raw.size()!=3:return {"ok":false,"reason":"Select an actual growing farm for emergency harvest"}
			return farms.harvest_early(raw.instance_id,expected_day,current_techs(),current_era())
		if raw.action=="farm_survey":
			if raw.size()!=3:return {"ok":false,"reason":"Select an actual farm for the soil survey"}
			return farms.survey_soil(raw.instance_id)
		if raw.action=="farm_auto_harvest":
			if raw.size()!=4 or typeof(raw.get("enabled"))!=TYPE_BOOL:return {"ok":false,"reason":"Select automatic harvest on or off"}
			return farms.set_auto_harvest(raw.instance_id,raw.enabled,expected_day)
		if raw.action=="farm_auto_sow":
			if typeof(raw.get("enabled"))!=TYPE_BOOL:return {"ok":false,"reason":"Choose explicit crop and seed reserve or disable auto-sowing"}
			if raw.size()!=(7 if raw.enabled and raw.has("alternate_crop_id") else 6 if raw.enabled else 4) or (raw.enabled and not raw.get("crop_id") is String) or (raw.has("alternate_crop_id") and (not raw.alternate_crop_id is String or raw.alternate_crop_id.is_empty())):return {"ok":false,"reason":"Choose explicit crop and seed reserve or disable auto-sowing"}
			if raw.enabled and careers==null:return {"ok":false,"reason":"Automatic sowing requires named citizen workforce"}
			return farms.set_auto_sow(raw.instance_id,raw.enabled,str(raw.get("crop_id","")),raw.get("retain_units",0),expected_day,current_techs(),current_era(),str(raw.get("alternate_crop_id","")))
		if raw.action=="farm_sow":
			if not raw.get("crop_id") is String:return {"ok":false,"reason":"Select a crop"}
			if raw.has("manure") and (not raw.manure is String or raw.manure.is_empty()):return {"ok":false,"reason":"Select a manure type"}
			if raw.has("seed_stock") and (not raw.seed_stock is String or raw.seed_stock.is_empty() or raw.seed_stock!=CropFarms.selected_seed_id(str(raw.crop_id))):return {"ok":false,"reason":"Choose matching selected planting stock"}
			if raw.has("soil_survey") and (typeof(raw.soil_survey)!=TYPE_BOOL or not raw.soil_survey or raw.size()!=5+int(raw.has("manure"))+int(raw.has("seed_stock"))):return {"ok":false,"reason":"Select surveyed soil sowing explicitly"}
			return farms.sow(raw.instance_id,raw.crop_id,expected_day,current_techs(),current_era(),raw.get("manure",""),raw.get("soil_survey",false),raw.get("seed_stock",""))
		return farms.harvest(raw.instance_id,expected_day)
	if raw.get("action")=="research_unlock":
		if research==null or camp==null or not raw.get("research_id") is String:return {"ok":false,"reason":"Research unavailable"}
		var result:Dictionary=research.buy(raw.research_id,camp.rank,expected_day)
		if result.ok:
			_refresh_age()
			if survival!=null:survival.thermal.set_research(current_techs())
			if money!=null and not money.sync_currency(current_techs(),survival,expected_day,haul):
				return {"ok":false,"reason":"Currency synchronization failed; save validation required."}
		return result
	if raw.get("action")=="set_origincoin_tax":
		return {"ok":false,"reason":"Taxation is retired. OriginCoin is earned by selling actual traded goods."}
	if raw.get("action") in ["install_sewer_reviewed","close_sewer_intake"]:
		if sewer==null or not synchronized(expected_day) or (_site_read_guard.is_valid() and not bool(_site_read_guard.call())):return {"ok":false,"reason":"Wait for settled city services."}
		if raw.action=="install_sewer_reviewed":
			if not sewer.eligible(research,expected_day):return {"ok":false,"reason":"Select three researched sanitation sites."}
			return sewer.install_reviewed(raw,expected_day,current_techs())
		if raw.size()!=4 or not raw.get("lift") is String or not _whole(raw.get("day"),expected_day,expected_day) or sewer.route.get("lift")!=raw.lift:return {"ok":false,"reason":"Select the connected sewer lift and current day."}
		return sewer.close_intake(expected_day)
	if raw.get("action") in ["install_sewer","disconnect_sewer"]:
		if sewer==null or (_site_read_guard.is_valid() and not _site_read_guard.call()):return {"ok":false,"reason":"Wait for settled city services."}
		if raw.action=="disconnect_sewer" and raw.size()==2:return sewer.close_intake(expected_day)
		if raw.action!="install_sewer" or raw.size()!=5 or not raw.get("source") is String or not raw.get("lift") is String or not raw.get("yard") is String or not sewer.eligible(research,expected_day):
			return {"ok":false,"reason":"Select three researched sanitation sites."}
		return sewer.install(raw.source,raw.lift,raw.yard,expected_day)
	if raw.get("action")=="demolish" and raw.get("instance_id") is String and construction.wastewater_demolition_endpoint(raw.instance_id):
		if sewer==null or not sewer.endpoint_demolition_allowed(raw.instance_id,expected_day):
			return {"ok":false,"reason":"Select an exact installed wastewater endpoint after complete route drainage and retirement."}
	if raw.get("action")=="answer_immigration":
		if raw.size()!=4 or not raw.get("accept") is bool or not raw.get("wave") is int or survival==null or not Tiles.enabled(world):
			return {"ok":false,"reason":"Choose a current immigration offer"}
		return survival.decide_immigration(expected_day,raw.wave,raw.accept)
	if raw.get("action")=="set_vulnerable_ration_priority":
		if raw.size()!=3 or not raw.get("enabled") is bool or survival==null or not Tiles.enabled(world) or not survival.set_vulnerable_ration_priority(raw.enabled,expected_day):return {"ok":false,"reason":"Choose a valid vulnerable ration priority at a completed city day."}
		return {"ok":true,"reason":"Vulnerable ration priority "+("enabled" if raw.enabled else "disabled")+". Greater existing deprivation still comes first; equal need receives optional vulnerable-group priority only in shortages."}
	if raw.get("action")=="set_preventive_wash_priority":
		if raw.size()!=3 or not raw.get("enabled") is bool or hygiene==null or not Tiles.enabled(world) or not hygiene.set_preventive_priority(raw.enabled,expected_day):return {"ok":false,"reason":"Choose a valid preventive wash priority at a completed city day."}
		return {"ok":true,"reason":"Preventive wash priority "+("enabled" if raw.enabled else "disabled")+". Future voluntary paid washes prioritize actual sanitation exposure, not medical treatment."}
	if raw.get("action")=="set_thermal_clothing_distribution":
		if raw.size()!=3 or not raw.get("enabled") is bool or survival==null or not Tiles.enabled(world) or not survival.set_thermal_clothing_distribution(raw.enabled,expected_day):return {"ok":false,"reason":"Choose a valid thermal clothing distribution policy at the completed city day."}
		return {"ok":true,"reason":"Thermal apparel distribution "+("enabled" if raw.enabled else "paused")+". Existing issued adult garments remain owned; future issues require exact available crafted stock."}
	if raw.get("action")=="set_retail_ration_reserve":
		if snack_market==null or not snack_market.set_ration_reserve(raw.get("days"),expected_day,money):return {"ok":false,"reason":"Research currency and choose 1–30 game days."}
		return {"ok":true,"reason":"Retail food reserve: %d game days."%int(raw.days)}
	if research!=null and raw.get("action") in ["place","redevelop_housing_appearance"]:
		var definition_id:String=str(raw.get("definition_id",raw.get("target_definition_id","")))
		var lock:String=research.locked_building(definition_id)
		if not lock.is_empty():return {"ok":false,"reason":"Research required: "+lock}
	if raw.get("action")=="redevelop_housing_density":
		return _confirm_density_redevelopment(raw,expected_day)
	if raw.get("action")=="paste_blueprint":
		if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return {"ok":false,"reason":"Wait for the authoritative world boundary"}
		return Blueprint.submit(self,raw,expected_day)
	if raw.get("action")=="plan_route_strip":
		if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return {"ok":false,"reason":"Wait for the authoritative world boundary"}
		return RouteStrip.submit(self,raw,expected_day)
	var cmd:=raw.duplicate(true)
	if cmd.get("action") in ["quota_set","quota_pause","quota_resume","quota_stop"]:
		if quotas==null or district!=null:return {"ok":false,"reason":"Repeat rules are available only in the independent manual workshop"}
		return quotas.command(cmd,expected_day)
	if cmd.get("action")=="cancel_recipe":
		var job:Dictionary=production.job(str(cmd.get("job_id","")))
		var result:Dictionary=construction.execute_command(cmd)
		if result.ok and quotas!=null:quotas.manual_job_cancelled(job)
		return result
	if cmd.get("action") in ["place","start_recipe","redevelop_housing_appearance","demolish"]:
		cmd["techs"]=current_techs().duplicate()
		cmd["era"]=current_era()
	if cmd.get("action")=="redevelop_housing_appearance":
		if _site_read_guard.is_valid() and not bool(_site_read_guard.call()):return {"ok":false,"reason":"Wait for the authoritative world boundary"}
		cmd["day"]=construction.current_day()
	if cmd.get("action")=="place":
		cmd["day"]=construction.current_day()
		# Cultivation and construction share one footprint, never one another's stock.
		var def:Dictionary=construction.placement_definition(str(cmd.get("definition_id","")),cmd.get("plot_width",0),cmd.get("plot_depth",0))
		var lat=cmd.get("lat");var lon=cmd.get("lon")
		if not def.is_empty() and construction.tile_placement_enabled() and typeof(lat) in [TYPE_INT,TYPE_FLOAT] and typeof(lon) in [TYPE_INT,TYPE_FLOAT] and construction.valid_orientation(cmd.get("orientation_deg",0)):
			var snapped:Dictionary=construction.snap_tile_site(str(cmd.get("definition_id","")),float(lat),float(lon),int(cmd.get("orientation_deg",0)),cmd.get("plot_width",0),cmd.get("plot_depth",0))
			if not snapped.is_empty():
				lat=snapped.lat;lon=snapped.lon
				var dims:Dictionary=snapped.tiles;def.site_width_m=float(dims.width);def.site_depth_m=float(dims.depth)
		if cultivation!=null and not def.is_empty() and typeof(lat) in [TYPE_INT,TYPE_FLOAT] and typeof(lon) in [TYPE_INT,TYPE_FLOAT]:
			var occupied:String=cultivation.obstruction(float(lat),float(lon),construction._radius(def),expected_day)
			if not occupied.is_empty():return {"ok":false,"reason":"Active cultivation plot "+occupied+" overlaps this construction"}
	var result:Dictionary=construction.execute_command(cmd)
	if cmd.get("action")=="place" and result.get("ok",false):result["origincoin_paid"]=0
	if cmd.get("action") in ["cancel","demolish"] and result.get("ok",false):residential_allocation.mark_cancelled(str(cmd.get("instance_id","")))
	return result

func snapshot(ecology)->Dictionary:
	if production==null or production.trade_inflight() or (commissioned_power!=null and commissioned_power.pending()) or not ensure_gathering(ecology):return {}
	var data:Dictionary={"schema":SCHEMA,"world_seed":str(world.world_seed),"atlas":world.atlas_hash(),"environment":world.environment_hash(),"preview_mode":"independent_manual_workshop","ecology":ecology.snapshot(),"production":production.snapshot(),"construction":construction.snapshot(),"gathering":gathering.snapshot(),"gather_serial":gather_serial,"loose":loose.snapshot(),"loose_serial":loose_serial,"water_service":water_service.snapshot()}
	if world.has_method("climate_scenario") and world.climate_scenario()!="temperate":data["climate_scenario"]=world.climate_scenario()
	if not area_order.is_empty():data["area_order"]=area_order.duplicate(true)
	if not area_queue.is_empty():data["area_queue"]=area_queue.duplicate(true)
	if not area_progress.is_empty():data["area_progress"]=area_progress.duplicate(true)
	# Only a real completed calendar boundary is an authoritative shift.
	if int(_area_daily_shift.get("day",-1))==construction.current_day():data["area_shift"]=_area_daily_shift.duplicate(true)
	elif not area_queue.is_empty() or not area_progress.is_empty():data["area_shift"]={}
	if not clearance_order.is_empty():data["clearance_order"]=clearance_order.duplicate(true)
	if int(_clearance_daily_shift.get("day",-1))==construction.current_day():data["clearance_shift"]=_clearance_daily_shift.duplicate(true)
	if not pasture_trip.is_empty():data["pasture_trip"]=pasture_trip.duplicate(true)
	if raw_tanks!=null:data["raw_water_tanks"]=raw_tanks.snapshot()
	if world.flora_revision()!=WorldFlora.FLORA_LEGACY:
		data["schema"]=SUPPLEMENTAL_SCHEMA;data["flora_revision"]=world.flora_revision();data["flora_contract"]=WorldFlora.flora_contract(world.flora_revision())
	if cultivation!=null and cultivation.has_plots():
		data["schema"]=CULTIVATION_SCHEMA;data["cultivation"]=cultivation.snapshot()
	if quotas!=null and not quotas.rows.is_empty():
		data["schema"]=QUOTA_SCHEMA;data["quotas"]=quotas.snapshot()
	var observations:Dictionary=wildlife_observations.snapshot()
	if not observations.is_empty():data["wildlife_observations"]=observations
	if camp!=null:
		data["camp"]=camp.snapshot()
		if research!=null:data["research"]=research.snapshot()
		if farms!=null:data["farms"]=farms.snapshot()
		if survival!=null:data["citizen_survival"]=survival.snapshot()
		if safety!=null:data["public_safety"]=safety.snapshot()
		if education!=null:data["citizen_education"]=education.snapshot()
		if civic!=null:data["civic_services"]=civic.snapshot()
		if hygiene!=null:data["hygiene_care"]=hygiene.snapshot()
		if sewer!=null and not sewer.route.is_empty():data["wastewater"]=sewer.snapshot()
		if surface_worksites!=null:data["surface_worksites"]=surface_worksites.snapshot()
		if snack_market!=null:data["snack_market"]=snack_market.snapshot()
		if starter_distribution!=null:
			var supply:Dictionary=starter_distribution.snapshot()
			if not supply.is_empty():data["starter_market_distribution"]=supply
		if leisure!=null:data["communal_leisure"]=leisure.snapshot()
		if haul!=null:data["local_haul"]=haul.snapshot()
		if lighting!=null:data["outdoor_lighting"]=lighting.snapshot()
		if careers!=null:data["citizen_careers"]=careers.snapshot()
		if money!=null:data["citizen_money"]=money.snapshot()
		if player_trade!=null:
			var trade_state:Dictionary=player_trade.snapshot()
			if not trade_state.is_empty():data["player_material_trade"]=trade_state
		if commissioned_power!=null:
			var power_state:Dictionary=commissioned_power.snapshot()
			if not power_state.is_empty():data["commissioned_power"]=power_state
		if Tiles.enabled(world):data["daily_workforce"]={"day":workday,"preused":workday_preused,"hunt_used":workday_hunt_used}
	var residential:Dictionary=residential_allocation.snapshot(world)
	if not residential.is_empty():data["residential_allocation"]=residential
	if district!=null:
		data["district"]=district.checkpoint()
		if data.district.is_empty():return {}
	return data

func _clear_recovery()->void:
	_recovery_path="";_recovery_previous_hash="";_recovery_current_token=""

func _status(code:String,message:String,extra:Dictionary={})->void:
	save_status={"code":code,"message":message};save_status.merge(extra,true)
	last_error="" if code in ["saved","loaded_current","loaded_previous","recovered_saved"] else message

func _whole(value:Variant,lo:int,hi:int)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and floorf(float(value))==float(value) and value>=lo and value<=hi

## Bound the nested structure before JSON.parse_string can construct objects.
## Quote/escape handling is byte based, so Unicode text cannot affect depth.
static func _bounded_json(text:String,max_bytes:int)->bool:
	var bytes:PackedByteArray=text.to_utf8_buffer()
	if bytes.is_empty() or bytes.size()>max_bytes:return false
	var stack:PackedByteArray=PackedByteArray()
	var quoted:=false;var escaped:=false
	for c in bytes:
		if quoted:
			if escaped:escaped=false
			elif c==92:escaped=true
			elif c==34:quoted=false
			continue
		if c==34:quoted=true
		elif c==123 or c==91:
			stack.append(c)
			if stack.size()>MAX_JSON_DEPTH:return false
		elif c==125 or c==93:
			if stack.is_empty() or (c==125 and stack[-1]!=123) or (c==93 and stack[-1]!=91):return false
			stack.resize(stack.size()-1)
	return not quoted and not escaped and stack.is_empty()

## Shared bounded envelope/checksum decoder. Startup metadata inspection and
## full owner restoration must use the same exact parser and limits.
static func _read_verified_payload(path:String)->Dictionary:
	# No temporary file is ever considered a committed save.
	if not FileAccess.file_exists(path):
		return {"code":"missing","token":"missing"}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return {"code":"read_failed","token":""}
	var length:=f.get_length()
	if length<=0 or length>MAX_ENVELOPE:
		f.close()
		# Empty interrupted writes are safely identifiable; oversized files
		# remain untouched and are never hashed/decoded as part of recovery.
		return {"code":"invalid_file_size","token":"".sha256_text() if length==0 else ""}
	var bytes:=f.get_buffer(length);f.close()
	if bytes.size()!=length:return {"code":"read_failed","token":""}
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256);hash.update(bytes)
	var token:=hash.finish().hex_encode()
	var text:=bytes.get_string_from_utf8()
	bytes.clear()
	if not _bounded_json(text,MAX_ENVELOPE):return {"code":"malformed_envelope","token":token}
	var json:=JSON.new()
	if json.parse(text)!=OK or not json.data is Dictionary:return {"code":"malformed_envelope","token":token}
	var envelope:Dictionary=json.data
	text=""
	if envelope.size()!=2 or not envelope.get("payload") is String or not envelope.get("sha256") is String:
		return {"code":"malformed_envelope","token":token}
	var payload:String=envelope.payload
	if payload.to_utf8_buffer().size()>MAX_PAYLOAD or envelope.sha256!=payload.sha256_text():return {"code":"checksum_mismatch","token":token}
	if not _bounded_json(payload,MAX_PAYLOAD):return {"code":"malformed_payload","token":token}
	envelope.clear();json=JSON.new()
	if json.parse(payload)!=OK or not json.data is Dictionary:return {"code":"malformed_payload","token":token}
	var data:Dictionary=json.data
	return {"code":"payload","token":token,"data":data}

static func _payload_flora_revision(data:Dictionary,seed:int)->int:
	if data.get("world_seed")!=str(seed) or data.get("preview_mode")!="independent_manual_workshop":return -1
	var flora:=WorldFlora.saved_flora_revision(data,seed)
	if data.get("schema")==QUOTA_SCHEMA:
		if not data.get("quotas") is Dictionary or data.quotas.is_empty() or data.has("district") or (data.has("cultivation") and (not data.cultivation is Dictionary or data.cultivation.is_empty())):return -1
		return flora
	if data.has("quotas"):return -1
	if data.get("schema")==CULTIVATION_SCHEMA:
		return flora if data.get("cultivation") is Dictionary and not data.cultivation.is_empty() else -1
	if data.has("cultivation"):return -1
	if flora in [WorldFlora.FLORA_SUPPLEMENTAL,WorldFlora.FLORA_WOODLAND,WorldFlora.FLORA_REGIONAL_TREES,WorldFlora.FLORA_WILD_STOCK,WorldFlora.FLORA_FOREST_STOCK,WorldFlora.FLORA_RAW_STOCK,WorldFlora.FLORA_FLOATING_STOCK,WorldFlora.FLORA_SEED_STOCK,WorldFlora.FLORA_WILD_EXPANSION,WorldFlora.FLORA_BOTANICAL_CLIPPING,WorldFlora.FLORA_VEGETABLE_SEEDS,WorldFlora.FLORA_SPECIALTY_FIELDS,WorldFlora.FLORA_PERENNIAL_ORCHARDS,WorldFlora.FLORA_WIDER_ORCHARDS,WorldFlora.FLORA_INDUSTRIAL_FIELDS]:
		return flora if data.get("schema")==SUPPLEMENTAL_SCHEMA else -1
	if flora==WorldFlora.FLORA_LEGACY and (data.get("schema")==LEGACY_SCHEMA or data.get("schema")==SCHEMA):return flora
	return -1

## Called only by the initial worker, before constructing geography, chunks,
## ecology, site surveys, or exposing any save to full owner validation.
## Prefer valid checksummed current metadata. A damaged/unreadable current
## can use previous metadata as a revision hint, never auto-restoring it.
## The ordinary restore authority still validates full state and checksum.
static func startup_flora_revision(path:String,seed:int,atlas_hash:String,environment_hash:String)->int:
	if seed==WorldFlora.SEED:return WorldFlora.FLORA_LEGACY
	for candidate in [path,path+".prev"]:
		var read:=_read_verified_payload(candidate)
		if read.code=="payload" and read.data.get("atlas")==atlas_hash and read.data.get("environment")==environment_hash:
			var flora:=_payload_flora_revision(read.data,seed)
			if flora>=0:return flora
	return WorldFlora.FLORA_LEGACY

func _disk(path:String)->Dictionary:
	var read:=_read_verified_payload(path)
	if read.code!="payload":return read
	var token:String=read.token;var data:Dictionary=read.data
	if data.get("world_seed")!=str(world.world_seed) or data.get("atlas")!=world.atlas_hash() or data.get("environment")!=world.environment_hash():return {"code":"world_mismatch","token":token}
	var flora:=_payload_flora_revision(data,int(world.world_seed))
	if flora<0:return {"code":"unsupported_schema","token":token}
	if flora!=world.flora_revision():return {"code":"world_mismatch","token":token}
	var validated:=_restore_validated(data)
	if validated.is_empty():return {"code":"invalid_components","token":token}
	return {"code":"valid","token":token,"validated":validated}

func _absolute(path:String)->String:return ProjectSettings.globalize_path(path)

# Calculate the identical UTF-8 payload checksum and size incrementally.
# Keep the existing uncompressed payload ceiling; no archival/schema change.
static func _save_payload_meta(payload:String,limit:int=MAX_PAYLOAD)->Dictionary:
	if limit<0 or limit>MAX_PAYLOAD:return {"code":"payload_limit"}
	var digest:=HashingContext.new()
	if digest.start(HashingContext.HASH_SHA256)!=OK:return {"code":"stage_write_failed"}
	var size:=0
	for offset in range(0,payload.length(),SAVE_ENVELOPE_CHUNK_CHARS):
		var bytes:=payload.substr(offset,SAVE_ENVELOPE_CHUNK_CHARS).to_utf8_buffer()
		if bytes.size()>limit-size:return {"code":"payload_limit"}
		size+=bytes.size()
		if digest.update(bytes)!=OK:return {"code":"stage_write_failed"}
	return {"code":"ok","bytes":size,"sha256":digest.finish().hex_encode()}

# Byte-identical historical JSON envelope, written in bounded pieces. Only
# the disposable .tmp file reaches this function; normal validation/rotation
# must still check the fully flushed file before any committed rename.
static func _write_payload_envelope(file:FileAccess,payload:String,sha256:String,limit:int=MAX_ENVELOPE)->String:
	if file==null:return "stage_write_failed"
	if limit<0 or limit>MAX_ENVELOPE:return "payload_limit"
	if sha256.length()!=64:return "stage_write_failed"
	var header:='{"payload":"'
	var trailer:="\",\"sha256\":\""+sha256+"\"}"
	# The header/trailer are ASCII; each escaped chunk separately accounts
	# for its exact UTF-8 bytes before any write, including partial failure.
	var encoded_bytes:=header.length()+trailer.length()
	if encoded_bytes>limit:return "payload_limit"
	if not file.store_string(header) or file.get_error()!=OK:return "stage_write_failed"
	for offset in range(0,payload.length(),SAVE_ENVELOPE_CHUNK_CHARS):
		var escaped:=JSON.stringify(payload.substr(offset,SAVE_ENVELOPE_CHUNK_CHARS))
		# JSON.stringify of a String includes two delimiting quotes. Joining
		# just their interiors exactly matches serialization of the full String.
		escaped=escaped.substr(1,escaped.length()-2)
		var size:=escaped.to_utf8_buffer().size()
		if size>limit-encoded_bytes:return "payload_limit"
		encoded_bytes+=size
		if not file.store_string(escaped) or file.get_error()!=OK:return "stage_write_failed"
	if not file.store_string(trailer) or file.get_error()!=OK:return "stage_write_failed"
	return "ok"

func _write_stage(ecology,path:String,view:Dictionary)->bool:
	_staged_token=""
	var data:=snapshot(ecology)
	if data.is_empty():_status("invalid_live_state","World is not ready to save");return false
	if not view.is_empty():data["view"]=view.duplicate(true)
	var payload:=JSON.stringify(data,"",true,true)
	# Detached snapshot has no role once its exact payload exists.
	data.clear()
	var meta:=_save_payload_meta(payload)
	if meta.code=="payload_limit":_status("payload_limit","World exceeds bounded save size");return false
	if meta.code!="ok":_status("stage_write_failed","Could not checksum staged payload");return false
	# No current or previous generation is touched until this temporary file is
	# flushed, closed, decoded, checksummed and fully revalidated.
	var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f==null:_status("stage_open_failed","Could not open temporary save");return false
	var code:=_write_payload_envelope(f,payload,meta.sha256)
	if code!="ok":
		f.close()
		if code=="payload_limit":_status("payload_limit","Encoded world exceeds bounded file size")
		else:_status("stage_write_failed","Temporary save write failed")
		return false
	f.flush()
	var err:=f.get_error();f.close()
	if err!=OK:_status("stage_write_failed","Temporary save write failed");return false
	payload=""
	var staged:=_disk(path+".tmp")
	if staged.code!="valid":_status("stage_invalid","Temporary save did not validate",{"detail":staged.code});return false
	_staged_token=staged.token
	return true

func _world_identity()->String:
	return str(world.world_seed)+":"+world.atlas_hash()+":"+world.environment_hash()+":"+str(world.flora_revision())+":"+WorldFlora.flora_contract(world.flora_revision())+":"+catalog.digest+":"+construction.catalog_fingerprint()

func _record_verified(path:String,token:String)->void:
	_verified_path=path;_verified_token=token;_verified_identity=_world_identity()

func _current_for_rotation(path:String)->Dictionary:
	# The exact file bytes already validated in this session can be reused.
	# No trust is granted merely from a filename or a claimed saved digest.
	if path==_verified_path and not _verified_token.is_empty() and _verified_identity==_world_identity():
		var file:=FileAccess.open(path,FileAccess.READ)
		if file!=null:
			var n:=file.get_length();file.close()
			if n>0 and n<=MAX_ENVELOPE and FileAccess.get_sha256(path)==_verified_token:
				return {"code":"valid","token":_verified_token}
	return _disk(path)

func save(ecology,path:String,view:Dictionary={})->bool:
	if not ready:_status("not_ready","World is not ready");return false
	if _recovery_path==path:
		_status("recovery_required","Explicit recovered save or current restore is required");return false
	var current:=_current_for_rotation(path)
	var current_code:String=current.code
	var token:String=current.token
	current.clear()
	if current_code!="valid" and (current_code!="missing" or FileAccess.file_exists(path+".prev")):
		_status("existing_save_protected","Existing world is not a validated current generation; load or explicitly recover it first",{"current":current_code})
		return false
	if not _write_stage(ecology,path,view):return false
	if current_code=="valid":
		# The old committed current must be copied, never moved out of the way.
		# If either rename fails, the old current is still committed.
		if FileAccess.get_sha256(path)!=token:
			_status("current_changed","Current world changed during save");return false
		if DirAccess.copy_absolute(_absolute(path),_absolute(path+".prev.tmp"))!=OK:
			_status("backup_copy_failed","Could not preserve previous generation");return false
		if FileAccess.get_sha256(path+".prev.tmp")!=token:
			_status("backup_copy_failed","Previous generation copy failed verification");return false
		if DirAccess.rename_absolute(_absolute(path+".prev.tmp"),_absolute(path+".prev"))!=OK:
			_status("backup_replace_failed","Could not publish previous known-good generation");return false
	elif FileAccess.file_exists(path) or FileAccess.file_exists(path+".prev"):
		_status("current_changed","Another world generation appeared during save");return false
	if DirAccess.rename_absolute(_absolute(path+".tmp"),_absolute(path))!=OK:
		_status("current_replace_failed","Could not publish staged world; committed generations preserved");return false
	_record_verified(path,_staged_token)
	_clear_recovery()
	_status("saved","World saved",{"previous_available":FileAccess.file_exists(path+".prev")})
	return true

## Explicit repair after a previous generation was selected. Never replace a
## different world/schema, and preserve corrupted bytes under a unique name.
func save_recovered(ecology,path:String,view:Dictionary={})->bool:
	if not ready or _recovery_path!=path:
		_status("recovery_not_authorized","Explicitly restore the previous generation first");return false
	var previous:=_disk(path+".prev")
	var current:=_disk(path)
	if previous.code!="valid" or previous.token!=_recovery_previous_hash or current.token!=_recovery_current_token or current.token=="" or current.code in ["valid","world_mismatch","unsupported_schema"]:
		_status("recovery_changed","Recovery generations changed or belong to an incompatible world; no files replaced");return false
	var token:String=current.token
	var current_code:String=current.code
	previous.clear();current.clear()
	if not _write_stage(ecology,path,view):return false
	# Recheck exactly the same bounded generation bytes before any rename.
	if FileAccess.get_sha256(path+".prev")!=_recovery_previous_hash or (current_code=="missing" and FileAccess.file_exists(path)) or (current_code!="missing" and FileAccess.get_sha256(path)!=token):
		_status("recovery_changed","Recovery files changed during validation");return false
	var quarantine:=""
	if current_code!="missing":
		quarantine=path+".corrupt."+token
		if FileAccess.file_exists(quarantine) or DirAccess.dir_exists_absolute(_absolute(quarantine)):
			_status("quarantine_exists","Corrupt generation already has a preserved file; no files replaced");return false
		if DirAccess.rename_absolute(_absolute(path),_absolute(quarantine))!=OK:
			_status("quarantine_failed","Could not preserve corrupt current bytes");return false
	if DirAccess.rename_absolute(_absolute(path+".tmp"),_absolute(path))!=OK:
		# The previous committed generation and preserved corrupted bytes remain
		# intact; restore original name where possible without overwriting.
		if not quarantine.is_empty() and not FileAccess.file_exists(path):
			DirAccess.rename_absolute(_absolute(quarantine),_absolute(path))
		_status("current_replace_failed","Recovery save replacement failed; previous generation preserved");return false
	_record_verified(path,_staged_token)
	_clear_recovery()
	_status("recovered_saved","Recovered world saved; previous generation retained",{"previous_available":true,"quarantined":quarantine})
	return true

func _receipt_sequence(rows:Dictionary,serial:Variant)->bool:
	if not _whole(serial,0,50000) or rows.size()!=int(serial):return false
	for n in range(1,int(serial)+1):
		if not rows.has("manual:"+str(n)):return false
	return true

# Manual gathers keep their exact sequential IDs. Worker felling adds a
# receipt suffix binding the named shift, without a second stock ledger or
# breaking old chronological/hand-feed accounting. Reject duplicate serials.
func _gather_receipt_sequence(rows:Dictionary,serial:Variant)->Variant:
	if not _whole(serial,0,Gather.MAX_RECEIPTS) or rows.size()!=int(serial):return null
	var keys:Array=[];keys.resize(int(serial))
	for request in rows:
		if not request is String or not request.begins_with("manual:"):return null
		var number:String=request.get_slice(":",1)
		if not number.is_valid_int():return null
		var n:=int(number)
		if n<1 or n>int(serial) or keys[n-1]!=null:return null
		var plain:="manual:"+str(n)
		if request!=plain and not request.begins_with(plain+":clear:"):return null
		keys[n-1]=request
	return keys

func _ecology_shape_ok(e:Dictionary)->bool:
	# Guard variant types used by existing deep component validators. JSON
	# decoding alone is not permission to index an arbitrary nested value.
	for key in ["entities","patches","active","plant_locations","managed_receipts","managed_feed","events","birth_events","plants"]:
		if not e.get(key) is Dictionary:return false
	for key in ["pending","fast_order","plant_weather_ids"]:
		if not e.get(key) is Array:return false
	if not _whole(e.get("tick"),0,MAX_GAME_DAY*Ecology.DAY_TICKS) or not _whole(e.get("cursor"),0,e.pending.size()):return false
	var life_day:int=int(e.tick)/Ecology.DAY_TICKS
	for key in ["managed_counter","birth_counter","capacity_rejections","wood_harvested"]:
		if not _whole(e.get(key),0,9007199254740991):return false
	for key in ["births","deaths","attacks","feeding","drinking","travel"]:
		if not _whole(e.events.get(key),0,9007199254740991):return false
	if not _whole(e.get("fast_day"),0,life_day+1) or not _whole(e.get("fast_cursor"),0,e.fast_order.size()):return false
	var frac=e.get("fast_fraction")
	if typeof(frac) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(frac)) or frac<=0 or frac>1:return false
	if not _whole(e.get("plant_weather_day"),0,life_day+(1 if e.fast_day!=0 else 0)) or not _whole(e.get("plant_weather_cursor"),0,e.plant_weather_ids.size()):return false
	if e.entities.size()>Ecology.MAX_ENTITIES or e.patches.size()>Ecology.MAX_PATCHES or e.plant_locations.size()>Plants.MAX_PLANTS or e.pending.size()>e.entities.size() or e.fast_order.size()>e.entities.size() or e.plant_weather_ids.size()>e.plant_locations.size():return false
	if not _whole(e.plants.get("clock"),maxi(0,life_day-1),life_day+(1 if e.fast_day!=0 else 0)):return false
	var weather_ids:Dictionary={}
	for id in e.plant_weather_ids:
		if not id is String or weather_ids.has(id) or not e.plant_locations.has(id):return false
		weather_ids[id]=true
	if e.plant_weather_ids.is_empty() and e.plant_weather_cursor!=0:return false
	for key in e.active:
		if not e.patches.has(key) or e.active[key]!=true:return false
	for key in e.patches:
		var r=e.patches[key]
		if not r is Dictionary or not r.get("generated") is bool:return false
		for field in ["row","col","plankton","plankton_initial","plankton_capacity","plankton_regenerated","plankton_consumed","last_regen_tick"]:
			if not _whole(r.get(field),0,9007199254740991):return false
	for key in e.entities:
		var a=e.entities[key]
		if not a is Dictionary:return false
		for field in ["id","species_id","species_key","model_id","tile","action","owner","goal_id","life_stage","mother_id","father_id"]:
			if not a.get(field) is String:return false
		for field in ["lat","lon","home_lat","home_lon","bearing"]:
			if typeof(a.get(field)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(a[field])):return false
		for field in ["health","hunger","thirst","fatigue","carcass_remaining","carcass_created","carcass_consumed","represented_count","last_action_tick","age_days"]:
			if not _whole(a.get(field),0,9007199254740991):return false
		if not a.get("alive") is bool or not a.get("lifecycle") is Dictionary:return false
	for key in e.birth_events:
		if not _whole(e.birth_events[key],1,6):return false
	for key in e.managed_feed:
		if not _whole(e.managed_feed[key],0,9007199254740991) or not e.managed_receipts.has(key):return false
	for key in e.managed_receipts:
		if e.managed_receipts[key]!=true or not e.managed_feed.has(key):return false
	return true

# Array owners have already validated their own receipt histories. Build one
# transient membership set for the final orphan scan; never cache or serialize
# it, alter the ledgers, or replace the distinct external credit checks.
static func _reservation_owner_index(groups:Array)->Dictionary:
	var owned:Dictionary={}
	for ids in groups:
		for id in ids:owned[id]=true
	return owned

func _cross_owner_valid(data:Dictionary,water:Dictionary,cultivated,farmed=null,survived=null,secured=null,demolition_ids:Array=[],care=null,hauling=null,tanks=null,lights=null,comfort=null,market=null,husbandry=null,market_distribution_ids:Array=[],trading=null,sewage=null,power=null)->bool:
	var s:Dictionary=data.production;var c:Dictionary=data.construction;var e:Dictionary=data.ecology;var l:Dictionary=data.loose
	var day:int=int(e.tick)/Ecology.DAY_TICKS
	var construction_day:int=int(c.day)
	# The game gate may leave one day awaiting workshop/loose-source work.
	# A workshop cannot run ahead of ecology and has no arbitrary clock offset.
	if construction_day>day or day-construction_day>1 or c.calendar_offset!=0 or c.crew_capacity!=(survived.workforce_capacity() if survived!=null else (Camp.PEOPLE.size() if data.has("camp") else 2)):return false
	if not c.calendar_enabled and (construction_day!=0 or s.clock!=0 or s.pending or not c.pending.is_empty()):return false
	if int(s.clock)>day*24 or (s.pending and int(s.clock)>=day*24):return false
	if construction_day==day and (s.clock!=day*24 or s.pending or not c.pending.is_empty()):return false
	if int(l.clock)>construction_day or construction_day-int(l.clock)>1 or day-int(l.clock)>1 or (l.pending and int(l.clock)>=construction_day):return false
	if not _whole(water.get("clock"),maxi(0,day-1),int(l.clock)) or int(l.clock)-int(water.clock)>1 or (water.pending and (int(water.clock)>=construction_day or int(l.clock)!=construction_day or l.pending)):return false
	var gather_keys:Variant=_gather_receipt_sequence(data.gathering.receipts,data.get("gather_serial"))
	if gather_keys==null or not _receipt_sequence(l.receipts,data.get("loose_serial")):return false
	# Each actual accepted receipt was issued at a synchronized day boundary.
	var credited:Dictionary={}
	if data.has("camp"):
		for id in Camp.SUPPLIES:credited["camp:"+id]=true
	var last_tick:=-1;var last_generation:Dictionary={}
	var clear_day:=-1;var clear_workers:Dictionary={}
	for n in range(1,int(data.gather_serial)+1):
		var r:Dictionary=data.gathering.receipts[gather_keys[n-1]]
		if int(r.ecology_tick)<last_tick or int(r.generation)<int(last_generation.get(r.source_id,0)):return false
		last_tick=int(r.ecology_tick);last_generation[r.source_id]=int(r.generation)
		var request:String=gather_keys[n-1]
		if request.get_slice(":",2)=="clear":
			var receipt_day:int=int(r.ecology_tick)/Ecology.DAY_TICKS
			var prefix:="manual:"+str(n)+":clear:"+str(receipt_day)+":"
			if not request.begins_with(prefix):return false
			var worker:=request.substr(prefix.length())
			if clear_day!=receipt_day:clear_day=receipt_day;clear_workers.clear()
			if clear_workers.has(worker) or clear_workers.size()>=MAX_CLEARANCE_WORKERS:return false
			clear_workers[worker]=true
		if int(r.production_hour)!=(int(r.ecology_tick)/Ecology.DAY_TICKS)*24 or credited.has(r.receipt_id):return false
		credited[r.receipt_id]=true
	var last_day:=-1
	for n in range(1,int(data.loose_serial)+1):
		var r:Dictionary=l.receipts["manual:"+str(n)]
		if int(r.day)<last_day:return false
		last_day=int(r.day)
		if int(r.production_hour)!=int(r.day)*24 or credited.has(r.receipt_id):return false
		if r.has("worker_id"):
			if survived==null or not survived.states.has(r.worker_id) or not survived.families.people.has(r.worker_id):return false
			var worker:Dictionary=survived.families.people[r.worker_id]
			var worker_state:Dictionary=survived.states[r.worker_id]
			if int(worker.joined_day)>=int(r.day) or not survived.families.adult(r.worker_id,int(r.day)) or (int(worker_state.death_day)>=0 and int(worker_state.death_day)<int(r.day)):return false
		credited[r.receipt_id]=true
	for r in water.collections.values():
		if credited.has(r.receipt_id):return false
		credited[r.receipt_id]=true
	for r in e.get("carcass_claims",{}).values():
		if credited.has(r.receipt_id):return false
		var external:Dictionary=s.external.get(r.receipt_id,{})
		if external.is_empty() or external.get("resource")!=r.resource_id or int(external.get("quantity",-1))!=int(r.units) or int(external.get("hour",-1))!=int(r.production_hour):return false
		credited[r.receipt_id]=true
	for r in e.get("shed_feathers",{}).get("claims",{}).values():
		if credited.has(r.receipt_id):return false
		var external:Dictionary=s.external.get(r.receipt_id,{})
		if external.is_empty() or external.get("resource")!=r.resource_id or int(external.get("quantity",-1))!=1 or int(external.get("hour",-1))!=int(r.production_hour):return false
		credited[r.receipt_id]=true
	for row in cultivated.rows.values():
		if int(row.harvest_day)>=0:
			var receipt:String=cultivated._harvest_receipt(row.id)
			if credited.has(receipt):return false
			credited[receipt]=true
	for id in cultivated.orchard_external_ids():
		if credited.has(id):return false
		credited[id]=true
	if farmed!=null:
		for id in farmed.expected_external_ids():
			if credited.has(id):return false
			credited[id]=true
	# Ecology validates the actual carcass transfer amounts; independently
	# reconcile any consumed advanced-method tool receipt with real research.
	var hunting_audit:Dictionary=Ecology.CitizenHunting.cross_owner_tool_receipts(data)
	if not hunting_audit.ok:return false
	var farm_reservations:Array=farmed.expected_reservation_ids() if farmed!=null else []
	farm_reservations.append_array(cultivated.orchard_reservation_ids())
	var survival_reservations:Dictionary=survived.expected_reservation_ids() if survived!=null else {}
	var safety_reservations:Dictionary=secured.expected_reservation_ids() if secured!=null else {}
	var civic_reservations:Dictionary=care.expected_reservation_ids() if care!=null else {}
	if sewage!=null and not sewage.route.is_empty():civic_reservations[sewage._receipt(sewage.route)]=true
	if comfort!=null:civic_reservations.merge(comfort.expected_reservation_ids())
	if market!=null:civic_reservations.merge(market.expected_reservation_ids())
	var haul_reservations:Array=hauling.reservation_ids() if hauling!=null else []
	var tank_reservations:Array=tanks.expected_reservation_ids() if tanks!=null else []
	var lamp_reservations:Array=lights.expected_reservation_ids() if lights!=null else []
	for id in demolition_ids:
		if credited.has(id):return false
		credited[id]=true
	var livestock_supplies:Array=husbandry.supply_ids() if husbandry!=null else []
	if husbandry!=null:
		for id in husbandry.external_ids():
			if credited.has(id):return false
			credited[id]=true
	if trading!=null:
		for id in trading.expected_external_ids():
			if credited.has(id):return false
			credited[id]=true
	for id in s.external:
		if not credited.has(id) and not (_development_fixture and str(id).begins_with("fixture:")):return false
	for id in s.jobs:
		if not str(id).begins_with("BUILDJOB-"):return false
	var feeds:Dictionary=e.get("hand_feed_receipts",{})
	var feed_acquired:=0;var feed_gather_cursor:=1
	for n in range(1,feeds.size()+1):
		var id:="animalcare:%s:%d"%[world.world_seed,n]
		var r:Dictionary=feeds[id]
		while feed_gather_cursor<=int(data.gather_serial):
			var g:Dictionary=data.gathering.receipts[gather_keys[feed_gather_cursor-1]]
			if int(g.ecology_tick)>int(r.issued_tick):break
			if g.resource_id==Ecology.HAND_FEED_RESOURCE:feed_acquired+=int(g.units)
			feed_gather_cursor+=1
		if n>feed_acquired:return false
		var reservation:Dictionary=s.reservations.get(id,{})
		var req:Dictionary=reservation.get("requirements",{})
		if reservation.get("status")!="consumed" or int(reservation.get("hour",-1))!=int(r.production_hour) or req.size()!=1 or int(req.get(Ecology.HAND_FEED_RESOURCE,0))!=1:return false
	var array_owned:=_reservation_owner_index([farm_reservations,haul_reservations,tank_reservations,lamp_reservations,livestock_supplies,market_distribution_ids,trading.expected_reservation_ids() if trading!=null else [],power.expected_reservation_ids() if power!=null else []])
	for id in s.reservations:
		if feeds.has(id) or hunting_audit.receipts.has(id) or survival_reservations.has(id) or safety_reservations.has(id) or civic_reservations.has(id) or array_owned.has(id):continue
		if not str(id).begins_with("build:") and not str(id).begins_with("production:BUILDJOB-") and not str(id).begins_with("cultivate:") and not str(id).begins_with("cache:"):return false
	return true

# Only the original V2 release predates the research/HUD authority.
# Reconstruct its automatically granted era skills from the two validated
# historical catalogs, never from technologies introduced by later releases.
const PRE_RESEARCH_BUILDINGS:="67c36189aed304cc4155aa75d3d7bbacdaf91562642f647503ddc3cfa764a823"
const PRE_RESEARCH_PRODUCTION:="2c1c439d558f8d8ba4aa3d221a9836383c6226af91d9a23fc21fcfb3f91f4df9"
func _pre_research_skills(data:Dictionary,owner,settlement)->Array:
	if data.has("research") or data.has("citizen_survival") or data.has("citizen_money") or data.get("view",{}).has("city_journal") or data.get("view",{}).has("city_calendar_credit"):return []
	if data.construction.get("catalog_fingerprint")!=PRE_RESEARCH_BUILDINGS or data.production.get("catalog_digest")!=PRE_RESEARCH_PRODUCTION:return []
	var historic:Dictionary=owner._predecessor_definition_ids(PRE_RESEARCH_BUILDINGS)
	if historic.is_empty() or not catalog.accepts_save_digest(PRE_RESEARCH_PRODUCTION):return []
	var skills:Array=TECHS.duplicate()
	for definition in owner.definitions():
		if not historic.has(definition.id) or owner.ERA_ORDER.find(Camp.required(definition,owner.ERA_ORDER))>settlement.rank:continue
		for technology in definition.techs:
			if technology not in skills:skills.append(technology)
	for recipe in catalog.list_recipes(settlement.era):
		if catalog.save_recipe_allowed(PRE_RESEARCH_PRODUCTION,recipe.id) and recipe.tech not in skills:skills.append(recipe.tech)
	return skills

func _restore_validated(data:Dictionary)->Dictionary:
	# Validate all components in fresh owners before changing any live state.
	if not ready or _payload_flora_revision(data,int(world.world_seed))!=world.flora_revision() or data.get("atlas")!=world.atlas_hash() or data.get("environment")!=world.environment_hash():return {}
	# Nondefault scenario is part of the immutable environment identity.
	# Historical saves omit it; reject forged/redundant values before any owners.
	if world.has_method("climate_scenario"):
		var scenario:String=world.climate_scenario()
		if (scenario=="temperate" and data.has("climate_scenario")) or (scenario!="temperate" and data.get("climate_scenario")!=scenario):return {}
	elif data.has("climate_scenario"):return {}
	if not data.get("ecology") is Dictionary or not data.get("production") is Dictionary or not data.get("construction") is Dictionary or not data.get("gathering") is Dictionary or not data.get("loose") is Dictionary:return {}
	var view:Dictionary={}
	var virtual_ledger=null
	if world.has_method("virtual_contract") and not data.has("view"):return {}
	if data.has("view"):
		if not data.view is Dictionary:return {}
		view=data.view
		for key in ["lat","lon","zoom"]:
			if not (view.get(key) is int or view.get(key) is float) or not is_finite(float(view[key])):return {}
		if absf(float(view.lat))>PI/2 or absf(float(view.lon))>PI or float(view.zoom)<5.0:return {}
		if world.has_method("virtual_contract"):
			var coords=preload("res://game/scripts/virtual_world_coordinates.gd")
			if not world.valid_location(view.lat,view.lon) or float(view.zoom)>(8000.0 if world.side_length_m==coords.LEGACY_SIDE_M else 6000.0):return {}
			if not view.get("virtual_position") is Dictionary or not view.get("virtual_region_state") is Dictionary:return {}
			var meters:Array=coords.to_meters(view.virtual_position,world.side_length_m)
			if meters.size()!=2:return {}
			var actual:Array=world.global_meters(view.lat,view.lon)
			if absf(meters[0]-actual[0])>.001 or absf(meters[1]-actual[1])>.001:return {}
			var window:Variant=view.get("render_window_km")
			if not _whole(window,8,16 if world.side_length_m==coords.LEGACY_SIDE_M else 12) or int(window)%2!=0 or float(view.zoom)>int(window)*500.0:return {}
			virtual_ledger=preload("res://game/scripts/virtual_region_state.gd").new()
			if not virtual_ledger.restore(view.virtual_region_state) or virtual_ledger.seed!=world.world_seed or virtual_ledger.region_count!=int(world.side_length_m)/coords.REGION_M:return {}
			if not data.get("ecology") is Dictionary or not _whole(data.ecology.get("tick"),0,MAX_GAME_DAY*Ecology.DAY_TICKS):return {}
			if virtual_ledger.day!=int(data.ecology.tick)/Ecology.DAY_TICKS:return {}
			if view.has("city_zoning") and not preload("res://game/scripts/city_zoning_registry.gd").valid_snapshot(world,view.city_zoning,virtual_ledger.day):return {}
			if view.has("city_journal") or view.has("city_calendar_credit"):
				if world.virtual_contract() not in [coords.CONTRACT,coords.PLAY_CONTRACT]:return {}
				var journal=preload("res://game/scripts/settlement_event_journal.gd")
				var calendar=preload("res://game/scripts/settlement_calendar.gd")
				var credit:Variant=view.get("city_calendar_credit")
				if not (credit is int or credit is float) or not is_finite(float(credit)) or float(credit)<0.0 or float(credit)>calendar.CREDIT_LIMIT:return {}
				if not journal.valid_snapshot(view.get("city_journal"),virtual_ledger.day):return {}
		elif float(view.zoom)>600 or view.has("city_zoning"):return {}
	if not _ecology_shape_ok(data.ecology):return {}
	var next_stock=Production.new(catalog)
	if not next_stock.restore(data.production):return {}
	var next_construction=Construction.new()
	if not next_construction.configure(world,next_stock,definitions,0,2):return {}
	var legacy:bool=data.get("schema")==LEGACY_SCHEMA
	if legacy and data.has("water_service"):return {}
	if not legacy and (not data.get("water_service") is Dictionary or data.water_service.is_empty()):return {}
	var raw_water:Dictionary=data.get("water_service",{})
	var next_water=WaterService.new(world,next_stock,next_construction)
	if not next_water.prepare_restore(raw_water):return {}
	next_construction.set_utility_service(next_water)
	var next_camp:Camp
	if data.has("camp"):
		next_camp=Camp.new()
		if data.has("district") or not next_camp.validate(world,data.camp,data.production):return {}
		next_construction.assign_camp(next_camp.point)
		if virtual_ledger!=null:
			var point:Array=world.global_meters(next_camp.point[0],next_camp.point[1])
			var region=preload("res://game/scripts/virtual_world_coordinates.gd").region(point[0],point[1],world.side_length_m)
			var actual:Dictionary=virtual_ledger.region_snapshot(region)
			if int(actual.get("population",-1))<0 or int(actual.population)>1024:return {}
	var next_power=null
	if next_camp!=null and Tiles.enabled(world) and not _development_fixture:
		next_power=CommissionedPower.new(world,next_construction,next_stock)
		if not next_power.prepare_restore(data.get("commissioned_power",{})):return {}
		next_construction.set_power_service(next_power)
	elif data.has("commissioned_power"):return {}
	# Bind the candidate for construction's exact historical demolition
	# proof; complete hygiene/pipe/flow replay below is still mandatory.
	var next_sewer=null
	if next_camp!=null and Tiles.enabled(world) and not _development_fixture:
		next_sewer=Sewer.new(world,next_construction,next_stock,null)
		if not next_sewer.prepare_restore(data.get("wastewater",{})) or not next_construction.set_wastewater_service(next_sewer):return {}
	elif data.has("wastewater"):return {}
	if not next_construction.restore(data.construction):return {}
	if next_camp!=null:
		next_camp.update(next_construction,catalog,TECHS)
		for record in next_construction.list_instances(true):
			var def:Dictionary=next_construction._record_definition(record)
			var age:=Construction.ERA_ORDER.find(record.construction_era)
			if age>next_camp.rank or age<Construction.ERA_ORDER.find(Camp.required(def,Construction.ERA_ORDER,world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"])) or record.created_day<Camp.DAYS[age]:return {}
			if world.distance_m(record.lat,record.lon,next_camp.point[0],next_camp.point[1])<next_construction._radius(def)+1.5:return {}
	else:
		for record in next_construction.list_instances(true):
			if record.definition_id=="BLD-000038":return {}
	var next_plants=Plants.new(world.world_seed)
	var next_ecology=Ecology.new()
	if not next_ecology.initialize(world,next_plants,null,false) or not next_ecology.restore(data.ecology):return {}
	if next_ecology.test_mode:return {}
	if next_construction.current_day()>int(next_ecology.tick)/Ecology.DAY_TICKS:return {}
	var serial= data.get("gather_serial",-1)
	if not (serial is int or serial is float) or not is_finite(float(serial)) or int(serial)!=float(serial) or serial<0 or serial>1000000000:return {}
	var next_gather=Gather.new(next_ecology,next_stock)
	if not next_gather.restore(data.gathering):return {}
	for id in next_gather.receipts:
		if str(id).begins_with("manual:") and (not str(id).get_slice(":",1).is_valid_int() or int(str(id).get_slice(":",1))>int(serial)):return {}
	var next_loose=Loose.new(next_ecology,next_stock)
	if not next_loose.restore(data.loose):return {}
	if not Loose.MineralOutcrop.validate_era_history(next_loose.receipts,next_construction,next_stock,next_camp,Camp.DAYS,Camp.TARGETS):return {}
	var lserial=data.get("loose_serial",-1)
	if not (lserial is int or lserial is float) or not is_finite(float(lserial)) or int(lserial)!=float(lserial) or lserial<0 or lserial>1000000000:return {}
	for id in next_loose.receipts:
		if str(id).begins_with("manual:") and (not str(id).get_slice(":",1).is_valid_int() or int(str(id).get_slice(":",1))>int(lserial)):return {}
	if legacy:
		if not next_water.migrate_empty(int(next_loose.clock)):return {}
	elif not next_water.restore(raw_water):return {}
	var next_raw_tanks=null
	if Tiles.enabled(world):
		next_raw_tanks=RawTanks.new(world,next_stock,next_construction,next_water)
		if not next_raw_tanks.restore(data.get("raw_water_tanks"),next_construction.current_day()):return {}
		next_construction.set_raw_tanks(next_raw_tanks)
	elif data.has("raw_water_tanks"):return {}
	var next_cultivation=Cultivation.new(world,next_stock,next_construction,next_water)
	if not next_cultivation.restore(data.get("cultivation",{}),int(next_construction.current_day()),data.production,int(next_water.clock)):return {}
	var next_farms=null
	if Tiles.enabled(world):
		next_farms=CropFarms.new(world,next_stock,next_construction)
		if not next_farms.restore(data.get("farms",{}),next_construction.current_day(),data.production):return {}
		if next_farms.pending_day!=0 and (next_water.clock!=next_construction.current_day() or next_water.pending or not next_cultivation.synchronized(next_construction.current_day()) or next_construction.pending_work() or next_stock.is_tick_pending()):return {}
	elif data.has("farms"):return {}
	var next_workday:=-1;var next_preused:=0;var next_hunt_used:=0
	if data.has("daily_workforce"):
		var saved_work:Variant=data.daily_workforce
		if not Tiles.enabled(world) or not saved_work is Dictionary or saved_work.size() not in [2,3] or not _whole(saved_work.get("day"),-1,next_construction.current_day()+1) or not _whole(saved_work.get("preused"),0,1024) or not _whole(saved_work.get("hunt_used",0),0,2):return {}
		next_workday=int(saved_work.day);next_preused=int(saved_work.preused);next_hunt_used=int(saved_work.get("hunt_used",0))
		if next_workday!=-1 and next_workday<next_construction.current_day():return {}
	var next_survival=null
	if Tiles.enabled(world) and next_camp!=null and not _development_fixture:
		next_survival=Survival.new(world,next_stock,next_construction,next_camp)
		if not next_survival.restore(data.get("citizen_survival",{}),next_construction.current_day(),data.production):return {}
	elif data.has("citizen_survival"):return {}
	if next_camp!=null:
		var expected_population:int=next_survival.living_count() if next_survival!=null else next_camp.residents.size()
		var expected_crew:int=next_survival.workforce_capacity() if next_survival!=null else Camp.PEOPLE.size()
		if next_construction.crew_capacity()!=expected_crew:return {}
		if virtual_ledger!=null:
			var point:Array=world.global_meters(next_camp.point[0],next_camp.point[1])
			var region=preload("res://game/scripts/virtual_world_coordinates.gd").region(point[0],point[1],world.side_length_m)
			if int(virtual_ledger.region_snapshot(region).get("population",-1))!=expected_population:return {}
	var next_safety=null
	if next_survival!=null:
		next_safety=PublicSafety.new(world,next_stock,next_construction,next_camp)
		if not next_safety.restore(data.get("public_safety",{}),next_construction.current_day(),data.production,next_survival):return {}
	elif data.has("public_safety"):return {}
	var next_education=null
	if next_survival!=null:
		next_education=CitizenEducation.new(next_construction)
		if data.has("citizen_education"):
			if not next_education.restore(data.citizen_education,next_construction.current_day(),next_survival):return {}
		else:next_education.last_day=next_construction.current_day();next_education.start_day=next_construction.current_day()
	elif data.has("citizen_education"):return {}
	var next_civic=null
	if next_survival!=null:
		next_civic=Civic.new(world,next_stock,next_construction)
		if not next_civic.restore(data.get("civic_services",{}),next_construction.current_day(),next_survival,data.production):return {}
	elif data.has("civic_services"):return {}
	var next_hygiene=null
	if next_survival!=null:
		next_hygiene=Hygiene.new(world,next_stock,next_construction,next_camp)
		if not data.has("hygiene_care") and next_construction.list_instances(true).any(func(b):return HygieneCatalog.has(str(b.definition_id))):return {}
		if not next_hygiene.restore(data.get("hygiene_care"),next_construction.current_day(),next_survival,data.production):return {}
	elif data.has("hygiene_care"):return {}
	if next_sewer!=null:
		if next_hygiene==null:return {}
		next_sewer.hygiene=next_hygiene
		if not next_sewer.restore(data.get("wastewater",{})) or (data.has("wastewater") and next_sewer.route.is_empty()):return {}
	elif data.has("wastewater"):return {}
	var next_leisure=null
	if next_survival!=null:
		next_leisure=Leisure.new(world,next_stock,next_construction,next_camp)
		# The original meeting shelter predates the leisure owner. An exact
		# accepted historical prefix with no council variant is proof that
		# its older save legitimately has no leisure history. Do not silently
		# accept missing service state for later paid operational venues.
		if not data.has("communal_leisure") or (data.get("communal_leisure") is Dictionary and data.communal_leisure.is_empty()):
			var predecessor:=next_construction._predecessor_definition_ids(str(data.construction.catalog_fingerprint))
			var pre_leisure:bool=not predecessor.is_empty() and not predecessor.has("PBL-000044")
			for b in next_construction.list_instances(true):
				var venue:=str(b.definition_id)
				if not CivicVariants.is_leisure(venue):continue
				if venue==CivicVariants.BASE_MEETING and (not next_construction.tile_placement_enabled() or pre_leisure):continue
				return {}
		if not next_leisure.restore(data.get("communal_leisure",{}),next_construction.current_day(),next_survival):return {}
	elif data.has("communal_leisure"):return {}
	var next_haul=null
	if next_survival!=null:
		next_haul=Haul.new(world,next_stock,next_construction,next_construction._basket_storage)
		var hauls:Variant=data.get("local_haul")
		if hauls==null and next_construction.list_instances(true).any(func(b):return HaulCatalog.has(str(b.definition_id))):return {}
		var haul_day:int=next_survival.last_day
		if hauls!=null:
			if not hauls is Dictionary or not _whole(hauls.get("day"),maxi(0,next_construction.current_day()-1),next_construction.current_day()):return {}
			haul_day=int(hauls.day)
		if not next_haul.restore(hauls,haul_day):return {}
	elif data.has("local_haul"):return {}
	var next_lighting=null
	if next_survival!=null:
		next_lighting=OutdoorLighting.new()
		var lamp_state:Variant=data.get("outdoor_lighting")
		var lamp_day:int=next_survival.last_day
		if lamp_state!=null:
			if not lamp_state is Dictionary or not _whole(lamp_state.get("last_day"),maxi(0,next_construction.current_day()-1),next_construction.current_day()):return {}
			lamp_day=int(lamp_state.last_day)
		if not next_lighting.configure(next_construction,next_stock,lamp_day) or not next_lighting.restore(lamp_state,lamp_day):return {}
		next_construction.set_outdoor_lighting(next_lighting)
	elif data.has("outdoor_lighting"):return {}
	var next_surface=null
	if next_survival!=null:
		next_surface=SurfaceWorksites.new()
		var surface_data:Variant=data.get("surface_worksites")
		if surface_data==null and next_construction.list_instances(true).any(func(b):return SurfaceCatalog.has(str(b.definition_id))):return {}
		var surface_day:int=next_survival.last_day
		if surface_data!=null:
			if not surface_data is Dictionary or not _whole(surface_data.get("last_day"),maxi(0,next_construction.current_day()-1),next_construction.current_day()):return {}
			surface_day=int(surface_data.last_day)
		if not next_surface.configure(world,next_stock,next_construction,next_loose,surface_day) or not next_surface.restore(surface_data,surface_day,int(lserial)):return {}
		next_construction.set_surface_worksites(next_surface)
		next_survival.bind_occupational_surface(next_surface)
		if not next_survival.validate_occupational_history(next_surface) or (next_civic!=null and not next_civic.validate_trauma_history(next_surface,next_survival)):return {}
	elif data.has("surface_worksites"):return {}
	var next_starter_distribution=null
	if next_survival!=null:
		next_starter_distribution=StarterDistribution.new(world,next_stock,next_construction,next_camp)
		if not next_starter_distribution.restore(data.get("starter_market_distribution",{}),next_survival.last_day,next_survival):return {}
		next_construction.set_starter_distribution(next_starter_distribution)
	elif data.has("starter_market_distribution"):return {}
	var next_market=null
	if next_survival!=null:
		next_market=SnackMarket.new(world,next_stock,next_construction,next_camp)
		if not data.has("snack_market") and next_construction.list_instances(true).any(func(b):return SnackCatalog.has(str(b.definition_id))):return {}
		if not next_market.restore(data.get("snack_market"),next_construction.current_day(),next_survival,data.production):return {}
		next_construction.set_snack_market(next_market)
	elif data.has("snack_market"):return {}
	var next_careers=null
	if next_survival!=null:
		next_careers=Careers.new(world,next_construction)
		if not next_careers.restore(data.get("citizen_careers",{}),next_construction.current_day(),next_survival,next_education,next_safety,next_civic,next_stock,next_farms,next_ecology.hunting_state,next_water,next_haul,next_hygiene,next_surface,next_market):return {}
	elif data.has("citizen_careers"):return {}
	if next_education!=null and not next_education.validate_practical_mentors(next_careers):return {}
	if next_hygiene!=null and next_hygiene.last_day==next_construction.current_day():
		var service_day:int=next_hygiene.last_day
		var occupied_services:Array=next_careers.occupied_work_ids(service_day) if next_careers!=null else []
		if next_safety!=null:
			for duty in next_safety.staff_assignments():occupied_services.append(str(duty.entity_id))
		if next_education!=null:
			for teacher in next_education.teacher_assignments():occupied_services.append(str(teacher.entity_id))
			for student in next_education.view().attendance:occupied_services.append(str(student.entity_id))
		if next_civic!=null:
			occupied_services.append_array(next_civic.benefits().keys())
			for worker in next_civic.staff_assignments():occupied_services.append(str(worker.entity_id))
			if next_civic.benefits().size()+next_hygiene.benefits().size()>48:return {}
		if next_haul!=null:
			for shift in next_haul.daily_assignments(service_day):occupied_services.append(str(shift.entity_id))
		if next_surface!=null:
			for shift in next_surface.daily_assignments(service_day):occupied_services.append(str(shift.entity_id))
		for worker in next_hygiene.staff_assignments():
			if str(worker.entity_id) in occupied_services:return {}
		for person in next_hygiene.benefits():
			if person in occupied_services:return {}
	if next_surface!=null and next_surface.last_day==next_construction.current_day():
		var care_exclusions:Array=next_civic.benefits().keys() if next_civic!=null else []
		if next_hygiene!=null:care_exclusions.append_array(next_hygiene.benefits().keys())
		if next_education!=null:
			for student in next_education.view().attendance:care_exclusions.append(str(student.entity_id))
		for shift in next_surface.daily_assignments(next_surface.last_day):
			if str(shift.entity_id) in care_exclusions:return {}
	if next_market!=null and next_market.last_day==next_construction.current_day():
		var market_day:int=next_market.last_day
		var retail_blocked:Array=next_careers.occupied_work_ids(market_day) if next_careers!=null else []
		var care_visits:Array=next_civic.benefits().keys() if next_civic!=null else []
		if next_safety!=null:
			for duty in next_safety.staff_assignments():retail_blocked.append(str(duty.entity_id))
		if next_education!=null:
			for teacher in next_education.teacher_assignments():retail_blocked.append(str(teacher.entity_id))
			for student in next_education.view().attendance:retail_blocked.append(str(student.entity_id))
		if next_civic!=null:
			for worker in next_civic.staff_assignments():retail_blocked.append(str(worker.entity_id))
		if next_hygiene!=null:
			care_visits.append_array(next_hygiene.benefits().keys())
			for worker in next_hygiene.staff_assignments():retail_blocked.append(str(worker.entity_id))
		if next_haul!=null:
			for shift in next_haul.daily_assignments(market_day):retail_blocked.append(str(shift.entity_id))
		if next_surface!=null:
			for shift in next_surface.daily_assignments(market_day):retail_blocked.append(str(shift.entity_id))
		retail_blocked.append_array(care_visits)
		if care_visits.size()+next_market.benefits().size()>48:return {}
		for worker in next_market.staff_assignments(market_day):
			if str(worker.entity_id) in retail_blocked:return {}
		for buyer in next_market.benefits():
			if buyer in retail_blocked:return {}
	if next_leisure!=null and next_leisure.last_day==next_construction.current_day():
		var blocked:Array=next_careers.occupied_work_ids(next_leisure.last_day) if next_careers!=null else []
		if next_safety!=null:
			for duty in next_safety.staff_assignments():blocked.append(str(duty.entity_id))
		if next_education!=null:
			for teacher in next_education.teacher_assignments():blocked.append(str(teacher.entity_id))
			for student in next_education.view().attendance:blocked.append(str(student.entity_id))
		if next_civic!=null:
			blocked.append_array(next_civic.benefits().keys())
			for staff in next_civic.staff_assignments():blocked.append(str(staff.entity_id))
		if next_hygiene!=null:
			blocked.append_array(next_hygiene.benefits().keys())
			for staff in next_hygiene.staff_assignments():blocked.append(str(staff.entity_id))
		if next_haul!=null:
			for shift in next_haul.daily_assignments(next_leisure.last_day):blocked.append(str(shift.entity_id))
		if next_surface!=null:
			for shift in next_surface.daily_assignments(next_leisure.last_day):blocked.append(str(shift.entity_id))
		if next_market!=null:
			blocked.append_array(next_market.benefits().keys())
			for worker in next_market.staff_assignments(next_leisure.last_day):blocked.append(str(worker.entity_id))
		for person in next_leisure.benefits():
			if person in blocked:return {}
	var next_money=null
	if next_survival!=null:
		next_money=CityMoney.new(world,next_construction)
		if not next_money.restore(data.get("citizen_money",{}),next_construction.current_day(),next_survival,next_careers,next_safety,next_market,next_haul):return {}
		if not next_survival.validate_tax_history(next_money):return {}
	elif data.has("citizen_money"):return {}
	var next_trade=null
	if next_money!=null:
		if data.has("player_material_trade") and not data.player_material_trade is Dictionary:return {}
		next_trade=MaterialTrade.new(world,next_stock,next_construction,next_money,next_haul,next_survival)
		if not next_trade.restore(data.get("player_material_trade",{}),next_construction.current_day(),data.production):return {}
	elif data.has("player_material_trade"):return {}
	if next_haul!=null and not next_haul.regional_policy_money_valid(next_money):return {}
	# Restore only proved old delivery identities on a settled calendar.
	# The new owner starts here with no historical feed or product receipts.
	if not data.ecology.has("managed_livestock"):
		next_ecology.husbandry.reconcile_legacy_boundary(next_construction.current_day(),next_ecology,next_construction,next_stock)
	if not next_ecology.husbandry.validate_owners(next_construction,next_ecology,data.production,next_construction.current_day(),next_survival):return {}
	if not _cross_owner_valid(data,next_water.snapshot(),next_cultivation,next_farms,next_survival,next_safety,next_construction.expected_demolition_external_ids(),next_civic,next_haul,next_raw_tanks,next_lighting,next_hygiene,next_market,next_ecology.husbandry,next_starter_distribution.expected_receipts() if next_starter_distribution!=null else [],next_trade,next_sewer,next_power):return {}
	if Tiles.enabled(world) and next_camp!=null and not data.ecology.has("citizen_hunting"):
		next_ecology.hunting_state.last_day=next_construction.current_day()
		if next_construction.current_day()>0:next_ecology.hunting_state.origin=next_camp.point.duplicate()
	var next_research=null
	if world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and not _development_fixture:
		next_research=Research.new();next_research.bind(next_construction,catalog,TECHS)
		if next_camp!=null:
			var historical_skills:Array=next_camp.skills
			if not data.has("research"):
				historical_skills=_pre_research_skills(data,next_construction,next_camp)
				if historical_skills.is_empty():return {}
			elif data.research==null:return {}
			if not next_research.restore(data.get("research"),next_construction.current_day(),next_camp.rank,historical_skills):return {}
		if next_camp==null and data.has("research"):return {}
		var winnowing_shell_seen:=false
		var tailor_shell_seen:=false
		var manual_shell_seen:=false
		var unproven_supply_shops:Dictionary={}
		if next_camp!=null:
			for record in next_construction.list_instances(true):
				if record.definition_id==Winnowing.ID:winnowing_shell_seen=true
				if Tailor.has(str(record.definition_id)):tailor_shell_seen=true
				if ManualWorkshops.has(str(record.definition_id)) or PaidMetallurgy.has(str(record.definition_id)):manual_shell_seen=true
				if StorageBuildings.aux_guarded(str(record.definition_id)):
					var gate:=StorageBuildings.aux_gate(str(record.definition_id))
					if next_construction.research_family(str(record.definition_id))!=gate or not next_research.purchased.has(gate) or int(next_research.purchased[gate])>int(record.created_day) or "research."+gate not in record.accepted_techs or not StorageBuildings.CoastalDepot.site_admitted(world,record):unproven_supply_shops[record.id]=true
				if AdobePlans.is_plan(str(record.get("material_plan",""))):
					if not next_research.purchased.has("family_1_industry") or int(next_research.purchased["family_1_industry"])>int(record.created_day) or "masonry.adobe" not in record.accepted_techs:return {}
				for tech in record.accepted_techs:
					if not str(tech).begins_with("research."):continue
					var family:String=str(tech).trim_prefix("research.")
					if not next_research.purchased.has(family) or int(next_research.purchased[family])>int(record.created_day):return {}
				if record.has("demolition"):
					for tech in record.demolition.techs:
						if not str(tech).begins_with("research."):continue
						var family:String=str(tech).trim_prefix("research.")
						if not next_research.purchased.has(family) or int(next_research.purchased[family])>int(record.demolition.day):return {}
				if Cobbler.has(str(record.definition_id)) or WoodTub.has(str(record.definition_id)) or WoodTool.has(str(record.definition_id)) or SeedBank.has(str(record.definition_id)) or Segmented.has(str(record.definition_id)) or Glass.has(str(record.definition_id)) or Reserve.has(str(record.definition_id)) or Grain.has(str(record.definition_id)) or Census.has(str(record.definition_id)) or Plots.is_farm(str(record.definition_id)) or SafetyBuildings.has(str(record.definition_id)) or TrainingBuildings.has(str(record.definition_id)) or StorageBuildings.has(str(record.definition_id)) or ((Industry.has(str(record.definition_id)) or ExtraHousing.has(str(record.definition_id)) or CivicVariants.has(str(record.definition_id)) or SpecialStorage.has(str(record.definition_id)) or HaulCatalog.has(str(record.definition_id)) or RecipeVariants.has(str(record.definition_id)) or RawWaterCatalog.has(str(record.definition_id)) or Lights.has(str(record.definition_id)) or HygieneCatalog.has(str(record.definition_id)) or PracticalSchool.has(str(record.definition_id)) or SurfaceCatalog.has(str(record.definition_id)) or SnackCatalog.has(str(record.definition_id)) or MasonryCatalog.has(str(record.definition_id)) or PortableCatalog.has(str(record.definition_id))) and not next_construction.research_family(str(record.definition_id)).is_empty()):
					var gate:String=next_construction.research_family(str(record.definition_id))
					if gate.is_empty() or not next_research.purchased.has(gate) or int(next_research.purchased[gate])>int(record.created_day) or "research."+gate not in record.accepted_techs:return {}
		# Existing pre-activation empty shop shells are preserved, but actual
		# new custody (including released history and saved incoming filters)
		# must prove the original research at placement. Normal verified saves
		# avoid this additional receipt scan entirely.
		if not unproven_supply_shops.is_empty():
			for key in next_stock.validation_reservation_ids_matching("cache:"):
				var parts:=str(key).split(":")
				if parts.size()==3 and unproven_supply_shops.has(parts[1]):return {}
			for id in data.construction.get("storage_filters",{}).get("entries",{}):
				if unproven_supply_shops.has(id):return {}
			# A queued arrival reserves destination space before the first
			# cache receipt exists. Both endpoint histories and standing rules
			# require the original research entitlement, not a later grant.
			if next_haul!=null:
				for row in next_haul.jobs.values():
					if unproven_supply_shops.has(str(row.source)) or unproven_supply_shops.has(str(row.destination)):return {}
				for row in next_haul._replenishment.values():
					if unproven_supply_shops.has(str(row.source)) or unproven_supply_shops.has(str(row.destination)):return {}

		# Actual jobs at historical manual shell aliases need the original
		# family purchased no later than placement and the exact method no
		# later than dispatch. Empty historical shells gain nothing on load.
		if next_camp!=null and manual_shell_seen:
			for jid in next_stock.validation_job_ids():
				if not str(jid).begins_with("BUILDJOB-"):continue
				var job:Dictionary=next_stock.validation_job(jid)
				var shell:Dictionary=next_construction.get_instance(str(job.station_instance))
				var physical:=str(shell.get("definition_id",""))
				if not ManualWorkshops.has(physical) and not PaidMetallurgy.has(physical):continue
				var gate:=PaidMetallurgy.gate(physical) if PaidMetallurgy.has(physical) else ManualWorkshops.gate(physical)
				var recipe:Dictionary=next_stock.catalog.recipe(str(job.recipe_id))
				var exact:bool=PaidMetallurgy.accepts(next_construction.definition(physical),recipe,next_construction.tile_placement_enabled()) if PaidMetallurgy.has(physical) else ManualWorkshops.accepts(physical,recipe)
				if not exact or next_construction.research_family(physical)!=gate or not next_research.purchased.has(gate) or int(next_research.purchased[gate])>int(shell.created_day) or "research."+gate not in shell.accepted_techs or int(next_research.purchased[gate])*24>int(job.started_at):return {}
				var method:=str(recipe.tech)
				var method_paid:bool=method in next_research.starter or method in next_research.legacy
				if not method_paid:
					for family in next_research.purchased:
						if method in next_research.nodes[family].grants and int(next_research.purchased[family])*24<=int(job.started_at):method_paid=true;break
				if not method_paid:return {}
		# Existing empty historic tailoring shells are preserved. Genuine
		# active or completed new jobs must prove the original paid family,
		# exact accepted placement token and existing method chronology.
		if next_camp!=null and tailor_shell_seen:
			for recipe_id in Tailor.RECIPES:
				for jid in next_stock.validation_job_ids_matching("BUILDJOB-",Tailor.STATION,recipe_id):
					var job:Dictionary=next_stock.validation_job(jid)
					var shell:Dictionary=next_construction.get_instance(str(job.station_instance))
					if not Tailor.has(str(shell.get("definition_id",""))):continue
					if next_construction.research_family(Tailor.ID)!=Tailor.GATE or not next_research.purchased.has(Tailor.GATE) or int(next_research.purchased[Tailor.GATE])>int(shell.created_day) or "research."+Tailor.GATE not in shell.accepted_techs or Tailor.TECH not in next_research.techs() or int(next_research.purchased[Tailor.GATE])*24>int(job.started_at):return {}
		if next_camp!=null:
			for feed in Aromatic.FEEDS:
				for jid in next_stock.validation_job_ids_matching("BUILDJOB-",Aromatic.STATION,"aroma_"+feed):
					var batch:Dictionary=next_stock.validation_job(jid)
					var gate_id:String=next_construction.research_family(Aromatic.STATION)
					if not next_research.purchased.has(gate_id) or int(next_research.purchased[gate_id])*24>int(batch.started_at) or not Aromatic.gate_at(next_research,int(batch.started_at)):return {}
		# Existing pre-activation yard shells may have no jobs at all.
		# Only an actual new yard job must have its original family bought
		# no later than dispatch, even if other workshops share the recipe.
		if next_camp!=null and winnowing_shell_seen:
			for recipe_id in Winnowing.RECIPES:
				for jid in next_stock.validation_job_ids_matching("BUILDJOB-",Winnowing.STATION,recipe_id):
					var job:Dictionary=next_stock.validation_job(jid)
					if next_construction.get_instance(str(job.station_instance)).get("definition_id")!=Winnowing.ID:continue
					if not next_research.purchased.has(Winnowing.GATE) or int(next_research.purchased[Winnowing.GATE])*24>int(job.started_at) or "food.mill" not in next_research.techs():return {}
	elif data.has("research"):return {}
	if not next_ecology.husbandry.validate_alias_research(next_construction,next_research.purchased if next_research!=null else {}):return {}
	if next_research!=null and next_camp!=null and not next_ecology.husbandry.pens.is_empty() and next_ecology.husbandry.last_day!=next_research.last_day:return {}
	if next_money!=null and next_research!=null and not next_money.validate_currency(next_research.techs(),next_research.purchased):return {}
	if next_civic!=null and next_research!=null:
		if not next_civic.validate_dispensary_research(next_research.purchased):return {}
		var care_state:Dictionary=next_civic.snapshot()
		for key in care_state.history:
			var visits:Dictionary=care_state.history[key]
			for lane in ["clinic","hospital"]:
				if int(visits.get(lane,0))==0:continue
				var gate:="medicine_novice" if lane=="clinic" else "medicine_advanced"
				if not next_research.purchased.has(gate) or int(next_research.purchased[gate])>int(key):return {}
	if next_surface!=null and not next_surface.validate_forage_research(next_research.purchased if next_research!=null else {}):return {}
	if next_education!=null and next_research!=null and not next_education.validate_alias_research(next_research.purchased):return {}
	if next_lighting!=null and (not next_lighting.solar.validate_research(next_research.purchased if next_research!=null else {}) or not next_lighting.validate_extra_research(next_research.purchased if next_research!=null else {})):return {}
	if next_hygiene!=null and next_research!=null and not next_hygiene.validate_research(next_research.purchased):return {}
	if next_market!=null and next_research!=null and not next_market.validate_research(next_research.purchased,next_camp.era if next_camp!=null else ERA):return {}
	if next_farms!=null:
		if not next_farms.validate_alias_research(next_research.purchased if next_research!=null else {}):return {}
		if not next_farms.validate_precision_research(next_research.purchased if next_research!=null else {},data.production):return {}
		if not next_farms.auto_sow.is_empty() and (next_research==null or next_camp==null or not next_farms.validate_auto_sow_research(next_research.techs(),next_camp.era,next_research.purchased)):return {}
		for cycle in next_farms.rows.values():
			var spec:Dictionary=CropFarms.CROPS.get(str(cycle.get("crop","")),{})
			var gate:String=str(spec.get("required_research",""))
			if not gate.is_empty() and (next_research==null or not next_research.purchased.has(gate) or int(next_research.purchased[gate])>int(cycle.ordered_day)):return {}
	if next_cultivation.orchards!=null and not next_cultivation.orchards.validate_module_research(next_research.purchased if next_research!=null else {}):return {}
	if next_cultivation.orchards!=null and not next_cultivation.orchards.rows.is_empty():
		if next_research==null or not next_research.purchased.has("agriculture_basic"):return {}
		for orchard_row in next_cultivation.orchards.rows.values():
			if int(next_research.purchased["agriculture_basic"])>int(orchard_row.planted_day):return {}
	if next_safety!=null and next_research!=null and not next_safety.validate_research(next_research.purchased):return {}
	var next_techs:Array=next_research.techs() if next_research!=null else (next_camp.skills if next_camp!=null else TECHS)
	if next_survival!=null and (not next_survival.thermal.validate_research(next_techs,next_research.purchased if next_research!=null else {}) or not next_survival.thermal.validate_location_evidence(next_careers,next_leisure)):return {}
	var next_quota=Quota.new(next_construction,next_stock,next_techs,next_camp.era if next_camp!=null else ERA)
	var base_settled:bool=not next_construction.pending_work() and not next_stock.is_tick_pending() and next_loose.clock==next_construction.current_day() and not next_loose.pending and next_water.clock==next_construction.current_day() and not next_water.pending and (next_raw_tanks==null or next_raw_tanks.synchronized(next_construction.current_day())) and next_cultivation.synchronized(next_construction.current_day()) and (next_farms==null or next_farms.synchronized(next_construction.current_day())) and (next_survival==null or next_survival.synchronized(next_construction.current_day())) and (next_safety==null or next_safety.synchronized(next_construction.current_day())) and (next_education==null or next_education.synchronized(next_construction.current_day())) and (next_civic==null or next_civic.synchronized(next_construction.current_day())) and (next_hygiene==null or next_hygiene.synchronized(next_construction.current_day())) and (next_surface==null or next_surface.synchronized(next_construction.current_day())) and (next_market==null or next_market.synchronized(next_construction.current_day())) and (next_starter_distribution==null or next_starter_distribution.synchronized(next_construction.current_day())) and (next_leisure==null or next_leisure.synchronized(next_construction.current_day())) and (next_haul==null or next_haul.last_day==next_construction.current_day()) and (next_lighting==null or next_lighting.last_day==next_construction.current_day()) and (next_careers==null or next_careers.synchronized(next_construction.current_day())) and (next_money==null or next_money.synchronized(next_construction.current_day()))
	if not next_quota.restore(data.get("quotas",{}),base_settled) or not next_quota.validate_research(next_research.purchased if next_research!=null else {}):return {}
	var observations=WildlifeObservations.new()
	var raw_obs:Variant=data.get("wildlife_observations",{})
	if not raw_obs is Dictionary or (data.has("wildlife_observations") and raw_obs.is_empty()) or not observations.restore(raw_obs,next_ecology):return {}
	var next_district=null
	if data.has("district"):
		if not data.district is Dictionary:return {}
		next_district=preload("res://game/scripts/originai_workforce.gd").new()
		if not next_district.restore(next_construction,world,data.district,true):return {}
		if not next_construction.follow_calendar(next_district):return {}
	if not _valid_pasture_trip(data.get("pasture_trip",{}),next_ecology,next_construction,next_survival):return {}
	if (data.has("area_queue") or data.has("area_progress")) and not data.has("area_shift"):return {}
	var areas:=_validate_area_queue(data.get("area_order",{}),data.get("area_queue",[]),data.get("area_progress",{}),next_construction.current_day(),data.has("pasture_trip"),next_camp)
	if areas.is_empty() or (not areas.head.is_empty() and next_camp==null):return {}
	var area_busy:Array=[];var area_day:int=next_construction.current_day()
	if next_careers!=null:
		area_busy.append_array(next_careers.occupied_work_ids(area_day))
		if next_careers.synchronized(area_day):area_busy.append_array(next_careers.view().actual_shifts.keys())
	if next_education!=null and next_education.synchronized(area_day):
		for student in next_education.view().attendance:area_busy.append(str(student.entity_id))
	if next_civic!=null and next_civic.synchronized(area_day):area_busy.append_array(next_civic.benefits().keys())
	if next_hygiene!=null and next_hygiene.synchronized(area_day):area_busy.append_array(next_hygiene.benefits().keys())
	if next_market!=null and next_market.synchronized(area_day):area_busy.append_array(next_market.benefits().keys())
	if next_leisure!=null and next_leisure.synchronized(area_day):area_busy.append_array(next_leisure.benefits().keys())
	var market_worker:String=next_starter_distribution.assignment(area_day) if next_starter_distribution!=null else ""
	if not market_worker.is_empty():
		if market_worker in area_busy or market_worker==str(data.get("pasture_trip",{}).get("worker","")):return {}
		area_busy.append(market_worker)
	if next_ecology.husbandry.last_day==area_day:
		for pen in next_ecology.husbandry.pens.values():
			if not market_worker.is_empty() and market_worker in pen.keepers:return {}
			# Existing schema-1 saves retain prior compatibility. New
			# preference-bearing pens must not claim an occupied resident.
			if pen.has("preferred_keeper"):
				for keeper in pen.keepers:
					if keeper in area_busy:return {}
			area_busy.append_array(pen.keepers)
	var saved_clearance:Variant=data.get("clearance_order",{})
	if not saved_clearance is Dictionary:return {}
	if not saved_clearance.is_empty():
		var clearance_adapter:=SiteClearance.new()
		if not clearance_adapter.bind(world,next_ecology,next_gather) or not _valid_clearance_order(saved_clearance,area_day,next_construction,next_camp,clearance_adapter):return {}
		if not next_construction.starter_clear_target.is_empty() and saved_clearance.definition==Plots.STORAGE_YARD:
			var target:Array=next_construction.starter_clear_target
			var center:=_clearance_center(saved_clearance)
			if world.distance_m(target[0],target[1],center[0],center[1])>.001:return {}
		saved_clearance=saved_clearance.duplicate(true)
		for field in ["day","orientation","plot_width","plot_depth"]:saved_clearance[field]=int(saved_clearance[field])
		for field in ["x","z","width","depth"]:saved_clearance.tiles[field]=int(saved_clearance.tiles[field])
	var clearance_shift:Variant=data.get("clearance_shift",{})
	if not _valid_clearance_shift(clearance_shift,area_day,next_survival,next_gather.receipts,area_busy):return {}
	if not clearance_shift.is_empty():
		clearance_shift=clearance_shift.duplicate(true);clearance_shift.day=int(clearance_shift.day)
	for assignment in clearance_shift.get("assignments",[]):area_busy.append(assignment.worker)
	if not _valid_area_shift(data.get("area_shift",{}),area_day,next_survival,int(lserial),data.loose.receipts,area_busy):return {}
	var area_shift:Dictionary=data.get("area_shift",{}).duplicate(true)
	if not area_shift.is_empty():
		for field in ["day","first_receipt","last_receipt"]:area_shift[field]=int(area_shift[field])
	if next_sewer!=null and not next_sewer.route.is_empty() and not next_sewer.eligible(next_research,int(next_sewer.route.installed_day)):return {}
	if next_trade!=null and not next_trade.validate_research(next_research):return {}
	if next_power!=null and not next_power.restore_validated(next_research,next_construction.current_day(),data.production,next_camp.era):return {}
	var next_residential=ResidentialAllocation.new()
	if not next_residential.restore(world,next_construction,next_research,data.get("residential_allocation",{}),next_construction.current_day()):return {}
	if not next_residential.rows.is_empty() and (next_camp==null or not next_construction.automatic_construction):return {}
	return {"residential_allocation":next_residential,"sewer":next_sewer,"commissioned_power":next_power,"player_trade":next_trade,"clearance_order":saved_clearance.duplicate(true),"clearance_shift":clearance_shift.duplicate(true),"area_order":areas.head,"area_queue":areas.tail,"area_progress":areas.progress,"area_shift":area_shift,"pasture_trip":data.get("pasture_trip",{}).duplicate(true),"camp":next_camp,"research":next_research,"survival":next_survival,"safety":next_safety,"education":next_education,"civic":next_civic,"hygiene":next_hygiene,"surface_worksites":next_surface,"snack_market":next_market,"starter_distribution":next_starter_distribution,"leisure":next_leisure,"haul":next_haul,"lighting":next_lighting,"careers":next_careers,"money":next_money,"workday":next_workday,"workday_preused":next_preused,"workday_hunt_used":next_hunt_used,"wildlife_observations":observations,"district":next_district,"production":next_stock,"construction":next_construction,"plants":next_plants,"ecology":next_ecology,"gathering":next_gather,"gather_serial":int(serial),"loose":next_loose,"loose_serial":int(lserial),"water_service":next_water,"raw_tanks":next_raw_tanks,"cultivation":next_cultivation,"farms":next_farms,"quotas":next_quota,"view":view.duplicate(true)}

func load_snapshot(data:Dictionary)->Dictionary:
	var validated:=_restore_validated(data)
	if validated.is_empty():return {}
	_clear_recovery()
	return _apply_restored(validated,"snapshot")

func _apply_restored(validated:Dictionary,generation:String)->Dictionary:
	residential_allocation=validated.residential_allocation
	production=validated.production;construction=validated.construction;gathering=validated.gathering;gather_serial=validated.gather_serial;loose=validated.loose;loose_serial=validated.loose_serial;water_service=validated.water_service;raw_tanks=validated.get("raw_tanks");cultivation=validated.cultivation;farms=validated.get("farms");quotas=validated.quotas
	district=validated.get("district")
	camp=validated.get("camp");research=validated.get("research");survival=validated.get("survival");safety=validated.get("safety");education=validated.get("education");civic=validated.get("civic");hygiene=validated.get("hygiene");sewer=validated.get("sewer");surface_worksites=validated.get("surface_worksites");snack_market=validated.get("snack_market");starter_distribution=validated.get("starter_distribution");leisure=validated.get("leisure");haul=validated.get("haul");lighting=validated.get("lighting");careers=validated.get("careers");money=validated.get("money");player_trade=validated.get("player_trade");commissioned_power=validated.get("commissioned_power");workday=int(validated.get("workday",-1));workday_preused=int(validated.get("workday_preused",0));workday_hunt_used=int(validated.get("workday_hunt_used",0))
	gathering.set_ranger_safety(safety)
	wildlife_observations=validated.wildlife_observations
	# The candidate owner/calendar pair was already validated and bound during restore.
	# Do not retroactively invalidate valid historical buildings. Rebind only new placement assessment.
	area_order=validated.area_order;area_queue=validated.area_queue;area_progress=validated.area_progress;_area_daily_shift=validated.area_shift;area_report="";search_walks={}
	pasture_trip=validated.pasture_trip;pasture_notice=""
	clearance_order=validated.clearance_order;_clearance_daily_shift=validated.clearance_shift;_worker_clearance_adapter=null;_clearance_visuals=[];clearance_notice="Worker clearance restored; review actual remaining sources." if not clearance_order.is_empty() else ""
	_starter_yard_cursor=0;_starter_yard_day=-1;_starter_yard_clear_candidate={};_starter_yard_clear_attempt_day=-1
	_bind_site_clearance(validated.ecology)
	validated["restore_generation"]=generation
	return validated

func restore_file(path:String)->Dictionary:
	if not ready:_status("not_ready","World is not ready");return {}
	var current:=_disk(path)
	if current.code=="valid":
		_record_verified(path,current.token)
		_clear_recovery();_status("loaded_current","Current world restored",{"restore_generation":"current"})
		return _apply_restored(current.validated,"current")
	var previous:=_disk(path+".prev")
	_status("current_unavailable","Current world could not be restored",{"current":current.code,"previous":previous.code,"previous_available":previous.code=="valid"})
	return {}

func restore_previous(path:String)->Dictionary:
	# Caller explicitly selected fallback, no automatic rollback.
	if not ready:_status("not_ready","World is not ready");return {}
	var current:=_disk(path)
	if current.code=="valid":
		_status("current_valid","Current generation is valid; recovery was not performed");return {}
	var previous:=_disk(path+".prev")
	if previous.code!="valid":
		_status("previous_unavailable","Previous generation is unavailable or invalid",{"current":current.code,"previous":previous.code});return {}
	_recovery_path=path;_recovery_previous_hash=previous.token;_recovery_current_token=current.token
	_status("loaded_previous","Previous known-good generation restored; normal save will not overwrite damaged current",{"restore_generation":"previous","previous_available":true,"current":current.code,"can_save_recovered":current.token!="" and current.code not in ["world_mismatch","unsupported_schema"]})
	return _apply_restored(previous.validated,"previous")
