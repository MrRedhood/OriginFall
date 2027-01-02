extends RefCounted
## Read-only route coverage for the independent city stock ledger. Distinguish
## a real source mechanism from a reachable source, an owned resource, or a
## currently permitted production job. This module never discovers, credits,
## reserves, grows, spawns, or transports anything.
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const Managed=preload("res://game/scripts/managed_livestock.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Botanical=preload("res://game/scripts/botanical_clipping.gd")
const Volcanic=preload("res://game/scripts/volcanic_margin_stock.gd")
const Granite=preload("res://game/scripts/granite_margin_stock.gd")
const Limestone=preload("res://game/scripts/limestone_margin_stock.gd")
const BallClay=preload("res://game/scripts/ball_clay_margin_stock.gd")
const Fireclay=preload("res://game/scripts/fireclay_margin_stock.gd")
const Magnetite=preload("res://game/scripts/river_magnetite_margin_stock.gd")
const Pumice=preload("res://game/scripts/pumice_margin_stock.gd")
const SpringSeep=preload("res://game/scripts/spring_seep_stock.gd")
const HaliteCoast=preload("res://game/scripts/halite_coast_stock.gd")
const MineralOutcrop=preload("res://game/scripts/mineral_outcrop_stock.gd")
const SilicaNodule=preload("res://game/scripts/silica_nodule_stock.gd")
const Wildlife=preload("res://game/scripts/animal_ecology.gd")
const Shed=preload("res://game/scripts/wildlife_shed_stock.gd")
const Hunt=preload("res://game/scripts/citizen_hunting.gd")
const Seeds=preload("res://game/scripts/wild_seed_sites.gd")
const Farms=preload("res://game/scripts/city_crop_farms.gd")
const Orchards=preload("res://game/scripts/city_orchards.gd")
const Culture=preload("res://game/scripts/cultivation.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Nonbuilding=preload("res://game/scripts/city_nonbuilding_assets.gd")
const SURFACE_IDS:=["river_freshwater","lake_freshwater","river_pebble","river_gravel","river_sand","alluvial_clay","basalt","cobble"]
const LITTER_ASSETS:=["PLT-000026","PLT-000055","PLT-000171","PLT-000163"]
const MAX_PRODUCERS:=2000
var _catalog
var _source_index:Dictionary={}
var _cache_key:=""
var _binding_valid:=false
## A single lazy compact reachability view, never a second stock authority.
## Owner definitions are immutable until configure; mode/revision and both
## catalog fingerprints define the witness. The weak owner does not pin a
## previous world when the guide is rebound.
const WITNESS_SCOPE:="Abstract catalog source-chain witness; excludes quantities, research, site conditions, staff, time, hardware and construction bootstrapping. Does not guarantee supply."
var _witness_owner:WeakRef
var _witness_owner_key:=""
var _witness_key:=""
var _witness_executable:Dictionary={}
var _witness_available:Dictionary={}
var _witness_rebuilds:=0

func _init(catalog)->void:
	_catalog=catalog

func _route(id:String,kind:String,text:String,asset:String="",extra:Dictionary={})->void:
	if _catalog==null or not _catalog.valid or not _catalog.has_resource(id):return
	if not _source_index.has(id):_source_index[id]=[]
	var route:Dictionary={"kind":kind,"detail":text}
	if not asset.is_empty():route["asset_id"]=asset
	route.merge(extra)
	if route not in _source_index[id]:_source_index[id].append(route)

## Rebuild the compact route index only when the actual generation revision
## or independent city mode changes. No runtime profile/model/texture load.
func _build(revision:int,city_v2:bool,legacy_sphere:bool,native_rock:bool=true)->void:
	var key:="%d:%d:%d:%d"%[revision,int(city_v2),int(legacy_sphere),int(native_rock)]
	if key==_cache_key:return
	_cache_key=key;_source_index.clear()
	var data:Dictionary=Binding.for_revision(revision)
	_binding_valid=not data.is_empty()
	for id in SURFACE_IDS:
		var text:="Nearby: eligible shallow freshwater sample. Finite accessible source; reach, current conditions and existing stock rules apply." if id in ["river_freshwater","lake_freshwater"] else "Nearby: qualifying seeded geological surface cell. Only finite loose stock; not an underground deposit."
		if id=="alluvial_clay" and city_v2:
			_route(id,"nearby",text+" Completed clay gathering, surface, hand-digging and hand-tool sites can assign named workers to eligible loose clay; no terrain excavation or new resource pool.","",{"building_ids":["BLD-001009","BLD-000168","BLD-001706","BLD-001746"]})
		elif id=="river_gravel" and city_v2:
			_route(id,"nearby",text+" Completed river gravel surface and hand-tool sites can assign named local workers to the same finite stock.","",{"building_ids":["BLD-001704","BLD-001744"]})
		elif id=="river_sand" and city_v2:
			_route(id,"nearby",text+" Completed river sand gathering and hand-tool sites can assign named local workers to the same finite stock.","",{"building_ids":["BLD-000169","BLD-001708","BLD-001748"]})
		else:_route(id,"nearby",text)
	if not city_v2 and legacy_sphere:
		_route(Limestone.RESOURCE,"nearby","Nearby: qualifying legacy karst landform; finite loose limestone, not an underground deposit.")
	for id in Loose.CALDERA_CHOICES:
		if id==Pumice.RESOURCE and city_v2:continue
		_route(id,"nearby","Nearby: qualifying volcanic caldera surface, finite non-regenerating loose material; per-site daily collection capped.")
	for asset in LITTER_ASSETS:
		for id in Loose.plant_resource_ids(asset,revision):
			_route(id,"nearby","Nearby: finite litter, fibre or mature cutting from the actual named plant. Reach and maturity conditions apply.",asset)
	if city_v2 and revision>=Botanical.MIN_REVISION:
		var products:=Botanical.products_for_revision(revision)
		for asset in products:
			var material:String=products[asset][0]
			var detail:="Select the actual mature healthy reachable named plant and collect finite aerial clipping stock. Seasonal growth controls recovery; no roots, nectar or food."
			if asset==Botanical.HAZEL_ASSET:detail="Select the actual mature healthy reachable hazelnut bush and prune its finite hazel-rod stock. Slow seasonal recovery; separate from fruit, no felling, seed stock or guaranteed return."
			if asset==Botanical.NETTLE_ASSET:detail="Select an actual healthy mature reachable nettle plant. Collect its exact finite raw fibrous aerial stems, distinct from edible leaves. Slow scheduled growth-dependent recovery; prepare/spin/weave separately. No cloth, seed, root or passive credit."
			if asset==Botanical.PINE_RESIN_ASSET:detail="Select an actual healthy mature reachable pine. Collect finite exact raw resin from the living tree, with separate slow seasonal recovery. No trunk felling or processed adhesive stock."
			if asset==Botanical.CORK_BARK_ASSET:detail="Select an actual healthy mature reachable cork oak. Collect finite exact raw cork bark, distinct from acorns and trunk stock; very slow growth-dependent recovery. No cork panel or insulation grant."
			_route(material,"plant",detail,asset,{"lane":"loose"})
	for asset in data.get("profiles",{}):
		for lane in data.profiles[asset].lanes:
			var id:String=data.profiles[asset].lanes[lane]
			_route(id,"plant","Inspect a living %s and collect its exact %s stock. Only actual mature, reachable, accessible recorded plant stock can be collected; season and knowledge may restrict collection."%[asset,lane],asset,{"lane":lane})
	_route(Shed.RESOURCE,"nearby","Nearby: naturally shed finite bird feather; eligible wildlife and reach required." + (" Also requires researched specialist animal processing, an operational textile workshop and an owned tool blank in this city." if city_v2 else ""))
	for asset in Wildlife.CARCASS_RESOURCES:
		if asset==Hunt.BOAR_ASSET and not city_v2:continue
		_route(str(Wildlife.CARCASS_RESOURCES[asset]),"carcass","Select an eligible nearby deceased adult; finite carcass transfer only, never a live animal or catalog model.",asset)
	for id in Camp.SUPPLIES:
		_route(id,"opening_stock","One-time camp opening stock. Not a renewable source or a repeated receipt.")
	_route(Water.RESOURCE,"water_service","Build and maintain the verified rainwater collection basin; rainfall creates finite local catchment stock and an authorized collection transfers it to the communal ledger.","",{"building_id":Water.BASIN_TYPE})
	_route(Culture.RESOURCE,"cultivation","Cultivate an owned raw nut at a valid marked site and complete its first-growth/harvest cycle; one finite harvest.",Culture.ASSET)
	var cultures:Array=[]
	if revision>=1:cultures.append(Culture.BERRY_CROPS)
	if revision>=8:
		cultures.append(Culture.SEED_CROPS)
		if not _catalog.recipe("forage_hut_sort_elderberry_seed").is_empty():cultures.append(Culture.PROCESSED_SEED_CROPS)
	for collection in cultures:
		for asset in collection:
			var crop:Dictionary=collection[asset]
			_route(str(crop.resource),"cultivation","Cultivate exact owned seed or fruit input, wait for suitable growth conditions and make a legitimate finite first harvest.",asset,{"input_id":str(crop.get("input",crop.resource))})
	if city_v2 and revision>=Orchards.REVISION:
		var species:Dictionary=Orchards.for_revision(revision)
		for asset in species:
			var tree:Array=species[asset]
			_route(str(tree[1]),"cultivation","Plant the exact owned tree propagule after basic agriculture research, wait through its perennial juvenile suitable days, and collect mature finite annual seasonal fruit. The same tree remains living.",asset,{"input_id":tree[0]})
	if city_v2:
		for resource in MaterialTrade.import_ids():
			var offer:=MaterialTrade.import_detail(resource)
			if offer.get("terminal_only",false):
				_route(resource,"finite_external_trade","Purchase-only exact imported ingredient (%d opening units, no restock); requires %s and %s research, completed Footpath Transfer Terminal, and actual delivered regional caravan today. Earn coins by genuine goods sales; no domestic source or foreign ship arrival asserted."%[offer.units,str(offer.gate).replace("_"," "),str(offer.additional_gate).replace("_"," ")],"",{"building_ids":[MaterialTrade.TERMINAL],"finite_initial_units":offer.units,"research_id":offer.gate,"era":offer.era,"additional_research_id":offer.additional_gate,"arrival_required":true,"purchase_only":true})
				continue
			_route(resource,"finite_external_trade","Finite external merchant opening lot (%d units shared across trade sites, never passively restocked). Complete and maintain a valid researched trade site; reach %s, research %s and OriginCoin; earn finite credits by real sales. No domestic geology or manufacturing route is implied."%[offer.units,offer.era,str(offer.gate).replace("_"," ")+(" + "+str(offer.additional_gate).replace("_"," ") if offer.has("additional_gate") else "")],"",{"building_ids":[MaterialTrade.ID,MaterialTrade.WAREHOUSE,MaterialTrade.TERMINAL],"finite_initial_units":offer.units,"research_id":offer.gate,"era":offer.era})
			if offer.has("additional_gate"):_source_index[resource][-1]["additional_research_id"]=offer.additional_gate
			if offer.get("buy_only",false):_source_index[resource][-1]["purchase_only"]=true
		_route(Volcanic.RESOURCE,"nearby","Nearby: V2 finite dry volcanic-margin fragments, when an otherwise-empty loose-source cell passes seeded local terrain checks. Not a quarry, ore reserve or guaranteed spawn. Completed matching obsidian collection sites can bind the same finite source.",Volcanic.ASSET,{"building_ids":["BLD-000164","BLD-001703","BLD-001743"]})
		_route(Granite.RESOURCE,"nearby","Nearby: V2 finite procedurally placed granite fragments in eligible otherwise-empty dry foothill cells adjoining actual alpine terrain. Collection requires safe local access, remains capped at three units per site per day, and never implies a mapped deposit, quarry or guaranteed spawn.",Granite.ASSET)
		_route(BallClay.RESOURCE,"nearby","Nearby: V2 finite ball clay at otherwise-empty moist wetland soil margins adjoining verified original alluvial clay stock. Safe dry-footed access, maximum three units/site/day; no excavation, quarry, guaranteed spawn or regeneration.")
		_route(Fireclay.RESOURCE,"nearby","Nearby: V2 finite fireclay fragments in otherwise-empty dry sedimentary margins adjoining verified existing alluvial clay stock; maximum three units/site/day, safe local access, no quarry or guaranteed spawn.")
		_route(Magnetite.RESOURCE,"nearby","Nearby: V2 finite temperate river placer sand at otherwise-empty dry margin adjoining verified original river sand and actual freshwater; max three units/site/day, no mapped ore reserve or regeneration.")
		_route(Pumice.RESOURCE,"nearby","Nearby: V2 finite loose pumice fragments at otherwise-empty dry volcanic margins; three units per site/day, safe local access, no mapped deposit, quarry or regeneration. Completed pumice surface and hand-tool sites can bind the same finite stock.","",{"building_ids":["BLD-001710","BLD-001750"]})
		_route(Limestone.RESOURCE,"nearby","Nearby: seeded V2 finite loose limestone fragments at otherwise-empty dry sedimentary freshwater margins. Requires accessible dry ground; maximum three units per site per day, no regeneration, mapped deposit or quarry. Completed Surface Stone Gathering Camp and Limestone Rubble collection or hand-tool station can bind this same eligible finite stock; willing named workers share its daily limit with manual collection.","",{"building_ids":["BLD-000161","BLD-001709","BLD-001749"]})
		_route(HaliteCoast.RESOURCE,"nearby","Nearby: seeded finite dry warm low-relief marine salt crust in an otherwise-empty source cell beside actual sea. Safe dry access, at most three units/site/day, no regeneration. Not ocean-water conversion, mine or guaranteed spawn. A local named citizen area-search order can also collect this same finite crust within 160 m of the camp.")
		for id in SilicaNodule.RESOURCES:
			_route(id,"nearby","Nearby: seeded finite exposed "+id+" nodules adjoining an actual earlier limestone source on otherwise-empty dry sedimentary ground. Safe local access, three units per site/day, no quarry, conversion, guaranteed spawn or regeneration. Completed matching collection sites assign named workers to the same finite stock.","",{"building_ids":["BLD-000163","BLD-001701","BLD-001741"] if id=="flint" else ["BLD-001702","BLD-001742"]})
		for id in MineralOutcrop.RESOURCES+MineralOutcrop.Ore.RESOURCES+(MineralOutcrop.NativeRock.RESOURCES if native_rock else []):
			_route(id,"nearby",MineralOutcrop.detail(id)+" Safe dry route, maximum three units per site/day, finite non-regenerating. No mine, guaranteed spawn or fabricated product. Named local citizen search available within 160 m after exact resource era.")
		for id in Loose.CoastalDebris.RESOURCES:
			_route(id,"nearby",str(Loose.CoastalDebris.DETAILS[id])+" Maximum three units per site/day, finite and non-regenerating. Named local citizen area search within 160 m, safe dry route. No guaranteed spawn, generic river stock or free goods.")
		_route(SpringSeep.RESOURCE,"nearby","Nearby: seeded fresh spring seep on an otherwise-empty inland wet hillside; finite initial pool, at most two units/day replenishment on open days. Requires safe dry access, unoccupied ground and unfrozen, moist local weather. Not a river, lake, modeled aquifer or guaranteed spawn. A local named citizen area-search order can collect the same finite source within 160 m of the camp.")
		for id in Seeds.stock_for_revision(revision):
			_route(id,"wild_seed","Wilderness seed search on the actual current eligible cell. Seeded random outcome may yield nothing or another crop; no targeted or guaranteed reward.")
		for seed in Farms.CROPS:
			if not Farms.crop_supported_at_revision(seed,revision):continue
			var crop:Dictionary=Farms.CROPS[seed]
			var out:=str(crop.get("output",seed))
			_route(out,"farm","Operate a suitable %s crop field, sow owned %s, meet crop season/growth conditions and allocate actual harvest labor."%[crop.kind,seed],str(Farms.CROP_ASSETS.get(seed,"")),{"input_id":seed,"field_kind":crop.kind})
		_route(Farms.STRAW_RESOURCE,"farm","New bread-wheat cycles on an operational general field can yield actual weather-adjusted straw when the mature grain harvest work completes. Requires owned wheat seed and labor; grain and straw are credited together only if both fit. No conversion of harvested grain, retroactive residue or guaranteed stock.",str(Farms.CROP_ASSETS.get("bread_wheat","")),{"input_id":"bread_wheat","field_kind":"general"})
		for asset in Hunt.BASIC:
			for id in Hunt.BASIC[asset]:
				_route(id,"hunting","Actual citizen hunting expeditions may acquire finite products from eligible wild adult deer, rabbits and boar; nearby animals, free willing workers and hunting knowledge are required.",asset)
		for asset in Hunt.SPECIAL:
			for id in Hunt.SPECIAL[asset]:
				_route(id,"hunting","Specialist hunted-animal processing requires research, an operational compatible workshop and owned tool material; finite carcass product only.",asset)
		for id in Managed.output_resources():
			var route:=Playability.livestock_product_route(id)
			if route.species.is_empty() or route.plots.is_empty():continue
			var detail:="Managed livestock: compatible completed pen and genuine captured herd (%s); actual healthy adult, keeper shift and full finite feed/water ration required. Output credited once at the day boundary; no stock grant from artwork."%", ".join(route.species).replace("_"," ")
			if id in Managed.MILK.values():detail+=" Milk requires an actual birth in the previous 180 game days."
			elif id in Managed.EGGS.values():detail+=" Eggs are collected from non-incubating adult females on alternate days."
			elif id=="sheep_wool":detail+=" Adult wool collection occurs on the 90-day age cycle."
			_route(id,"livestock",detail,"",{"species_keys":route.species,"building_ids":route.plots})

func source_routes(id:String,revision:int=Binding.LATEST_REVISION,city_v2:bool=true,legacy_sphere:bool=true,native_rock:bool=true)->Array:
	_build(revision,city_v2,legacy_sphere,native_rock)
	return _source_index.get(id,[]).duplicate(true)

func _select_source_context(construction,context:Dictionary)->void:
	var revision:=int(context.get("flora_revision",Binding.LATEST_REVISION))
	var city_v2:=bool(context.get("city_v2",context.get("research_enabled",true)))
	var legacy_sphere:=true
	# Older planar V1 has neither legacy spherical karst nor the new
	# V2 source policy. The actual construction world distinguishes it.
	if not city_v2 and construction!=null and construction.get("_world")!=null:
		legacy_sphere=not construction.get("_world").has_method("virtual_contract")
	var native_rock:=true
	if construction!=null and construction.get("_world")!=null:native_rock=MineralOutcrop.NativeRock.enabled(construction.get("_world"))
	_build(revision,city_v2,legacy_sphere,native_rock)

## Same monotone fixed point as the independent build-time compiler.
## The only generators are existing source routes and real executable
## recipe owner links; owned inventory and player choices are not inputs.
func _ensure_witness(construction,context:Dictionary)->bool:
	if _catalog==null or not _catalog.valid or construction==null or not construction.has_method("definitions") or not construction.has_method("catalog_fingerprint"):return false
	_select_source_context(construction,context)
	if not _binding_valid:return false
	var owner_key:="%s:%s:%d"%[_catalog.digest,construction.catalog_fingerprint(),int(construction.has_method("tile_placement_enabled") and construction.tile_placement_enabled())]
	if _witness_owner==null or _witness_owner.get_ref()!=construction or _witness_owner_key!=owner_key:
		_witness_owner=weakref(construction);_witness_owner_key=owner_key
		_witness_key="";_witness_executable.clear()
		for d in construction.definitions():
			for rid in Playability.executable_recipes(d,_catalog,construction):_witness_executable[rid]=true
	var key:="%s:%s"%[owner_key,_cache_key]
	if _witness_key==key:return true
	_witness_available.clear()
	var inputs:Dictionary={}
	for id in _source_index:
		for route in _source_index[id]:
			var dependency:=str(route.get("input_id",""))
			if dependency.is_empty():_witness_available[id]=true
			else:
				if not inputs.has(id):inputs[id]=[]
				if dependency not in inputs[id]:inputs[id].append(dependency)
	var recipes:Array=_catalog.list_recipes()
	var changed:=true
	while changed:
		changed=false
		for id in inputs:
			if not _witness_available.has(id) and inputs[id].any(func(input):return _witness_available.has(input)):
				_witness_available[id]=true;changed=true
		for q in recipes:
			if not _witness_executable.has(q.id) or not Aromatic.ingredients(q).keys().all(func(input):return _witness_available.has(input)):continue
			for output in q.outputs:
				if not _witness_available.has(output):_witness_available[output]=true;changed=true
	_witness_key=key;_witness_rebuilds+=1
	return true

## Missing IDs refer to the exact immediate inputs of this recipe, not
## every transitive prerequisite, nor the player's current shortages.
## Null means unresolved scope/owner, not a false assertion about a recipe.
func recipe_source_chain(recipe_id:String,construction=null,context:Dictionary={})->Dictionary:
	if _catalog==null or not _catalog.valid:return {}
	var recipe:Dictionary=_catalog.recipe(recipe_id)
	if recipe.is_empty():return {}
	if not _ensure_witness(construction,context):
		return {"input_chain_witness":null,"executable":null,"unresolved_input_ids":[],"source_chain_scope":WITNESS_SCOPE}
	var missing:Array=[]
	for id in Aromatic.ingredients(recipe):
		if not _witness_available.has(id):missing.append(id)
	missing.sort()
	return {"input_chain_witness":missing.is_empty(),"executable":_witness_executable.has(recipe_id),"unresolved_input_ids":missing,"source_chain_scope":WITNESS_SCOPE}

func describe(id:String,construction=null,production=null,context:Dictionary={})->Dictionary:
	if _catalog==null or not _catalog.valid or not _catalog.has_resource(id):return {}
	_select_source_context(construction,context)
	var city_v2:=bool(context.get("city_v2",context.get("research_enabled",true)))
	var routes:Array=_source_index.get(id,[]).duplicate(true)
	var witness:Variant=_witness_available.has(id) if _ensure_witness(construction,context) else null
	var available_known:bool=production!=null and production.catalog.valid and production.catalog.digest==_catalog.digest and not production.is_tick_pending()
	var units:int=production.available(id) if available_known else 0
	var nearby:=false
	var repeated_route:=false
	var opening:=false
	for row in routes:
		if str(row.kind)=="nearby":nearby=true
		if str(row.kind)=="opening_stock":opening=true
		else:repeated_route=true
	var producers:Array=[]
	var connected:=0
	for q in _catalog.recipes_for_output(id):
		if producers.size()>=MAX_PRODUCERS:break
		var current:=Nonbuilding._site_support(q,construction)
		if current:connected+=1
		producers.append({"id":str(q.id),"name":str(q.name),"workstation":str(q.workstation),"era":str(q.era),"technology":str(q.tech),"connected":current})
	var playability:="playable" if not routes.is_empty() or connected>0 else "reference_only"
	var status:="reference_only"
	if available_known and units>0:status="available"
	elif repeated_route or connected>0:status="conditional_route"
	elif opening:status="opening_supply_only"
	elif not producers.is_empty():status="recipe_reference_only"
	var lines:Array[String]=[]
	if available_known:lines.append("Available owned stock: %d game units (reserved excluded)."%units)
	else:lines.append("Live independent stock unavailable; reference only.")
	if not _binding_valid:lines.append("Plant source bindings unavailable for this generation revision.")
	if routes.is_empty():lines.append("No verified direct source mechanism in this mode. Catalog geography or design notes do not establish a collectible source.")
	for route in routes:lines.append(str(route.detail))
	if connected>0:lines.append("%d catalog producer recipes have compatible construction definitions. Research, materials, labor, site and operating limits still apply."%connected)
	elif not producers.is_empty():lines.append("Catalog producer recipes exist, but an executable construction route is not verified in this context.")
	else:lines.append("No validated manufacturing producer in the catalog; use an actual listed acquisition route when supported." if routes.any(func(r):return r.kind=="finite_external_trade") else "No validated manufacturing producer in the catalog; use an actual natural/farm source when supported.")
	if playability=="reference_only":
		lines.append("Reference only: no implemented acquisition route verified for this exact resource. Existing owned stock, if any, remains valid.")
	else:
		if witness==false:lines.append("Playable mechanism or producer exists, but upstream acquisition route incomplete for this exact resource.")
		elif witness==true:lines.append("Abstract acquisition chain witnessed; live availability, inputs, research and site conditions remain conditional.")
		else:lines.append("Acquisition mechanism found; complete source-chain witness unknown in this owner/world context.")
	if playability!="reference_only":lines.append(WITNESS_SCOPE)
	var meta:Dictionary=_catalog.resource(id)
	var can_search:bool=nearby and available_known and bool(context.get("camp",true))
	if can_search and context.has("era") and not _catalog.era_allows(str(context.era),str(meta.era)):
		can_search=false;lines.append("Nearby collection is locked until the required resource era is reached.")
	if can_search and id==Shed.RESOURCE and city_v2:
		can_search=construction!=null and Hunt.feather_ready(construction,production,context.get("techs",[]),str(context.get("era","Stone Age")))
		if not can_search:lines.append("Nearby feather collection is locked until specialist processing, operational workshop and owned tools are available.")
	return {"resource_id":id,"name":str(meta.name),"available_known":available_known,"available_units":units,"status":status,"playability":playability,"source_chain_witness":witness,"source_chain_scope":WITNESS_SCOPE,"nearby_discovery":nearby,"can_search_nearby":can_search,"routes":routes,"producers":producers,"lines":lines}
