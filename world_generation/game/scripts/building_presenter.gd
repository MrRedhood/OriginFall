class_name OriginFallBuildingPresenter
extends Node3D
## Render-only view of immutable construction snapshots. No inventory or clock writes.
## Load existing allowlisted packs lazily; instantiate only a chosen mesh, never a whole scene.
const OriginalShelters=preload("res://game/scripts/authored_livestock_shelters.gd")
const AuthoredOverlays=preload("res://game/scripts/authored_building_overlays.gd")
const V1Variants=preload("res://game/scripts/v1_variant_catalog.gd")
const EarlyWorkplaces=preload("res://game/scripts/early_workplace_catalog.gd")
const RiverWorkplace=preload("res://game/scripts/river_workplace_catalog.gd")
const Campus = preload("res://game/scripts/campus_catalog.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const FieldAliases=preload("res://game/scripts/city_crop_field_aliases.gd")
const CropVisuals=preload("res://game/scripts/city_crop_visuals.gd")
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const RecipeVariants=preload("res://game/scripts/city_recipe_variants.gd")
const RawWaterCatalog=preload("res://game/scripts/city_raw_water_catalog.gd")
const OilExtras=preload("res://game/scripts/city_oil_fixture_extras.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const HygieneCatalog=preload("res://game/scripts/city_hygiene_catalog.gd")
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
const StarterMarket=preload("res://game/scripts/city_starter_market.gd")
const SnackCatalog=preload("res://game/scripts/city_snack_market_catalog.gd")
const MasonryCatalog=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ExteriorArt=preload("res://game/scripts/city_exterior_art.gd")
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const NoticeBoard=preload("res://game/scripts/city_public_notice_board.gd")
const Winnowing=preload("res://game/scripts/city_winnowing_yard.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const StorageBuildings=preload("res://game/scripts/city_storage_catalog.gd")
const TrainingBuildings=preload("res://game/scripts/city_training_buildings.gd")
const Footpath = preload("res://game/scripts/pedestrian_path_catalog.gd")
const Beacon = preload("res://game/scripts/campus_beacon.gd")
const MAX_VISIBLE:=48
const MAX_CACHED_PACKS:=3
const StatusIcons=preload("res://game/scripts/construction_status_icons.gd")
const Outline=preload("res://game/scripts/construction_outline.gd")
const SupplyPiles=preload("res://game/scripts/starter_supply_piles.gd")
const MAX_VISIBLE_PALLET_YARDS:=8
const MAX_VISIBLE_PALLETS:=96
var _yard_pallets_left:=MAX_VISIBLE_PALLETS
var _yard_sites_left:=MAX_VISIBLE_PALLET_YARDS
const MAX_STATUS_BADGES:=8
const STATUS_BADGE_SCREEN_WIDTH:=68.0
const STATUS_BADGE_SCREEN_HEIGHT:=24.3
const STATUS_BADGE_SCREEN_PADDING:=6.0
const STATUS_BADGE_DISTANCE_M:=125.0
const PACK_DIR:="res://game/building_assets/"
const LocalViewSource=preload("res://game/scripts/building_view_source.gd")
const MANIFEST_PATH:="res://game/data/building_asset_manifest.json"
const CAMPUS_MANIFEST_PATH:="res://game/data/campus_visual_manifest.json"
const API_VERSION:=1
const BucketRenderer=preload("res://game/scripts/virtual_multimesh_buckets.gd")
var _source
var _activity_authority:WeakRef
var _activity_callable:=Callable()
var _world_seed:=""
var _visual_defs:Dictionary={}
var _allowed:Dictionary={}
var _overlay_optional:Dictionary={}
var _overlay_rows:Dictionary={}
var _overlay_rejected:Dictionary={}
var _cache:Dictionary={}
var _lru:Array[String]=[]
var _visible_nodes:Dictionary={}
var _batched:Dictionary={}
var _batcher:Node3D
var _batch_dirty:=true
var _batch_guard_signature:Array=[]
var _batch_sync_skipped:=false
var _batch_submissions:=0
var _batch_skips:=0
var batch_static:=true
var _last:Dictionary={}
var _last_state:Dictionary={}
var _proxy_ghost:StandardMaterial3D
var _proxy_damage:StandardMaterial3D
var _proxy_construction:StandardMaterial3D
var _status_badges:Dictionary={}
var _status_icons:=StatusIcons.new()
var _scaffolds:Dictionary={}
var _scaffold_material:StandardMaterial3D
var _failed:Dictionary={}
var _load_queue:Array[String]=[]
var _active_pack:=""
var _discard_active:=false
var max_visible:int=MAX_VISIBLE
var near_distance_m:float=100.0
var medium_distance_m:float=350.0

func bind(world,authority)->bool:
	var source:=LocalViewSource.new()
	if not source.configure(world,authority):
		return bind_source(null)
	var ok:=bind_source(source)
	if ok and authority.has_signal("campus_activity"):
		_activity_authority=weakref(authority)
		_activity_callable=_campus_activity.bind(weakref(source))
		authority.connect("campus_activity",_activity_callable)
	return ok

var _lighting_night:=false
func set_lighting_night(night:bool)->bool:
	if night==_lighting_night:return false
	_lighting_night=night;return true
func bind_lighting(lighting)->void:
	if _source!=null and _source.has_method("bind_lighting"):_source.bind_lighting(lighting)

func bind_farms(farms)->void:
	if _source!=null and _source.has_method("bind_farms"):_source.bind_farms(farms)

func _unbind_campus_activity()->void:
	if _activity_authority!=null:
		var prior:=_activity_authority.get_ref() as Object
		if is_instance_valid(prior) and _activity_callable.is_valid() and prior.is_connected("campus_activity",_activity_callable):
			prior.disconnect("campus_activity",_activity_callable)
	_activity_authority=null
	_activity_callable=Callable()

func _campus_activity(id:String, source:WeakRef)->void:
	if _source==null or source.get_ref()!=_source or not _visible_nodes.has(id):return
	var beacon=_visible_nodes[id].get_node_or_null("CampusBeacon")
	if beacon!=null:beacon.pulse()


## Accept any conforming read-only provider. A future native adapter can implement
## these two methods without owning the renderer, or exposing mutable simulation.
func bind_source(source)->bool:
	_unbind_campus_activity()
	clear_view()
	_source=null;_world_seed="";_allowed={};_visual_defs={};_overlay_optional={};_overlay_rows={};_overlay_rejected={}
	if source==null or not source is RefCounted or not source.has_method("visual_catalog") or not source.has_method("render_snapshot"):return false
	var raw=source.visual_catalog()
	if not raw is Dictionary or raw.get("ok")!=true or raw.get("version")!=API_VERSION or not raw.get("world_seed") is String or not raw.get("definitions") is Array:return false
	var seed:String=raw.world_seed
	if seed.length()>20 or not seed.is_valid_int() or str(int(seed))!=seed:return false
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not manifest is Dictionary or manifest.get("schema")!=1 or not manifest.get("packs") is Array:return false
	var campus_manifest=JSON.parse_string(FileAccess.get_file_as_string(CAMPUS_MANIFEST_PATH))
	if not campus_manifest is Dictionary or campus_manifest.get("schema")!=1 or campus_manifest.get("kind")!="dedicated_campus_visual_packs" or not campus_manifest.get("packs") is Array:return false
	var early:=EarlyWorkplaces.data()
	var river:=RiverWorkplace.data()
	var civic:=preload("res://game/scripts/civic_catalog.gd").data()
	if early.is_empty() or river.is_empty() or civic.is_empty():return false
	var approvals:Dictionary={}
	var approval_records:Dictionary={}
	for pack in manifest.packs+campus_manifest.packs+early.visual_manifest.packs+river.visual_manifest.packs+[civic.pack]:
		if not pack is Dictionary or not pack.get("file") is String or not pack.get("mesh_names") is Array:return false
		var name:String=pack.file
		if name.get_file()!=name or not name.ends_with(".glb") or approvals.has(name):return false
		var names:Dictionary={}
		for m in pack.mesh_names:
			if not m is String:return false
			names[m]=true
		approvals[name]=names;approval_records[name]=pack
	# Only a source actually exposing an approved variant needs this catalog.
	# The legacy owner still uses its exact historical allowlist and fingerprint.
	var needed_v1:=false
	var v1_definitions:Dictionary={}
	for d in raw.definitions:
		if d is Dictionary and d.get("archetype_id","")!="":needed_v1=true;break
	if needed_v1:
		var v1:=V1Variants.read()
		if v1.is_empty():return false
		for variant in v1.records:v1_definitions[variant.id]=variant
		for pack in v1.variant_packs:
			var file:String=pack.file
			if approvals.has(file):
				var prior:Dictionary=approval_records[file]
				for key in ["repository_path","sha256","path","bytes"]:
					if prior.get(key)!=pack.get(key):return false
			else:approvals[file]={};approval_records[file]=pack
			for mesh in pack.mesh_names:
				if approvals[file].has(mesh):return false
				approvals[file][mesh]=true
	var definitions:Dictionary={}
	var allowed:Dictionary={}
	var aux_supply:Dictionary={}
	var overlays:Array[String]=[]
	var shelter_overlays:Array[String]=[]
	if raw.definitions.is_empty() or raw.definitions.size()>4096:return false
	for d in raw.definitions:
		if not d is Dictionary or not d.get("id") is String or not d.get("pack_file") is String or not d.get("mesh_roles") is Dictionary or not d.get("state_mesh_proxy") is bool:return false
		var id:String=d.id
		if (not id.begins_with("BLD-") and not id.begins_with("PBL-") and not Lights.has(id) and not Exteriors.has(id)) or id.length()!=10 or not id.substr(4).is_valid_int() or definitions.has(id):return false
		if d.get("exact_authored_shelter",false):
			if not source is LocalViewSource or not OriginalShelters.has(id) or not str(d.pack_file).is_empty():return false
			shelter_overlays.append(id)
		if d.get("exact_authored_overlay",false):
			if not source is LocalViewSource or not AuthoredOverlays.rows().has(id):return false
			overlays.append(id)
		if MetalWorks.has(id):
			var pack:=MetalWorks.pack(id)
			var approved:=MetalWorks.definition(id)
			if d.get("authored_metal_stock")!=true or d.pack_file!=pack or d.mesh_roles!=MetalWorks.roles(id) or d.state_mesh_proxy!=bool(approved.state_mesh_proxy) or allowed.has(pack) or approvals.has(pack):return false
			allowed[pack]={}
			for role in MetalWorks.geometry(id):allowed[pack][MetalWorks.visual_id(id)+"_"+role]=true
			definitions[id]={"id":id,"pack_file":pack,"mesh_roles":MetalWorks.roles(id),"state_mesh_proxy":approved.state_mesh_proxy,"authored_metal_stock":true}
			continue
		if Census.has(id):
			if not Census.enabled() or d.get("authored_census")!=true or d.pack_file!=Census.PACK or d.mesh_roles!=Census.ROLES or not d.state_mesh_proxy or allowed.has(Census.PACK) or approvals.has(Census.PACK):return false
			allowed[Census.PACK]={}
			for role in Census.TRIANGLES:allowed[Census.PACK][Census.VISUAL+"_"+str(role)]=true
			definitions[id]={"id":id,"pack_file":Census.PACK,"mesh_roles":Census.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_census":true}
			continue
		if Grain.has(id):
			if not Grain.enabled() or d.get("authored_grain_elevator")!=true or d.pack_file!=Grain.PACK or d.mesh_roles!=Grain.ROLES or not d.state_mesh_proxy or allowed.has(Grain.PACK) or approvals.has(Grain.PACK):return false
			allowed[Grain.PACK]={}
			for role in Grain.TRIANGLES:allowed[Grain.PACK][Grain.VISUAL+"_"+str(role)]=true
			definitions[id]={"id":id,"pack_file":Grain.PACK,"mesh_roles":Grain.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_grain_elevator":true}
			continue
		if Glass.has(id):
			if not Glass.enabled() or d.get("authored_glass_workshop")!=true or d.pack_file!=Glass.PACK or d.mesh_roles!=Glass.ROLES or not d.state_mesh_proxy:return false
			var proof:Dictionary=approval_records.get(Glass.PACK,{})
			if proof.get("sha256")!=Glass.PACK_SHA256 or int(proof.get("bytes",0))!=Glass.PACK_BYTES:return false
			if not allowed.has(Glass.PACK):allowed[Glass.PACK]={}
			for role in Glass.TRIANGLES:
				var mesh_id:=Glass.VISUAL+"_"+str(role)
				if allowed[Glass.PACK].has(mesh_id) or approvals[Glass.PACK].has(mesh_id):return false
				allowed[Glass.PACK][mesh_id]=true
			definitions[id]={"id":id,"pack_file":Glass.PACK,"mesh_roles":Glass.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_glass_workshop":true}
			continue
		if WoodTool.has(id):
			if not WoodTool.enabled() or d.get("authored_wood_tool_workshop")!=true or d.pack_file!=WoodTool.PACK or d.mesh_roles!=WoodTool.ROLES or not d.state_mesh_proxy:return false
			var proof:Dictionary=approval_records.get(WoodTool.PACK,{})
			if proof.get("sha256")!=WoodTool.PACK_SHA256 or int(proof.get("bytes",0))!=WoodTool.PACK_BYTES:return false
			if not allowed.has(WoodTool.PACK):allowed[WoodTool.PACK]={}
			for role in WoodTool.TRIANGLES:
				var mesh_id:=WoodTool.VISUAL+"_"+str(role)
				if allowed[WoodTool.PACK].has(mesh_id) or approvals[WoodTool.PACK].has(mesh_id):return false
				allowed[WoodTool.PACK][mesh_id]=true
			definitions[id]={"id":id,"pack_file":WoodTool.PACK,"mesh_roles":WoodTool.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_wood_tool_workshop":true}
			continue
		if WoodTub.has(id):
			if not WoodTub.enabled() or d.get("authored_wood_tub_workshop")!=true or d.pack_file!=WoodTub.PACK or d.mesh_roles!=WoodTub.ROLES or not d.state_mesh_proxy:return false
			var proof:Dictionary=approval_records.get(WoodTub.PACK,{})
			if proof.get("sha256")!=WoodTub.PACK_SHA256 or int(proof.get("bytes",0))!=WoodTub.PACK_BYTES:return false
			if not allowed.has(WoodTub.PACK):allowed[WoodTub.PACK]={}
			for role in WoodTub.TRIANGLES:
				var mesh_id:=WoodTub.VISUAL+"_"+str(role)
				if allowed[WoodTub.PACK].has(mesh_id) or approvals[WoodTub.PACK].has(mesh_id):return false
				allowed[WoodTub.PACK][mesh_id]=true
			definitions[id]={"id":id,"pack_file":WoodTub.PACK,"mesh_roles":WoodTub.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_wood_tub_workshop":true}
			continue
		if SeedBank.has(id):
			if not SeedBank.enabled() or d.get("authored_seed_bank")!=true or d.pack_file!=SeedBank.PACK or d.mesh_roles!=SeedBank.ROLES or not d.state_mesh_proxy:return false
			var proof:Dictionary=approval_records.get(SeedBank.PACK,{})
			if proof.get("sha256")!=SeedBank.PACK_SHA256 or int(proof.get("bytes",0))!=SeedBank.PACK_BYTES:return false
			if not allowed.has(SeedBank.PACK):allowed[SeedBank.PACK]={}
			for role in SeedBank.TRIANGLES:
				var mesh_id:=SeedBank.VISUAL+"_"+str(role)
				if allowed[SeedBank.PACK].has(mesh_id) or approvals[SeedBank.PACK].has(mesh_id):return false
				allowed[SeedBank.PACK][mesh_id]=true
			definitions[id]={"id":id,"pack_file":SeedBank.PACK,"mesh_roles":SeedBank.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_seed_bank":true}
			continue
		if Reserve.has(id):
			if not Reserve.enabled() or d.get("authored_manual_reserve")!=true or d.pack_file!=Reserve.PACK or d.mesh_roles!=Reserve.ROLES or not d.state_mesh_proxy or approvals.has(Reserve.PACK):return false
			var prior:Dictionary={}
			for role in NoticeBoard.TRIANGLES:prior[NoticeBoard.ID+"_"+str(role)]=true
			if Reserve.PACK!=NoticeBoard.PACK or allowed.get(Reserve.PACK,{})!=prior:return false
			for role in Reserve.TRIANGLES:allowed[Reserve.PACK][Reserve.VISUAL+"_"+str(role)]=true
			definitions[id]={"id":id,"pack_file":Reserve.PACK,"mesh_roles":Reserve.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_manual_reserve":true}
			continue
		if Segmented.has(id):
			if not Segmented.enabled() or d.get("authored_segmented_raw_tank")!=true or d.pack_file!=Segmented.PACK or d.mesh_roles!=Segmented.ROLES or not d.state_mesh_proxy or approvals.has(Segmented.PACK):return false
			var prior_tank:Dictionary={}
			for role in RawWaterCatalog.TIMBER_TRIANGLES:prior_tank[RawWaterCatalog.TIMBER_ID+"_"+str(role)]=true
			if Segmented.PACK!=RawWaterCatalog.TIMBER_PACK or allowed.get(Segmented.PACK,{})!=prior_tank:return false
			for role in Segmented.TRIANGLES:allowed[Segmented.PACK][Segmented.VISUAL+"_"+str(role)]=true
			definitions[id]={"id":id,"pack_file":Segmented.PACK,"mesh_roles":Segmented.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_segmented_raw_tank":true}
			continue
		if StarterMarket.has(id):
			if d.get("authored_starter_market")!=true or d.pack_file!=StarterMarket.PACK or d.mesh_roles!=StarterMarket.ROLES or not d.state_mesh_proxy or allowed.has(StarterMarket.PACK) or approvals.has(StarterMarket.PACK):return false
			allowed[StarterMarket.PACK]={}
			for role in StarterMarket.GEOMETRY:allowed[StarterMarket.PACK][StarterMarket.VISUAL+"_"+role]=true
			definitions[id]={"id":id,"pack_file":StarterMarket.PACK,"mesh_roles":StarterMarket.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_starter_market":true}
			continue
		if Cobbler.has(id):
			if not Cobbler.enabled() or d.get("authored_cobbler_workshop")!=true or d.pack_file!=Cobbler.PACK or d.mesh_roles!=Cobbler.ROLES or not d.state_mesh_proxy or approvals.has(Cobbler.PACK):return false
			var prior_market:Dictionary={}
			for role in StarterMarket.GEOMETRY:prior_market[StarterMarket.VISUAL+"_"+role]=true
			if Cobbler.PACK!=StarterMarket.PACK or allowed.get(Cobbler.PACK,{})!=prior_market:return false
			for role in Cobbler.TRIANGLES:allowed[Cobbler.PACK][Cobbler.VISUAL+"_"+str(role)]=true
			definitions[id]={"id":id,"pack_file":Cobbler.PACK,"mesh_roles":Cobbler.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_cobbler_workshop":true}
			continue
		if d.get("authored_winnowing_yard",false)==true:
			# Exact additional render binding; never rewrite the historical
			# paid exterior catalog. Only these three approved meshes load.
			if id!=Winnowing.ID or not Exteriors.has(id) or d.pack_file!=Winnowing.PACK or d.mesh_roles!=Winnowing.ROLES or not d.state_mesh_proxy or d.get("procedural_exterior",false):return false
			if allowed.has(Winnowing.PACK) or approvals.has(Winnowing.PACK):return false
			allowed[Winnowing.PACK]={}
			for role in Winnowing.GEOMETRY:allowed[Winnowing.PACK][id+"_"+role]=true
			definitions[id]={"id":id,"pack_file":Winnowing.PACK,"mesh_roles":Winnowing.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_winnowing_yard":true}
			continue
		if d.get("authored_material_trade",false)==true:
			if id!=MaterialTrade.ID or not Exteriors.has(id) or d.pack_file!=MaterialTrade.PACK or d.mesh_roles!=MaterialTrade.ROLES or not d.state_mesh_proxy or d.get("procedural_exterior",false):return false
			var proof:Dictionary=approval_records.get(MaterialTrade.PACK,{})
			if proof.get("sha256")!=MaterialTrade.PACK_SHA256 or int(proof.get("bytes",0))!=MaterialTrade.PACK_BYTES:return false
			if not allowed.has(MaterialTrade.PACK):allowed[MaterialTrade.PACK]={}
			for role in MaterialTrade.TRIANGLES:
				var mesh_id:=id+"_"+str(role)
				if allowed[MaterialTrade.PACK].has(mesh_id):return false
				allowed[MaterialTrade.PACK][mesh_id]=true
			definitions[id]={"id":id,"pack_file":MaterialTrade.PACK,"mesh_roles":MaterialTrade.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_material_trade":true}
			continue
		if d.get("authored_notice_board",false)==true:
			if id!=NoticeBoard.ID or not Exteriors.has(id) or d.pack_file!=NoticeBoard.PACK or d.mesh_roles!=NoticeBoard.ROLES or not d.state_mesh_proxy or d.get("procedural_exterior",false):return false
			if allowed.has(NoticeBoard.PACK) or approvals.has(NoticeBoard.PACK):return false
			allowed[NoticeBoard.PACK]={}
			for role in NoticeBoard.TRIANGLES:allowed[NoticeBoard.PACK][id+"_"+role]=true
			definitions[id]={"id":id,"pack_file":NoticeBoard.PACK,"mesh_roles":NoticeBoard.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_notice_board":true}
			continue
		if d.get("authored_root_cellar",false)==true:
			if id!=StorageBuildings.CELLAR or not Exteriors.has(id) or d.pack_file!=StorageBuildings.PACK or d.mesh_roles!=StorageBuildings.CELLAR_ROLES or not d.state_mesh_proxy or d.get("procedural_exterior",false):return false
			# Existing staged/approved pack; add only the original three
			# cellar nodes under the exact immutable pack provenance.
			var proof:Dictionary=approval_records.get(StorageBuildings.PACK,{})
			if proof.get("sha256")!=StorageBuildings.CELLAR_PACK_SHA256 or int(proof.get("bytes",0))!=StorageBuildings.CELLAR_PACK_BYTES:return false
			if not allowed.has(StorageBuildings.PACK):allowed[StorageBuildings.PACK]={}
			for role in StorageBuildings.CELLAR_TRIANGLES:allowed[StorageBuildings.PACK][id+"_"+str(role)]=true
			definitions[id]={"id":id,"pack_file":StorageBuildings.PACK,"mesh_roles":StorageBuildings.CELLAR_ROLES.duplicate(true),"state_mesh_proxy":true,"authored_root_cellar":true}
			continue
		if d.get("authored_timber_raw_tank",false)==true:
			if not RawWaterCatalog.timber_tier() or id!=RawWaterCatalog.TIMBER_ID or not Exteriors.has(id) or d.pack_file!=RawWaterCatalog.TIMBER_PACK or d.mesh_roles!=RawWaterCatalog.TIMBER_ROLES or not d.state_mesh_proxy or d.get("procedural_exterior",false):return false
			if allowed.has(RawWaterCatalog.TIMBER_PACK) or approvals.has(RawWaterCatalog.TIMBER_PACK):return false
			allowed[RawWaterCatalog.TIMBER_PACK]={}
			for role in RawWaterCatalog.TIMBER_TRIANGLES:allowed[RawWaterCatalog.TIMBER_PACK][id+"_"+role]=true
			definitions[id]={"id":id,"pack_file":RawWaterCatalog.TIMBER_PACK,"mesh_roles":RawWaterCatalog.TIMBER_ROLES.duplicate(true),"state_mesh_proxy":true,"authored_timber_raw_tank":true}
			continue
		if d.get("authored_tailor",false)==true:
			if not Tailor.has(id) or not Exteriors.has(id) or d.pack_file!=Tailor.PACK or Tailor.PACK!=StorageBuildings.AUX_AUTHORED_PACK or d.mesh_roles!=Tailor.ROLES or not d.state_mesh_proxy or d.get("procedural_exterior",false):return false
			for role in Tailor.TRIANGLES:aux_supply[id+"_"+role]=true
			definitions[id]={"id":id,"pack_file":Tailor.PACK,"mesh_roles":Tailor.ROLES.duplicate(true),"state_mesh_proxy":true,"authored_tailor":true}
			continue
		if d.get("authored_aux_supply",false)==true:
			if not StorageBuildings.aux_authored(id) or not Exteriors.has(id) or d.pack_file!=StorageBuildings.AUX_AUTHORED_PACK or d.mesh_roles!=StorageBuildings.AUX_AUTHORED_ROLES or not d.state_mesh_proxy or d.get("procedural_exterior",false):return false
			# Historical rows precede the new Starter Market row. Validate now;
			# publish these exact nodes only after its ordinary pack approval.
			for role in StorageBuildings.AUX_AUTHORED_TRIANGLES[id]:aux_supply[id+"_"+role]=true
			definitions[id]={"id":id,"pack_file":StorageBuildings.AUX_AUTHORED_PACK,"mesh_roles":StorageBuildings.AUX_AUTHORED_ROLES.duplicate(true),"state_mesh_proxy":true,"authored_aux_supply":true}
			continue
		if Exteriors.has(id):
			if d.get("procedural_exterior")!=true or d.pack_file!="" or not d.state_mesh_proxy or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]=d.duplicate(true)
			continue
		if Footpath.is_route(id):
			# The one approved gameplay-only terrain surface has no authored pack,
			# and admits only the explicit read-only path-surface protocol.
			if d.get("procedural_path")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_path":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if Plots.is_plot(id):
			if d.get("procedural_plot")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_plot":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if SafetyBuildings.has(id):
			if d.get("procedural_safety")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_safety":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if TrainingBuildings.has(id):
			if d.get("procedural_training")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_training":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if StorageBuildings.has(id):
			if d.get("procedural_storage")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_storage":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if Industry.has(id):
			if d.get("procedural_industry")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_industry":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if ExtraHousing.has(id):
			if d.get("procedural_housing")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_housing":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if CivicVariants.has(id):
			if d.get("procedural_civic_variant")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_civic_variant":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if SpecialStorage.has(id):
			if d.get("procedural_special_storage")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_special_storage":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if HaulCatalog.has(id):
			if d.get("procedural_haul_endpoint")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_haul_endpoint":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if RecipeVariants.has(id) or RawWaterCatalog.has(id):
			var flag:="procedural_recipe_variant" if RecipeVariants.has(id) else "procedural_raw_water_tank"
			if d.get(flag)!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,flag:true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if PortableCatalog.has(id):
			if d.get("procedural_portable_shelter")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_portable_shelter":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if MasonryCatalog.has(id):
			if d.get("procedural_masonry_workshop")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_masonry_workshop":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if SnackCatalog.has(id):
			if d.get("procedural_snack_market")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_snack_market":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if SurfaceCatalog.has(id):
			if d.get("procedural_surface_worksite")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_surface_worksite":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if PracticalSchool.has(id):
			if d.get("procedural_practical_school")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_practical_school":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if HygieneCatalog.has(id):
			if d.get("procedural_hygiene_care")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_hygiene_care":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if Lights.has(id):
			if d.get("procedural_outdoor_light")!=true or d.pack_file!="" or d.state_mesh_proxy!=true or d.mesh_roles!={"complete":"","near":"","far":"","construction":"","damaged":""}:return false
			definitions[id]={"id":id,"procedural_outdoor_light":true,"pack_file":"","mesh_roles":{},"state_mesh_proxy":true}
			continue
		if d.get("procedural_portable_shelter",false) or d.get("procedural_masonry_workshop",false) or d.get("procedural_snack_market",false) or d.get("procedural_surface_worksite",false) or d.get("procedural_practical_school",false) or d.get("procedural_hygiene_care",false) or d.get("procedural_outdoor_light",false) or d.get("procedural_recipe_variant",false) or d.get("procedural_raw_water_tank",false) or d.get("procedural_haul_endpoint",false) or d.get("procedural_special_storage",false) or d.get("procedural_civic_variant",false) or d.get("procedural_path",false) or d.get("procedural_plot",false) or d.get("procedural_safety",false) or d.get("procedural_training",false) or d.get("procedural_storage",false) or d.get("procedural_industry",false) or d.get("procedural_housing",false):return false
		if d.has("archetype_id"):
			var approved:Dictionary=v1_definitions.get(id,{})
			if approved.is_empty() or d.archetype_id!=approved.archetype_id or d.pack_file!=approved.pack_file or d.mesh_roles!=approved.mesh_roles or d.state_mesh_proxy!=bool(approved.get("state_mesh_proxy",false)):return false
		elif v1_definitions.has(id):return false
		# The authoritative catalog retains historical inherited art references
		# for backward-compatible saves; only this renderer selects bespoke art.
		if not approvals.has(str(d.pack_file)):return false
		var pack:String=Campus.visual_pack(id,str(d.pack_file))
		if not approvals.has(pack) or d.mesh_roles.size()!=5:return false
		if not allowed.has(pack):allowed[pack]={}
		var roles:Dictionary={}
		for k in ["complete","near","far","construction","damaged"]:
			if not d.mesh_roles.get(k) is String:return false
			var role:String=d.mesh_roles[k]
			var mesh_name:=Campus.visual_id(id)+"_"+role
			if not approvals[pack].has(mesh_name):return false
			roles[k]=role;allowed[pack][mesh_name]=true
		definitions[id]={"id":id,"pack_file":pack,"mesh_roles":roles,"state_mesh_proxy":d.state_mesh_proxy}
	if not aux_supply.is_empty():
		var supply_pack:=StorageBuildings.AUX_AUTHORED_PACK
		if supply_pack!=StarterMarket.PACK or not allowed.has(supply_pack) or not definitions.has(StarterMarket.ID) or approvals.has(supply_pack):return false
		for mesh_id in aux_supply:
			if allowed[supply_pack].has(mesh_id):return false
			allowed[supply_pack][mesh_id]=true
	# Preserve every prior base manifest role. Extra original visual
	# identities use only existing verified packs and the local source's
	# exact canonical footprint declaration. Failed rows cannot invalidate
	# other authored models in the same pack.
	for id in overlays:
		var spec:Dictionary=AuthoredOverlays.rows()[id]
		var pack:String=spec.pack
		if not definitions.has(id) or not str(definitions[id].get("pack_file","")).is_empty() or not AuthoredOverlays.verify_pack(spec,approval_records.get(pack,{})):return false
		if not allowed.has(pack):allowed[pack]={}
		if not _overlay_optional.has(pack):_overlay_optional[pack]={}
		if not _overlay_rows.has(pack):_overlay_rows[pack]={}
		for role in spec.roles:
			var name:=id+"_"+str(role)
			if not allowed[pack].has(name):_overlay_optional[pack][name]=true
			allowed[pack][name]=true
		_overlay_rows[pack][id]=spec
		definitions[id]={"id":id,"pack_file":pack,"mesh_roles":AuthoredOverlays.role_map(spec),"state_mesh_proxy":not spec.roles.has("damaged"),"authored_overlay":true}
	# These are interior-to-enclosure standalone source shelter surfaces.
	# Their enclosing paid plot never inherits the fixed source footprint.
	for id in shelter_overlays:
		var pack:=OriginalShelters.PACK
		var spec:Dictionary=OriginalShelters.ROWS[id]
		if not definitions.has(id) or not str(definitions[id].get("pack_file","")).is_empty():return false
		if not allowed.has(pack):allowed[pack]={}
		if not _overlay_optional.has(pack):_overlay_optional[pack]={}
		if not _overlay_rows.has(pack):_overlay_rows[pack]={}
		for role in spec.roles:
			var name:=id+"_"+str(role)
			if allowed[pack].has(name):return false
			allowed[pack][name]=true;_overlay_optional[pack][name]=true
		_overlay_rows[pack][id]=spec
		definitions[id]["authored_shelter"]=true
	_source=source;_world_seed=seed;_visual_defs=definitions;_allowed=allowed
	return true

func _valid_number(v)->bool:
	return (v is int or v is float) and is_finite(float(v))

func _validated_rows(raw,limit:int,max_distance_m:float)->Dictionary:
	if not raw is Dictionary or raw.get("ok")!=true or raw.get("version")!=API_VERSION or raw.get("world_seed")!=_world_seed or not raw.get("rows") is Array or raw.rows.size()>limit:return {"ok":false}
	var pending:Variant=raw.get("pending_routes",0)
	if not _valid_number(pending) or float(pending)!=floorf(float(pending)) or pending<0 or pending+raw.rows.size()>limit or (pending>0 and not _visual_defs.has(Footpath.ROAD_ID) and not _visual_defs.has(Plots.PASTURE)):return {"ok":false}
	var seen:Dictionary={}
	var rows:Array=[]
	for r in raw.rows:
		if not r is Dictionary or not r.get("id") is String or not r.get("definition_id") is String or not r.get("status") is String:return {"ok":false}
		var id:String=r.id
		# Current and future stable opaque construction identifiers are safe as
		# Godot node names; no paths or control characters are accepted.
		if id.is_empty() or id.length()>96 or seen.has(id):return {"ok":false}
		for c in id:
			if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-":return {"ok":false}
		if not _visual_defs.has(r.definition_id) or r.status not in ["planned","building","complete","repairing"]:return {"ok":false}
		if not _valid_number(r.get("condition")) or float(r.condition)!=floorf(float(r.condition)) or int(r.condition)<0 or int(r.condition)>10000:return {"ok":false}
		if not _valid_number(r.get("distance_m")) or float(r.distance_m)<0 or float(r.distance_m)>max_distance_m:return {"ok":false}
		if not r.get("position") is Array or r.position.size()!=3:return {"ok":false}
		var orientation:Variant=r.get("orientation_deg",0)
		if not _valid_number(orientation) or float(orientation)<0 or float(orientation)>270 or float(orientation)!=floorf(float(orientation)) or int(orientation) not in [0,90,180,270]:return {"ok":false}
		var pos:Array=[]
		for scalar in r.position:
			if not _valid_number(scalar) or absf(float(scalar))>10000000.0:return {"ok":false}
			pos.append(float(scalar))
		seen[id]=true
		var row:={"id":id,"definition_id":r.definition_id,"status":r.status,"condition":int(r.condition),"distance_m":float(r.distance_m),"position":pos,"orientation_deg":int(orientation)}
		if Footpath.is_route(str(r.definition_id)):
			if not Footpath.valid_surface(r.get("path_surface"),str(r.definition_id)):return {"ok":false}
			row["path_surface"]=r.path_surface.duplicate(true)
		elif r.has("path_surface"):return {"ok":false}
		var alias_plot:bool=FieldAliases.has(str(r.definition_id)) and r.has("plot_width")
		var plot_model:=FieldAliases.render_plot(str(r.definition_id)) if alias_plot else str(r.definition_id)
		var pen_alias:bool=Plots.PenAliases.has(str(r.definition_id)) and r.has("plot_width")
		if Plots.is_plot(str(r.definition_id)) or alias_plot or pen_alias:
			if alias_plot:
				var dimensions:=FieldAliases.dimensions(str(r.definition_id))
				if r.get("plot_width")!=dimensions.x or r.get("plot_depth")!=dimensions.y:return {"ok":false}
			if pen_alias:
				if not Plots.valid_livestock_size(r.get("plot_width"),r.get("plot_depth"),plot_model):return {"ok":false}
			elif not Plots.valid_size(r.get("plot_width"),r.get("plot_depth"),plot_model):return {"ok":false}
			row["plot_width"]=int(r.plot_width);row["plot_depth"]=int(r.plot_depth)
			if not Plots.valid_surface(r.get("plot_surface"),row.plot_width,row.plot_depth):return {"ok":false}
			row["plot_surface"]=r.plot_surface.duplicate(true)
			if r.has("crop_visual"):
				if not Plots.is_farm(plot_model) or not CropVisuals.valid_state(r.crop_visual):return {"ok":false}
				if alias_plot and not r.crop_visual.is_empty() and str(r.crop_visual.crop) not in FieldAliases.crops(str(r.definition_id)):return {"ok":false}
				row["crop_visual"]=r.crop_visual.duplicate(true)
		elif r.has("crop_visual") or r.has("plot_width") or r.has("plot_depth") or r.has("plot_surface"):return {"ok":false}
		if r.has("storage_groups"):
			if (not Plots.is_storage_yard(str(r.definition_id)) and not SpecialStorage.is_open_stockpile(str(r.definition_id))) or r.status not in ["complete","repairing"] or not SupplyPiles.valid(r.storage_groups):return {"ok":false}
			row["storage_groups"]=r.storage_groups.duplicate(true)
		if r.has("portable_phase"):
			if not PortableCatalog.has(str(r.definition_id)) or r.status!="complete" or not _valid_number(r.portable_phase) or float(r.portable_phase)!=floorf(float(r.portable_phase)) or int(r.portable_phase) not in [0,1,2]:return {"ok":false}
			row["portable_phase"]=int(r.portable_phase)
		if r.has("lamp_funded"):
			if (not Lights.has(str(r.definition_id)) and not SolarLight.has(str(r.definition_id)) and not OilExtras.has(str(r.definition_id))) or not r.lamp_funded is bool:return {"ok":false}
			row["lamp_funded"]=r.lamp_funded
		if r.has("labor_progress_bp"):
			var progress:Variant=r.labor_progress_bp
			if r.status not in ["planned","building"] or not _valid_number(progress) or float(progress)!=floorf(float(progress)) or progress<0 or progress>10000:return {"ok":false}
			row["labor_progress_bp"]=int(progress)
		if r.has("material_progress_bp") or r.has("stage_action"):
			if r.status not in ["planned","building"] or r.get("stage_action") not in ["collect","build"]:return {"ok":false}
			var material_bp:Variant=r.get("material_progress_bp",0)
			if not _valid_number(material_bp) or float(material_bp)!=floorf(float(material_bp)) or material_bp<0 or material_bp>10000:return {"ok":false}
			row["stage_action"]=r.stage_action
			row["material_progress_bp"]=int(material_bp)
		rows.append(row)
	rows.sort_custom(func(a,b):return a.distance_m<b.distance_m if a.distance_m!=b.distance_m else str(a.id)<str(b.id))
	return {"ok":true,"rows":rows,"pending_routes":int(pending)}

func clear_view()->void:
	# Godot does not expose request cancellation. Keep ownership of the one
	# active user ticket until it can be consumed, even when the view vanishes.
	if not _active_pack.is_empty():_discard_active=true
	for n in _visible_nodes.values():
		if is_instance_valid(n):n.queue_free()
	_visible_nodes.clear();_batched.clear()
	_batch_dirty=true;_batch_guard_signature=[];_batch_sync_skipped=false
	if is_instance_valid(_batcher):_batcher.clear_view()
	_last.clear();_last_state.clear();_status_badges.clear();_scaffolds.clear();_cache.clear();_lru.clear();_load_queue.clear();_failed.clear()

func _collect(n:Node,found:Dictionary,allowed:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		var name_str:=str(n.name)
		if not allowed.has(name_str):
			var repaired:=name_str.replace("_","-")
			for k in allowed:
				if repaired==str(k).replace("_","-"):name_str=str(k);break
		if allowed.has(name_str):found[name_str]=n.mesh
	for child in n.get_children():_collect(child,found,allowed)

func _queue(pack:String)->void:
	if _allowed.has(pack) and not _cache.has(pack) and not _failed.has(pack) and pack not in _load_queue:_load_queue.append(pack)

func _touch(pack:String)->void:
	_lru.erase(pack);_lru.append(pack)

func _pending_count()->int:
	return _load_queue.size()+(1 if not _active_pack.is_empty() and _discard_active else 0)

func _process(_dt:float)->void:
	# One owned request at a time. Clears/rebinds discard results without
	# blocking the main thread or letting an abandoned load retain resources.
	if _active_pack.is_empty():
		if _load_queue.is_empty():return
		var f:=_load_queue[0]
		var path:=PACK_DIR+f
		if not ResourceLoader.exists(path):
			_failed[f]="asset_missing";_load_queue.pop_front();return
		if ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:
			_failed[f]="load_request_failed";_load_queue.pop_front();return
		_active_pack=f;_discard_active=false
		return
	var f:=_active_pack
	var path:=PACK_DIR+f
	var status:=ResourceLoader.load_threaded_get_status(path)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	var discarded:=_discard_active
	_active_pack="";_discard_active=false
	if not discarded and not _load_queue.is_empty() and _load_queue[0]==f:
		_load_queue.pop_front()
	# Every accepted request has exactly one get, including a failed request,
	# which releases its user token. INVALID_RESOURCE means no token remains.
	var pack:PackedScene=null
	if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		pack=ResourceLoader.load_threaded_get(path) as PackedScene
	if discarded:return
	if status!=ResourceLoader.THREAD_LOAD_LOADED:_failed[f]="load_failed";return
	if pack==null:_failed[f]="invalid_scene";return
	var node:=pack.instantiate();var found:Dictionary={}
	_collect(node,found,_allowed[f]);node.free()
	for required in _allowed[f]:
		if not found.has(required) and not _overlay_optional.get(f,{}).has(required):
			_failed[f]="missing_verified_mesh_roles"
			return
	for id in _overlay_rows.get(f,{}):
		var spec:Dictionary=_overlay_rows[f][id]
		for role in spec.roles:
			if not AuthoredOverlays.valid_mesh(spec,str(role),found.get(str(id)+"_"+str(role))):
				_overlay_rejected[id]=true
				break
	while _lru.size()>=MAX_CACHED_PACKS:
		_cache.erase(_lru.pop_front())
	_cache[f]=found;_touch(f)

func _exit_tree()->void:
	_unbind_campus_activity()
	# The node can no longer poll. Drain exactly the currently owned ticket
	# once; this is the only teardown path that may wait for disk IO.
	if not _active_pack.is_empty():
		var path:=PACK_DIR+_active_pack
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	_active_pack="";_discard_active=false;_load_queue.clear()

func _role(row:Dictionary,d:Dictionary,distance:float)->String:
	var stage:=str(row.status)
	if stage in ["planned","building"]:return str(d.mesh_roles.construction)
	if float(row.condition)<3000:return str(d.mesh_roles.damaged)
	if distance<near_distance_m:return str(d.mesh_roles.near)
	if distance<medium_distance_m:return str(d.mesh_roles.complete)
	return str(d.mesh_roles.far)

func _view_state(row:Dictionary,d:Dictionary)->String:
	if row.status=="planned":return "blueprint_proxy"
	if row.status=="building":return "construction_proxy"
	if bool(d.get("state_mesh_proxy",false)):
		if int(row.condition)<3000:return "damage_proxy"
	return "authored"

func _apply_state(node:MeshInstance3D,state:String)->void:
	if state=="blueprint_proxy":
		if _proxy_ghost==null:
			_proxy_ghost=StandardMaterial3D.new()
			_proxy_ghost.albedo_color=Color(0.96,0.98,0.94,0.40)
			_proxy_ghost.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			_proxy_ghost.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			_proxy_ghost.cull_mode=BaseMaterial3D.CULL_BACK
		node.material_override=_proxy_ghost
	elif state=="construction_proxy":
		# The owner's construction-role frame stays physically the same mesh.
		# For a proxy-only model, a brighter ivory architectural shell clearly
		# differs from the final authored color without modifying the source.
		if _proxy_construction==null:
			_proxy_construction=StandardMaterial3D.new()
			_proxy_construction.albedo_color=Color(0.98,0.99,0.97,0.75)
			_proxy_construction.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			_proxy_construction.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			_proxy_construction.cull_mode=BaseMaterial3D.CULL_BACK
		node.material_override=_proxy_construction
	elif state=="damage_proxy":
		if _proxy_damage==null:
			_proxy_damage=StandardMaterial3D.new()
			_proxy_damage.vertex_color_use_as_albedo=true
			_proxy_damage.albedo_color=Color(0.65,0.56,0.48)
			_proxy_damage.roughness=1.0
		node.material_override=_proxy_damage
	else:node.material_override=null

func _badge_text(row:Dictionary)->String:
	match row.status:
		"planned":return "Planned"
		"building":return "Building %d%%"%floori(float(row.labor_progress_bp)/100.0) if row.has("labor_progress_bp") else "Building"
		"repairing":return "Repairing · %d%% condition"%floori(float(row.condition)/100.0)
	if int(row.condition)<3000:return "Damaged · %d%% condition"%floori(float(row.condition)/100.0)
	return ""

func _badge_progress(row:Dictionary)->Dictionary:
	if row.status in ["planned","building"]:
		var phase:=str(row.get("stage_action","collect" if row.status=="planned" else "build"))
		var bp:=int(row.get("material_progress_bp",0)) if phase=="collect" else int(row.get("labor_progress_bp",0))
		return {"phase":phase,"progress_bp":bp}
	if row.status=="repairing":return {"phase":"repair","progress_bp":int(row.condition)}
	if int(row.condition)<3000:return {"phase":"damage","progress_bp":int(row.condition)}
	return {}

func _show_scaffold(key:String,node:MeshInstance3D)->void:
	var source_id:=node.mesh.get_instance_id() if node.mesh!=null else 0
	if _scaffolds.has(key):
		var prior:Dictionary=_scaffolds[key]
		if int(prior.source)==source_id:return
		_remove_scaffold(key)
	# Avoid retrying an over-budget or unsupported source every update.
	var lines:=Outline.mesh(node.mesh)
	_scaffolds[key]={"source":source_id,"node":null}
	if lines==null:return
	if _scaffold_material==null:
		_scaffold_material=StandardMaterial3D.new()
		_scaffold_material.albedo_color=Color(1.0,1.0,.96)
		_scaffold_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_scaffold_material.no_depth_test=false
	var scaffold:=MeshInstance3D.new();scaffold.name="ArchitecturalOutline"
	scaffold.mesh=lines;scaffold.material_override=_scaffold_material
	scaffold.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lift just above source edges to avoid z-fighting at grazing camera angle.
	scaffold.position.y=.006
	node.add_child(scaffold);_scaffolds[key].node=scaffold

func _remove_scaffold(key:String)->void:
	if not _scaffolds.has(key):return
	var scaffold=_scaffolds[key].node
	if is_instance_valid(scaffold):scaffold.hide();scaffold.queue_free()
	_scaffolds.erase(key)

func _update_status_badges(rows:Array)->void:
	# Fixed physical dimensions and screen-space packing prevent old huge
	# floating labels and clutter when many sites are close together.
	var viewport:=get_viewport()
	var camera:=viewport.get_camera_3d() if viewport!=null else null
	var screen:Rect2=viewport.get_visible_rect() if viewport!=null else Rect2()
	var pixel_size:=.0011
	if camera!=null:
		var span:float=screen.size.y if camera.keep_aspect==Camera3D.KEEP_HEIGHT else screen.size.x
		if span>0.0:
			var unit:float=2.0*tan(deg_to_rad(camera.fov)*.5) if camera.projection==Camera3D.PROJECTION_PERSPECTIVE else camera.size
			pixel_size=STATUS_BADGE_SCREEN_WIDTH*unit/(span*float(StatusIcons.WIDTH))
	var kept:Dictionary={}
	var used:Array[Rect2]=[]
	var wire_kept:Dictionary={}
	for row in rows:
		if kept.size()>=MAX_STATUS_BADGES or row.distance_m>STATUS_BADGE_DISTANCE_M:break
		var key:String=row.id
		if not _visible_nodes.has(key):continue
		var info:=_badge_progress(row)
		if info.is_empty():continue
		var node:MeshInstance3D=_visible_nodes[key]
		var box:=node.get_aabb()
		var position:=Vector3(box.get_center().x,box.end.y+.8,box.get_center().z)
		if camera!=null:
			var global_pos:=node.to_global(position)
			if camera.is_position_behind(global_pos):continue
			var pixel:=camera.unproject_position(global_pos)
			var size:=Vector2(STATUS_BADGE_SCREEN_WIDTH,STATUS_BADGE_SCREEN_HEIGHT)
			var occupied:=Rect2(pixel-size*.5,size).grow(STATUS_BADGE_SCREEN_PADDING*.5)
			if not screen.encloses(occupied) or used.any(func(other):return other.intersects(occupied)):continue
			used.append(occupied)
		var badge:Sprite3D
		if _status_badges.has(key) and is_instance_valid(_status_badges[key]):badge=_status_badges[key]
		else:
			badge=Sprite3D.new();badge.name="WorkStatus";badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			badge.fixed_size=true;badge.no_depth_test=false;badge.shaded=false
			badge.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
			badge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(badge);_status_badges[key]=badge
		if badge.get_meta("phase","")!=info.phase or int(badge.get_meta("progress_bp",-1))!=info.progress_bp:
			badge.texture=_status_icons.texture(info.phase,info.progress_bp)
			badge.set_meta("phase",info.phase)
			badge.set_meta("progress_bp",info.progress_bp)
		badge.set_meta("diagnostic_text",_badge_text(row))
		badge.position=position
		badge.pixel_size=pixel_size
		badge.visible=badge.texture!=null
		kept[key]=true
		if row.status in ["planned","building"]:
			_show_scaffold(key,node)
			wire_kept[key]=true
	for key in _scaffolds.keys():
		if not wire_kept.has(key):_remove_scaffold(key)
	for key in _status_badges.keys():
		if not kept.has(key):
			if is_instance_valid(_status_badges[key]):_status_badges[key].hide();_status_badges[key].queue_free()
			_status_badges.erase(key)

func _remove_yard_piles(node:MeshInstance3D)->void:
	var piles:=node.get_node_or_null("StarterSupplyPiles") as MeshInstance3D
	if piles!=null:piles.hide();node.remove_child(piles);piles.queue_free()

func _refresh_yard_piles(node:MeshInstance3D,row:Dictionary)->void:
	var groups:Array=row.get("storage_groups",[])
	var is_yard:=Plots.is_storage_yard(str(row.definition_id))
	var is_shelter:=SpecialStorage.is_open_stockpile(str(row.definition_id))
	if groups.is_empty() or row.status not in ["complete","repairing"] or (not is_yard and not is_shelter) or row.distance_m>STATUS_BADGE_DISTANCE_M or _yard_sites_left<=0 or _yard_pallets_left<groups.size():
		_remove_yard_piles(node);return
	var width:float=float(row.get("plot_width",0));var depth:float=float(row.get("plot_depth",0))
	var heights:Array=row.get("plot_surface",[]);var floor_y:=.055
	if is_shelter:
		var dims:=SpecialStorage.open_stockpile_dimensions(str(row.definition_id))
		width=dims.x*.64;depth=dims.z*.60;heights=[];floor_y=dims.y*.045+.008
	var pallet_limit:=mini(SupplyPiles.MAX_PALLETS,_yard_pallets_left)
	var projection_key:Array=[width,depth,heights,floor_y,pallet_limit]
	var piles:=node.get_node_or_null("StarterSupplyPiles") as MeshInstance3D
	if piles!=null and not piles.is_queued_for_deletion() and piles.get_meta("groups",[])==groups and piles.get_meta("projection_key",[])==projection_key:
		var cached:Array=piles.get_meta("pallet_layout",[])
		if not cached.is_empty():
			_yard_pallets_left-=cached.size();_yard_sites_left-=1
			return
	var layout:=SupplyPiles.layout(groups,pallet_limit)
	if layout.is_empty():_remove_yard_piles(node);return
	_yard_pallets_left-=layout.size();_yard_sites_left-=1
	# Same rounded capacity tier and footprint keep the exact mesh resource.
	# Exact held groups and visual pallet amounts are metadata, never a ledger.
	var signature:Array=[width,depth,heights,floor_y]
	for pallet in layout:signature.append([pallet.resource,pallet.index,pallet.stage])
	if piles!=null and not piles.is_queued_for_deletion() and piles.get_meta("visual_signature",[])==signature:
		piles.set_meta("projection_key",projection_key)
		if piles.get_meta("groups",[])!=groups:piles.set_meta("groups",groups.duplicate(true));piles.set_meta("pallet_layout",layout)
		return
	if piles!=null and piles.is_queued_for_deletion():piles=null
	var mesh:=SupplyPiles.mesh_for_layout(layout,width,depth,heights,floor_y)
	if mesh==null:_remove_yard_piles(node);return
	if piles==null:
		piles=MeshInstance3D.new();piles.name="StarterSupplyPiles"
		piles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(piles)
	piles.mesh=mesh;piles.set_meta("projection_key",projection_key);piles.set_meta("visual_signature",signature);piles.set_meta("groups",groups.duplicate(true));piles.set_meta("pallet_layout",layout);piles.show()

func _render_footpath(row:Dictionary,pos:Vector3,yaw:float,state:String)->bool:
	var key:=str(row.id)
	var node:MeshInstance3D
	if _visible_nodes.has(key):node=_visible_nodes[key]
	else:
		node=MeshInstance3D.new();node.name=key;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node);_visible_nodes[key]=node
	# Compare exact bounded sample arrays, not a collision-prone hash; rebasing
	# changes node position but does not demand a replacement surface.
	if node.mesh==null or node.get_meta("route_definition_id","")!=row.definition_id or node.get_meta("path_surface",[])!=row.path_surface:
		var mesh:=Footpath.mesh_from_samples(row.path_surface,str(row.definition_id))
		if mesh==null:return false
		node.mesh=mesh;node.set_meta("path_surface",row.path_surface.duplicate(true));node.set_meta("route_definition_id",row.definition_id)
		node.material_override=null
		_apply_state(node,state)
	elif str(_last_state.get(key,""))!=state:_apply_state(node,state)
	node.position=pos;node.rotation.y=yaw
	_last[key]=str(row.definition_id)+"_surface";_last_state[key]=state
	return true

## Completed authored shells have no individual animation/physics/labels.
## Keep work/damage proxies, roads and campus beacons individual. Batched
## picking uses copied asset bounds and transforms, not hidden MeshInstances.
func _eligible_for_batch(row:Dictionary,d:Dictionary,state:String)->bool:
	return batch_static and row.status=="complete" and row.condition>=3000 and state=="authored" and not Campus.is_campus(d.id) and not Footpath.is_route(d.id)

func _drop_individual(key:String)->void:
	if _visible_nodes.has(key):
		_visible_nodes[key].hide()
		_visible_nodes[key].queue_free()
		_visible_nodes.erase(key)
	if _status_badges.has(key):_status_badges.erase(key)
	_remove_scaffold(key)

func _store_batch(key:String,mesh:Mesh,asset_id:String,pack:String,definition_id:String,pos:Vector3,yaw:float,state:String)->void:
	var old:Dictionary=_batched.get(key,{})
	# Compare exact resource identity and value transforms; a camera
	# rebase, LOD/material change or replacement mesh always dirties it.
	if not old.is_empty() and not _visible_nodes.has(key) and old.mesh==mesh and old.pack==pack and old.asset_id==asset_id and old.definition_id==definition_id and old.pos==pos and old.yaw==yaw and _last_state.get(key)==state:return
	_drop_individual(key)
	_batched[key]={"mesh":mesh,"pack":pack,"asset_id":asset_id,"definition_id":definition_id,"pos":pos,"yaw":yaw}
	_last[key]=asset_id;_last_state[key]=state
	_batch_dirty=true

func _individual(key:String,mesh:Mesh,definition_id:String,pos:Vector3,yaw:float,state:String,row:Dictionary)->void:
	if _batched.erase(key):_batch_dirty=true
	var instance:MeshInstance3D
	var created:=not _visible_nodes.has(key)
	if not created:instance=_visible_nodes[key]
	else:
		instance=MeshInstance3D.new();instance.name=key;add_child(instance);_visible_nodes[key]=instance
	var mesh_changed:=instance.mesh!=mesh
	if mesh_changed:instance.mesh=mesh
	if Campus.is_campus(definition_id):
		var beacon=instance.get_node_or_null("CampusBeacon")
		if beacon==null:
			beacon=Beacon.new();beacon.name="CampusBeacon";instance.add_child(beacon);beacon.build(definition_id,[])
		var beacon_height:=mesh.get_aabb().end.y
		if beacon.position.y!=beacon_height:beacon.position.y=beacon_height
		var active:bool=row.status=="complete" and row.condition>=3000
		if beacon.visible!=active:beacon.visible=active
	if instance.position!=pos:instance.position=pos
	# Engine Euler normalization can make equivalent cardinal angles
	# differ numerically. Updating in that case is safe and preserves
	# exact legacy provider behavior even when an ID changes render role.
	if created or instance.rotation.y!=yaw:instance.rotation.y=yaw
	if created or mesh_changed or _last_state.get(key)!=state:_apply_state(instance,state)
	_last_state[key]=state

func _sync_batches()->void:
	_batch_sync_skipped=false
	if _batched.is_empty():
		if is_instance_valid(_batcher) and (_batch_dirty or int(_batcher.metrics().instances)>0):_batcher.clear_view()
		_batch_dirty=false;_batch_guard_signature=[]
		return
	if not is_instance_valid(_batcher):
		_batcher=BucketRenderer.new();_batcher.name="StaticBuildingSectors";add_child(_batcher)
		_batch_dirty=true
	var guard:Array=[_batcher.instance_limit,_batcher.group_limit,_batcher.triangle_limit]
	# The bucket renderer already avoids unchanged GPU uploads. Avoid
	# rebuilding its per-refresh input rows/group maps/sorted transforms
	# entirely when the exact bounded set and current guards are unchanged.
	if not _batch_dirty and _batch_guard_signature==guard and int(_batcher.metrics().instances)==_batched.size():
		_batch_sync_skipped=true;_batch_skips+=1;return
	var rows:Array=[]
	for key in _batched:
		var r:Dictionary=_batched[key]
		rows.append({"id":key,"pack":r.pack,"mesh_node":r.asset_id,"mesh":r.mesh,"transform":Transform3D(Basis(Vector3.UP,r.yaw),r.pos)})
	_batch_submissions+=1
	if _batcher.set_instances(rows):
		_batch_dirty=false;_batch_guard_signature=guard;return
	# A guard never makes an existing building disappear. Restore the small
	# individually-rendered legacy view, and release any rejected GPU groups.
	_batcher.clear_view()
	for key in _batched.keys():
		var r:Dictionary=_batched[key]
		_individual(key,r.mesh,r.definition_id,r.pos,r.yaw,"authored",{"status":"complete","condition":10000})
	_batch_dirty=false;_batch_guard_signature=[]

func batch_metrics()->Dictionary:
	if not is_instance_valid(_batcher):
		return {"instances":0,"buckets":0,"active_triangles":0,"surface_submissions":0,"updated_buckets":0}
	var metrics:Dictionary=_batcher.metrics()
	if _batch_sync_skipped:metrics["updated_buckets"]=0
	return metrics

## Actual presentation work counters (diagnostic only, not a save field).
func batch_refresh_diagnostics()->Dictionary:
	return {"submissions":_batch_submissions,"unchanged_skips":_batch_skips}

func _shelter_mesh(id:String,role:String)->Mesh:
	if not _visual_defs.get(id,{}).get("authored_shelter",false) or _overlay_rejected.has(id):return null
	var pack:=OriginalShelters.PACK
	if not _cache.has(pack):_queue(pack);return null
	_touch(pack)
	return _cache[pack].get(id+"_"+role)

## Dynamic footprint preview uses the exact same composed asset as completion.
## No generic central substitute is claimed while source is unavailable.
func plot_preview_mesh(id:String,w:int,d:int)->Mesh:
	if not _visual_defs.get(id,{}).get("authored_shelter",false):return Plots.mesh(id,w,d)
	var source_mesh:=_shelter_mesh(id,"R0")
	if source_mesh==null:return null
	return Plots.mesh(id,w,d,[],source_mesh,true)

func refresh(lat:float,lon:float,max_distance_m:float=420.0)->Dictionary:
	if _source==null or not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI or not is_finite(max_distance_m):return {"ok":false}
	max_distance_m=clampf(max_distance_m,1,2000)
	var limit:=clampi(max_visible,0,MAX_VISIBLE)
	var result:=_validated_rows(_source.render_snapshot(lat,lon,max_distance_m,limit),limit,max_distance_m)
	if not result.ok:
		clear_view()
		return {"ok":false,"reason":"invalid_building_view_snapshot"}
	var wanted:Dictionary={}
	var unresolved:=int(result.pending_routes)
	_yard_pallets_left=MAX_VISIBLE_PALLETS;_yard_sites_left=MAX_VISIBLE_PALLET_YARDS
	for row in result.rows:
		# Packed shelter has no erected exterior; pending work keeps its real ownership.
		if int(row.get("portable_phase",-1)) in [1,2]:continue
		var d:Dictionary=_visual_defs[row.definition_id]
		var key:=str(row.id)
		var state:=_view_state(row,d)
		wanted[key]=true
		var pos:=Vector3(float(row.position[0]),float(row.position[1]),float(row.position[2]))
		if Grain.has(str(d.id)):pos.y-=Grain.SOURCE_MIN_Y
		if WoodTool.has(str(d.id)):pos.y-=WoodTool.SOURCE_MIN_Y
		if Segmented.has(str(d.id)):pos.y-=Segmented.SOURCE_MIN_Y
		var yaw:float=-deg_to_rad(float(row.orientation_deg))
		if Lights.has(str(row.definition_id)) or SolarLight.has(str(row.definition_id)) or OilExtras.has(str(row.definition_id)):
			var lit:bool=_lighting_night and bool(row.get("lamp_funded",false)) and row.status=="complete"
			var near:bool=float(row.distance_m)<near_distance_m
			var mesh:=SolarLight.mesh(lit,near) if SolarLight.has(str(row.definition_id)) else OilExtras.mesh(str(row.definition_id),lit,near) if OilExtras.has(str(row.definition_id)) else Lights.mesh(str(row.definition_id),lit,near)
			if mesh==null:unresolved+=1;continue
			if SolarLight.has(str(row.definition_id)):pos.y-=0.009
			var asset_id:=str(row.definition_id)+("_lit" if lit else "_off")+("_near" if near else "_far")
			if _eligible_for_batch(row,d,state):_store_batch(key,mesh,asset_id,"procedural_outdoor_light",str(d.id),pos,yaw,state)
			else:_individual(key,mesh,str(d.id),pos,yaw,state,row);_last[key]=asset_id
			continue
		if Plots.is_plot(str(row.definition_id)) or ((FieldAliases.has(str(row.definition_id)) or Plots.PenAliases.has(str(row.definition_id))) and row.has("plot_width")):
			var signature:=[row.definition_id,row.plot_width,row.plot_depth,row.plot_surface,row.get("crop_visual",{})]
			var mesh:Mesh=null
			var authored:bool=d.get("authored_shelter",false)
			var source_mesh:Mesh=null
			var shelter_role:=""
			if authored:
				shelter_role="R0" if float(row.distance_m)<near_distance_m else "R1" if float(row.distance_m)<medium_distance_m else "R2"
				# Keep the already-composed exact mesh after ordinary LRU eviction.
				# A changed role or terrain signature must load the approved source.
				var complete_signature:=signature+[shelter_role]
				if _visible_nodes.has(key) and _visible_nodes[key].get_meta("plot_signature",[])==complete_signature and not _overlay_rejected.has(str(row.definition_id)):
					signature=complete_signature
					mesh=_visible_nodes[key].mesh
				else:
					source_mesh=_shelter_mesh(str(row.definition_id),shelter_role)
					if source_mesh==null:
						unresolved+=1
						signature.append("source_pending")
					else:signature=complete_signature
			if mesh==null and _visible_nodes.has(key) and _visible_nodes[key].get_meta("plot_signature",[])==signature:mesh=_visible_nodes[key].mesh
			if mesh==null:
				var plot_model:=FieldAliases.render_plot(str(row.definition_id)) if FieldAliases.has(str(row.definition_id)) else str(row.definition_id)
				var base:=Plots.mesh(plot_model,row.plot_width,row.plot_depth,row.plot_surface,source_mesh,authored)
				mesh=CropVisuals.decorate(base,row.plot_width,row.plot_depth,row.plot_surface,row.get("crop_visual",{})) if base!=null else null
			if mesh==null:unresolved+=1;continue
			_individual(key,mesh,row.definition_id,pos,yaw,state,row)
			_visible_nodes[key].set_meta("plot_signature",signature);_visible_nodes[key].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if Plots.is_storage_yard(str(row.definition_id)):_refresh_yard_piles(_visible_nodes[key],row)
			_last[key]=str(row.definition_id)+"_plot"+("_"+str(signature.back()) if authored else "");_last_state[key]=state
			continue
		if not d.get("authored_overlay",false) and ((Exteriors.has(str(row.definition_id)) and not d.get("authored_winnowing_yard",false) and not d.get("authored_root_cellar",false) and not d.get("authored_notice_board",false) and not d.get("authored_material_trade",false) and not d.get("authored_timber_raw_tank",false) and not d.get("authored_aux_supply",false) and not d.get("authored_tailor",false)) or SafetyBuildings.has(str(row.definition_id)) or TrainingBuildings.has(str(row.definition_id)) or StorageBuildings.has(str(row.definition_id)) or Industry.has(str(row.definition_id)) or ExtraHousing.has(str(row.definition_id)) or CivicVariants.has(str(row.definition_id)) or SpecialStorage.has(str(row.definition_id)) or HaulCatalog.has(str(row.definition_id)) or RecipeVariants.has(str(row.definition_id)) or RawWaterCatalog.has(str(row.definition_id)) or HygieneCatalog.has(str(row.definition_id)) or PracticalSchool.has(str(row.definition_id)) or SurfaceCatalog.has(str(row.definition_id)) or SnackCatalog.has(str(row.definition_id)) or MasonryCatalog.has(str(row.definition_id)) or PortableCatalog.has(str(row.definition_id))):
			var mesh:=ExteriorArt.mesh(str(row.definition_id)) if Exteriors.has(str(row.definition_id)) else SafetyBuildings.mesh(str(row.definition_id)) if SafetyBuildings.has(str(row.definition_id)) else TrainingBuildings.mesh(str(row.definition_id)) if TrainingBuildings.has(str(row.definition_id)) else StorageBuildings.mesh(str(row.definition_id)) if StorageBuildings.has(str(row.definition_id)) else Industry.mesh(str(row.definition_id)) if Industry.has(str(row.definition_id)) else ExtraHousing.mesh(str(row.definition_id)) if ExtraHousing.has(str(row.definition_id)) else CivicVariants.mesh(str(row.definition_id)) if CivicVariants.has(str(row.definition_id)) else SpecialStorage.mesh(str(row.definition_id)) if SpecialStorage.has(str(row.definition_id)) else HaulCatalog.mesh(str(row.definition_id)) if HaulCatalog.has(str(row.definition_id)) else RecipeVariants.mesh(str(row.definition_id)) if RecipeVariants.has(str(row.definition_id)) else RawWaterCatalog.mesh(str(row.definition_id)) if RawWaterCatalog.has(str(row.definition_id)) else HygieneCatalog.mesh(str(row.definition_id)) if HygieneCatalog.has(str(row.definition_id)) else PracticalSchool.mesh(str(row.definition_id)) if PracticalSchool.has(str(row.definition_id)) else SurfaceCatalog.mesh(str(row.definition_id)) if SurfaceCatalog.has(str(row.definition_id)) else SnackCatalog.mesh(str(row.definition_id)) if SnackCatalog.has(str(row.definition_id)) else MasonryCatalog.mesh(str(row.definition_id)) if MasonryCatalog.has(str(row.definition_id)) else PortableCatalog.mesh(str(row.definition_id))
			if mesh==null:unresolved+=1;continue
			var asset_id:=str(row.definition_id)+"_fixed"
			var open_stockpile:=SpecialStorage.is_open_stockpile(str(row.definition_id))
			var show_piles:bool=open_stockpile and row.distance_m<=STATUS_BADGE_DISTANCE_M and not row.get("storage_groups",[]).is_empty() and _yard_sites_left>0 and _yard_pallets_left>=row.storage_groups.size()
			if not show_piles and _eligible_for_batch(row,d,state):_store_batch(key,mesh,asset_id,"procedural_fixed",str(d.id),pos,yaw,state)
			else:
				_individual(key,mesh,str(d.id),pos,yaw,state,row);_last[key]=asset_id
				if open_stockpile:_refresh_yard_piles(_visible_nodes[key],row)
			continue
		if Footpath.is_route(str(row.definition_id)):
			if not _render_footpath(row,pos,yaw,state):unresolved+=1
			continue
		if _overlay_rejected.has(str(d.id)):
			_drop_individual(key)
			if _batched.erase(key):_batch_dirty=true
			_last.erase(key);_last_state.erase(key)
			unresolved+=1;continue
		var asset_id:=str(d.id)+"_"+_role(row,d,row.distance_m)
		var pack:=str(d.pack_file)
		var eligible:=_eligible_for_batch(row,d,state)
		var prior_mesh:Mesh=null
		if _visible_nodes.has(key):prior_mesh=_visible_nodes[key].mesh
		elif _batched.has(key):prior_mesh=_batched[key].mesh
		# Reuse actual existing mesh even if its pack is no longer cached.
		var mesh:Mesh=null
		if prior_mesh!=null and str(_last.get(key,""))==asset_id:
			mesh=prior_mesh
		elif _cache.has(pack):
			_touch(pack)
			if d.get("authored_overlay",false):mesh=_cache[pack].get(asset_id)
			else:mesh=_cache[pack].get((MetalWorks.visual_id(str(d.id)) if MetalWorks.has(str(d.id)) else Census.VISUAL if Census.has(str(d.id)) else Grain.VISUAL if Grain.has(str(d.id)) else Cobbler.VISUAL if Cobbler.has(str(d.id)) else WoodTub.VISUAL if WoodTub.has(str(d.id)) else WoodTool.VISUAL if WoodTool.has(str(d.id)) else Glass.VISUAL if Glass.has(str(d.id)) else Reserve.VISUAL if Reserve.has(str(d.id)) else SeedBank.VISUAL if SeedBank.has(str(d.id)) else Segmented.VISUAL if Segmented.has(str(d.id)) else StarterMarket.VISUAL if StarterMarket.has(str(d.id)) else Campus.visual_id(d.id))+"_"+_role(row,d,row.distance_m),null)
		else:_queue(pack)
		if mesh==null:
			unresolved+=1
			if prior_mesh==null:continue
			# Unloaded new LOD keeps previously displayed geometry, now at
			# the current position. Never fabricate a new mesh signature.
			asset_id=str(_last.get(key,""));mesh=prior_mesh
		if WoodTub.has(str(d.id)):pos.y-=mesh.get_aabb().position.y
		if eligible:
			_store_batch(key,mesh,asset_id,pack,str(d.id),pos,yaw,state)
		else:
			_individual(key,mesh,str(d.id),pos,yaw,state,row)
			_last[key]=asset_id
	for key in _visible_nodes.keys():
		if not wanted.has(key):_drop_individual(key);_last.erase(key);_last_state.erase(key)
	for key in _batched.keys():
		if not wanted.has(key):_batched.erase(key);_last.erase(key);_last_state.erase(key);_batch_dirty=true
	_sync_batches()
	_update_status_badges(result.rows)
	return {"ok":true,"visible":_visible_nodes.size()+_batched.size(),"unresolved":unresolved,"cached_packs":_cache.size(),"pending_packs":_pending_count(),"failed_packs":_failed.duplicate(true),"batched":_batched.size(),"batches":batch_metrics().buckets}

func view_snapshot()->Dictionary:
	var meshes:Dictionary={}
	for key in _visible_nodes:
		var n:MeshInstance3D=_visible_nodes[key]
		meshes[key]={"mesh":str(_last[key]),"visual_state":str(_last_state[key]),"position":[n.position.x,n.position.y,n.position.z],"surface_count":n.mesh.get_surface_count(),"orientation_deg":posmod(roundi(-rad_to_deg(n.rotation.y)),360)}
	for key in _batched:
		var r:Dictionary=_batched[key]
		meshes[key]={"mesh":str(_last[key]),"visual_state":str(_last_state[key]),"position":[r.pos.x,r.pos.y,r.pos.z],"surface_count":r.mesh.get_surface_count(),"orientation_deg":posmod(roundi(-rad_to_deg(r.yaw)),360)}
	var badges:Dictionary={}
	for key in _status_badges:
		if is_instance_valid(_status_badges[key]):badges[key]=str(_status_badges[key].get_meta("diagnostic_text",""))
	return {"meshes":meshes,"status_badges":badges,"cached_packs":_cache.size(),"pending_packs":_pending_count(),"failed_packs":_failed.duplicate(true)}

## Scene picking reads only rendered geometry and stable projection identities.
## Bounds/Transform3D are value types; no Mesh, Node, or authority reference escapes.
func inspection_candidates()->Array:
	var out:Array=[]
	var ids:Array=_visible_nodes.keys();ids.sort()
	for id in ids:
		var n:MeshInstance3D=_visible_nodes[id]
		if not is_instance_valid(n) or n.is_queued_for_deletion() or not n.is_visible_in_tree() or n.mesh==null:continue
		var mesh_name:String=_last.get(id,"")
		var asset_id:=mesh_name.substr(0,10)
		if not _visual_defs.has(asset_id):continue
		out.append({"id":id,"asset":asset_id,"kind":"building","bounds":n.get_aabb(),"transform":n.global_transform})
	var batch_ids:Array=_batched.keys();batch_ids.sort()
	if is_instance_valid(_batcher) and _batcher.is_visible_in_tree():
		for id in batch_ids:
			var r:Dictionary=_batched[id]
			var transform:=global_transform*Transform3D(Basis(Vector3.UP,r.yaw),r.pos)
			out.append({"id":id,"asset":str(r.definition_id),"kind":"building","bounds":r.mesh.get_aabb(),"transform":transform})
	out.sort_custom(func(a,b):return str(a.id)<str(b.id))
	return out

## Borrow the same approved pack and bounded asynchronous loader as the
## settlement. No instantiation per camera movement or new placement entity.
func preview_mesh(id:String)->Mesh:
	if not _visual_defs.has(id) or Footpath.is_route(id):return null
	if _visual_defs[id].get("authored_overlay",false):
		if _overlay_rejected.has(id):return null
		var selected:Dictionary=_visual_defs[id]
		var original_pack:String=selected.pack_file
		if not _cache.has(original_pack):_queue(original_pack);return null
		return _cache[original_pack].get(id+"_"+str(selected.mesh_roles.near))
	if Plots.is_plot(id):return plot_preview_mesh(id,Plots.minimum(id),Plots.minimum(id))
	if _visual_defs[id].get("authored_shelter",false) and Plots.PenAliases.has(id) or Plots.PenAliases.matches(_visual_defs[id]):
		var dims:=Plots.PenAliases.dimensions(id)
		return plot_preview_mesh(id,dims.x,dims.y)
	if FieldAliases.matches(_visual_defs[id]):
		var dims:=FieldAliases.dimensions(id)
		return Plots.mesh(FieldAliases.render_plot(id),dims.x,dims.y)
	if SafetyBuildings.has(id):return SafetyBuildings.mesh(id)
	if TrainingBuildings.has(id):return TrainingBuildings.mesh(id)
	if StorageBuildings.has(id):return StorageBuildings.mesh(id)
	if Industry.has(id):return Industry.mesh(id)
	if ExtraHousing.has(id):return ExtraHousing.mesh(id)
	if CivicVariants.has(id):return CivicVariants.mesh(id)
	if SpecialStorage.has(id):return SpecialStorage.mesh(id)
	if HaulCatalog.has(id):return HaulCatalog.mesh(id)
	if RecipeVariants.has(id):return RecipeVariants.mesh(id)
	if RawWaterCatalog.has(id):return RawWaterCatalog.mesh(id)
	if SolarLight.has(id):return SolarLight.mesh(false,true)
	if OilExtras.has(id):return OilExtras.mesh(id,false,true)
	if Exteriors.has(id) and not _visual_defs[id].get("authored_winnowing_yard",false) and not _visual_defs[id].get("authored_root_cellar",false) and not _visual_defs[id].get("authored_notice_board",false) and not _visual_defs[id].get("authored_material_trade",false) and not _visual_defs[id].get("authored_timber_raw_tank",false) and not _visual_defs[id].get("authored_aux_supply",false) and not _visual_defs[id].get("authored_tailor",false):return ExteriorArt.mesh(id)
	if PortableCatalog.has(id):return PortableCatalog.mesh(id)
	if MasonryCatalog.has(id):return MasonryCatalog.mesh(id)
	if SnackCatalog.has(id):return SnackCatalog.mesh(id)
	if SurfaceCatalog.has(id):return SurfaceCatalog.mesh(id)
	if PracticalSchool.has(id):return PracticalSchool.mesh(id)
	if HygieneCatalog.has(id):return HygieneCatalog.mesh(id)
	if Lights.has(id):return Lights.mesh(id,false,true)
	var d:Dictionary=_visual_defs[id]
	var pack:String=d.pack_file
	if not _cache.has(pack):
		_queue(pack)
		return null
	return _cache[pack].get((MetalWorks.visual_id(id) if MetalWorks.has(id) else Census.VISUAL if Census.has(id) else Grain.VISUAL if Grain.has(id) else Cobbler.VISUAL if Cobbler.has(id) else WoodTub.VISUAL if WoodTub.has(id) else WoodTool.VISUAL if WoodTool.has(id) else Glass.VISUAL if Glass.has(id) else Reserve.VISUAL if Reserve.has(id) else SeedBank.VISUAL if SeedBank.has(id) else Segmented.VISUAL if Segmented.has(id) else StarterMarket.VISUAL if StarterMarket.has(id) else Campus.visual_id(id))+"_"+str(d.mesh_roles.near))
