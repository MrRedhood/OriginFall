class_name OriginFallBuildingViewSource
extends RefCounted
## Local implementation of the version-1 read-only building view protocol.
## This is a projection, not a second simulation or resource ledger.
const OriginalShelters=preload("res://game/scripts/authored_livestock_shelters.gd")
const AuthoredOverlays=preload("res://game/scripts/authored_building_overlays.gd")
const API_VERSION:=1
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
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const NoticeBoard=preload("res://game/scripts/city_public_notice_board.gd")
const Winnowing=preload("res://game/scripts/city_winnowing_yard.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const StorageBuildings=preload("res://game/scripts/city_storage_catalog.gd")
const TrainingBuildings=preload("res://game/scripts/city_training_buildings.gd")
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const MAX_VISIBLE:=48
const MAX_DISTANCE_M:=2000.0
var _world_ref:WeakRef
var _owner_ref:WeakRef
var _farms_ref:WeakRef
var _lighting_ref:WeakRef
var _owner_revision:=-1
const PATH_SURFACE_CACHE_LIMIT:=64
const ROAD_SAMPLES_PER_REFRESH:=51 # independent from rendered road count
var _path_surface_cache:Dictionary={}
var _path_surface_lru:Array[String]=[]

func configure(world,authority)->bool:
	_world_ref=null;_owner_ref=null;_farms_ref=null;_lighting_ref=null;_owner_revision=-1;_path_surface_cache.clear();_path_surface_lru.clear()
	if world==null or authority==null or not world is RefCounted or not authority is RefCounted:return false
	if not world.has_method("local_xy") or not world.has_method("distance_m") or not authority.has_method("building_view_nearest") or not authority.has_method("definitions") or not authority.has_method("matches_view_world") or not authority.has_method("view_binding_revision"):return false
	if not authority.matches_view_world(world):return false
	_world_ref=weakref(world);_owner_ref=weakref(authority);_owner_revision=int(authority.view_binding_revision())
	return true

func bind_lighting(lighting)->void:
	_lighting_ref=weakref(lighting) if lighting is RefCounted else null

func bind_farms(farms)->void:
	_farms_ref=weakref(farms) if farms is RefCounted else null

func _binding_matches(world,owner)->bool:
	return world!=null and owner!=null and owner.matches_view_world(world) and int(owner.view_binding_revision())==_owner_revision

func visual_catalog()->Dictionary:
	var world=_world_ref.get_ref() if _world_ref!=null else null
	var owner=_owner_ref.get_ref() if _owner_ref!=null else null
	if not _binding_matches(world,owner):return {"ok":false}
	var defs:Array=[]
	for d in (owner.building_visual_definitions() if owner.has_method("building_visual_definitions") else owner.definitions()):
		var roles:Dictionary={}
		for k in ["complete","near","far","construction","damaged"]:
			roles[k]=str(d.mesh_roles.get(k,""))
		var entry:={"id":str(d.id),"pack_file":str(d.pack_file),"mesh_roles":roles,"state_mesh_proxy":bool(d.get("state_mesh_proxy",false))}
		if MetalWorks.has(str(d.id)):
			entry["pack_file"]=MetalWorks.pack(str(d.id));entry["mesh_roles"]=MetalWorks.roles(str(d.id));entry["authored_metal_stock"]=true
		if Census.has(str(d.id)):
			if not Census.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=Census.PACK;entry["mesh_roles"]=Census.ROLES.duplicate(true);entry["authored_census"]=true
		if Grain.has(str(d.id)):
			if not Grain.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=Grain.PACK;entry["mesh_roles"]=Grain.ROLES.duplicate(true);entry["authored_grain_elevator"]=true
		if Segmented.has(str(d.id)):
			if not Segmented.supported(owner,owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=Segmented.PACK;entry["mesh_roles"]=Segmented.ROLES.duplicate(true);entry["authored_segmented_raw_tank"]=true
		if Glass.has(str(d.id)):
			if not Glass.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=Glass.PACK;entry["mesh_roles"]=Glass.ROLES.duplicate(true);entry["authored_glass_workshop"]=true
		if WoodTool.has(str(d.id)):
			if not WoodTool.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=WoodTool.PACK;entry["mesh_roles"]=WoodTool.ROLES.duplicate(true);entry["authored_wood_tool_workshop"]=true
		if WoodTub.has(str(d.id)):
			if not WoodTub.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=WoodTub.PACK;entry["mesh_roles"]=WoodTub.ROLES.duplicate(true);entry["authored_wood_tub_workshop"]=true
		if Cobbler.has(str(d.id)):
			if not Cobbler.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=Cobbler.PACK;entry["mesh_roles"]=Cobbler.ROLES.duplicate(true);entry["authored_cobbler_workshop"]=true
		if Reserve.has(str(d.id)):
			if not Reserve.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=Reserve.PACK;entry["mesh_roles"]=Reserve.ROLES.duplicate(true);entry["authored_manual_reserve"]=true
		if SeedBank.has(str(d.id)):
			if not SeedBank.matches(owner.definition(str(d.id))):return {"ok":false}
			entry["pack_file"]=SeedBank.PACK;entry["mesh_roles"]=SeedBank.ROLES.duplicate(true);entry["authored_seed_bank"]=true
		if StarterMarket.has(str(d.id)):
			entry["pack_file"]=StarterMarket.PACK;entry["mesh_roles"]=StarterMarket.ROLES.duplicate(true);entry["authored_starter_market"]=true
		if Footpath.is_route(str(d.id)):entry["procedural_path"]=true
		if Plots.is_plot(str(d.id)):entry["procedural_plot"]=true
		if SafetyBuildings.has(str(d.id)):entry["procedural_safety"]=true
		if TrainingBuildings.has(str(d.id)):entry["procedural_training"]=true
		if StorageBuildings.has(str(d.id)):entry["procedural_storage"]=true
		if Industry.has(str(d.id)):entry["procedural_industry"]=true
		if ExtraHousing.has(str(d.id)):entry["procedural_housing"]=true
		if CivicVariants.has(str(d.id)):entry["procedural_civic_variant"]=true
		if SpecialStorage.has(str(d.id)):entry["procedural_special_storage"]=true
		if HaulCatalog.has(str(d.id)):entry["procedural_haul_endpoint"]=true
		if RecipeVariants.has(str(d.id)):entry["procedural_recipe_variant"]=true
		if RawWaterCatalog.has(str(d.id)):entry["procedural_raw_water_tank"]=true
		if str(d.id)==Winnowing.ID and owner.has_method("tile_placement_enabled") and owner.has_method("definition") and owner.tile_placement_enabled() and Winnowing.matches(owner.definition(Winnowing.ID)):
			entry["pack_file"]=Winnowing.PACK;entry["mesh_roles"]=Winnowing.ROLES.duplicate(true);entry["state_mesh_proxy"]=true;entry["authored_winnowing_yard"]=true
		elif str(d.id)==MaterialTrade.ID and owner.has_method("tile_placement_enabled") and owner.has_method("definition") and owner.tile_placement_enabled() and MaterialTrade.matches(owner.definition(MaterialTrade.ID)):
			entry["pack_file"]=MaterialTrade.PACK;entry["mesh_roles"]=MaterialTrade.ROLES.duplicate(true);entry["state_mesh_proxy"]=true;entry["authored_material_trade"]=true
		elif str(d.id)==NoticeBoard.ID and owner.has_method("tile_placement_enabled") and owner.has_method("definition") and owner.tile_placement_enabled() and NoticeBoard.matches(owner.definition(NoticeBoard.ID)):
			entry["pack_file"]=NoticeBoard.PACK;entry["mesh_roles"]=NoticeBoard.ROLES.duplicate(true);entry["state_mesh_proxy"]=true;entry["authored_notice_board"]=true
		elif str(d.id)==StorageBuildings.CELLAR and owner.has_method("tile_placement_enabled") and owner.has_method("definition") and owner.tile_placement_enabled() and StorageBuildings.cellar_matches(owner.definition(StorageBuildings.CELLAR)):
			entry["pack_file"]=StorageBuildings.PACK;entry["mesh_roles"]=StorageBuildings.CELLAR_ROLES.duplicate(true);entry["state_mesh_proxy"]=true;entry["authored_root_cellar"]=true
		elif Tailor.has(str(d.id)) and owner.has_method("tile_placement_enabled") and owner.has_method("definition") and owner.tile_placement_enabled() and Tailor.matches(owner.definition(str(d.id))):
			entry["pack_file"]=Tailor.PACK;entry["mesh_roles"]=Tailor.ROLES.duplicate(true);entry["state_mesh_proxy"]=true;entry["authored_tailor"]=true
		elif StorageBuildings.aux_authored(str(d.id)) and owner.has_method("tile_placement_enabled") and owner.has_method("definition") and owner.tile_placement_enabled() and StorageBuildings.aux_matches(owner.definition(str(d.id))):
			entry["pack_file"]=StorageBuildings.AUX_AUTHORED_PACK;entry["mesh_roles"]=StorageBuildings.AUX_AUTHORED_ROLES.duplicate(true);entry["state_mesh_proxy"]=true;entry["authored_aux_supply"]=true
		elif str(d.id)==RawWaterCatalog.TIMBER_ID and owner.has_method("definition") and RawWaterCatalog.timber_supported(owner,owner.definition(str(d.id))):
			entry["pack_file"]=RawWaterCatalog.TIMBER_PACK;entry["mesh_roles"]=RawWaterCatalog.TIMBER_ROLES.duplicate(true);entry["state_mesh_proxy"]=true;entry["authored_timber_raw_tank"]=true
		elif d.has("exterior_style"):entry["procedural_exterior"]=true
		if PortableCatalog.has(str(d.id)):entry["procedural_portable_shelter"]=true
		if MasonryCatalog.has(str(d.id)):entry["procedural_masonry_workshop"]=true
		if SnackCatalog.has(str(d.id)):entry["procedural_snack_market"]=true
		if SurfaceCatalog.has(str(d.id)):entry["procedural_surface_worksite"]=true
		if PracticalSchool.has(str(d.id)):entry["procedural_practical_school"]=true
		if HygieneCatalog.has(str(d.id)):entry["procedural_hygiene_care"]=true
		if Lights.has(str(d.id)):entry["procedural_outdoor_light"]=true
		if d.has("archetype_id"):entry["archetype_id"]=str(d.archetype_id)
		# A visual only overlay may improve a currently procedural owner
		# using the very same asset identity and exact checked dimensions.
		if AuthoredOverlays.rows().has(str(d.id)) and owner.has_method("definition") and AuthoredOverlays.matches_owner(owner.definition(str(d.id))) and not Plots.is_plot(str(d.id)) and not Plots.PenAliases.has(str(d.id)) and not FieldAliases.has(str(d.id)) and not PortableCatalog.has(str(d.id)) and not SpecialStorage.is_open_stockpile(str(d.id)):
			entry["exact_authored_overlay"]=true
		# A standalone authored shelter is only enabled for the exact local
		# managed pen or adjustable poultry plot owner, not native/alien rows.
		if OriginalShelters.has(str(d.id)) and owner.has_method("definition"):
			var canonical:Dictionary=owner.definition(str(d.id))
			if (str(d.id)==OriginalShelters.PIGEON and Plots.PenAliases.supported(canonical,owner)) or (str(d.id)==OriginalShelters.COOP and canonical.get("role")=="livestock" and canonical.get("procedural_plot",false)==true and canonical.get("site_width_m")==10.0 and canonical.get("site_depth_m")==10.0):
				entry["exact_authored_shelter"]=true
		defs.append(entry)
	return {"ok":true,"version":API_VERSION,"world_seed":str(world.world_seed),"definitions":defs}

func _surface_for_path(world,owner,r:Dictionary,budget:Array[int])->Dictionary:
	var route_id:=str(r.definition_id)
	# Preserve the immutable surveyed roadbed, not 153 world samples each day.
	var day:=int(r.created_day) if Footpath.is_road(route_id) else int(owner.current_day())
	var id:=str(r.id)
	var identity:=[float(r.lat),float(r.lon),float(r.height_m),int(r.get("orientation_deg",0)),route_id,day]
	var state:Dictionary=_path_surface_cache.get(id,{})
	if state.get("identity")!=identity:
		state={"identity":identity,"samples":[]}
	# Cache partial and complete rows together, bounded at 64 records. A
	# road's cold work is explicitly resumable using the nearest-first query.
	# This avoids 48 × 153 terrain evaluations on a single camera refresh.
	var samples:Array=state.samples
	var left:=Footpath.point_count(route_id)-samples.size()
	var work:=mini(left,budget[0]) if Footpath.is_road(route_id) else left
	for count in range(work):
		var sample:=Footpath.surface_sample(world,identity[0],identity[1],identity[3],day,identity[2],route_id,samples.size())
		if sample.is_empty():return {"ok":false}
		samples.append(sample)
	if Footpath.is_road(route_id):budget[0]-=work
	# Don't allocate an empty cache record for every queued unseen route.
	if samples.is_empty():return {"ok":true,"pending":true}
	_path_surface_lru.erase(id);_path_surface_lru.append(id)
	_path_surface_cache[id]=state
	while _path_surface_lru.size()>PATH_SURFACE_CACHE_LIMIT:_path_surface_cache.erase(_path_surface_lru.pop_front())
	if samples.size()<Footpath.point_count(route_id):return {"ok":true,"pending":true}
	if not Footpath.valid_surface(samples,route_id):return {"ok":false}
	return {"ok":true,"pending":false,"samples":samples.duplicate(true)}

func _surface_for_plot(world,owner,r:Dictionary,budget:Array[int])->Dictionary:
	var id:=str(r.id)
	var w:=int(r.plot_width);var d:=int(r.plot_depth)
	var points:=Plots.perimeter_points(w,d)
	var identity:=[r.lat,r.lon,r.height_m,r.orientation_deg,w,d,r.definition_id,"livestock_plot"]
	var state:Dictionary=_path_surface_cache.get(id,{})
	if state.get("identity")!=identity:state={"identity":identity,"samples":[]}
	var samples:Array=state.samples
	var amount:=mini(points.size()-samples.size(),budget[0])
	for i in amount:
		var v:Vector2=points[samples.size()].rotated(deg_to_rad(float(r.orientation_deg)))
		var geo:Array=world.geodesic(float(r.lat),float(r.lon),v.x,-v.y)
		var h:float=float(world.sample(geo[0],geo[1],int(owner.current_day())).get("height",INF))-float(r.height_m)
		if not is_finite(h) or absf(h)>1000:return {"ok":false}
		samples.append(h)
	budget[0]-=amount
	if samples.is_empty():return {"ok":true,"pending":true}
	_path_surface_lru.erase(id);_path_surface_lru.append(id);_path_surface_cache[id]=state
	while _path_surface_lru.size()>PATH_SURFACE_CACHE_LIMIT:_path_surface_cache.erase(_path_surface_lru.pop_front())
	if samples.size()!=points.size():return {"ok":true,"pending":true}
	return {"ok":true,"pending":false,"samples":samples.duplicate(true)}

func render_snapshot(lat:float,lon:float,max_distance_m:float,limit:int)->Dictionary:
	var world=_world_ref.get_ref() if _world_ref!=null else null
	var owner=_owner_ref.get_ref() if _owner_ref!=null else null
	if not _binding_matches(world,owner) or not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI or not is_finite(max_distance_m) or max_distance_m<1 or max_distance_m>MAX_DISTANCE_M or limit<0 or limit>MAX_VISIBLE:return {"ok":false}
	var rows:Array=[]
	var work_budget:Array[int]=[ROAD_SAMPLES_PER_REFRESH]
	var pending_routes:=0
	for r in owner.building_view_nearest(lat,lon,max_distance_m,limit):
		var xy:Array=world.local_xy(float(r.lat),float(r.lon))
		var row:={"id":str(r.id),"definition_id":str(r.definition_id),"status":str(r.status),"condition":int(r.condition),"orientation_deg":int(r.get("orientation_deg",0)),"distance_m":float(r.distance_m),"position":[float(xy[0]),float(r.height_m)-float(world.anchor_height),float(xy[1])]}
		if r.has("portable_phase"):row["portable_phase"]=int(r.portable_phase)
		var alias_plot:=false
		if FieldAliases.has(str(row.definition_id)):
			alias_plot=FieldAliases.supported(owner.definition(str(row.definition_id)),owner) and FieldAliases.admitted(owner.definition(str(row.definition_id)),owner.get_instance(str(row.id)))
			if alias_plot:
				# Original local dimensions plus existing orientation, not the
				# rotated tile width/depth fed through a second rotation.
				var dimensions:=FieldAliases.dimensions(str(row.definition_id))
				r["plot_width"]=dimensions.x;r["plot_depth"]=dimensions.y
		var pen_alias:=false
		if Plots.PenAliases.supported(owner.definition(str(row.definition_id)),owner):
			var pen:=Plots.pen_record(owner.get_instance(str(row.id)))
			pen_alias=not pen.is_empty()
			if pen_alias:
				r["plot_width"]=pen.plot_width;r["plot_depth"]=pen.plot_depth
		if Plots.is_plot(str(row.definition_id)) or alias_plot or pen_alias:
			row["plot_width"]=int(r.plot_width);row["plot_depth"]=int(r.plot_depth)
			var projection:=_surface_for_plot(world,owner,r,work_budget)
			if not projection.ok:return {"ok":false,"reason":"plot_surface_unavailable"}
			if projection.pending:pending_routes+=1;continue
			row["plot_surface"]=projection.samples
			if (Plots.is_farm(str(row.definition_id)) or alias_plot) and row.status in ["complete","repairing"] and _farms_ref!=null:
				var crop:=CropVisuals.from_owner(_farms_ref.get_ref(),row.id)
				if not crop.is_empty():row["crop_visual"]=crop
		# Project only selected visible nearby open sites; each exact held
		# resource is retained rather than the former starter-only first 8.
		if row.distance_m<=125.0 and row.status in ["complete","repairing"] and (Plots.is_storage_yard(str(row.definition_id)) or SpecialStorage.is_open_stockpile(str(row.definition_id))) and owner.has_method("open_storage_groups"):
			var groups:Array=[]
			for group in owner.open_storage_groups(row.id):groups.append({"resource":group.resource,"units":group.units})
			if not groups.is_empty():row["storage_groups"]=groups
		if (Lights.has(str(row.definition_id)) or SolarLight.matches(owner.definition(str(row.definition_id)),owner) or OilExtras.matches(owner.definition(str(row.definition_id)),owner)) and _lighting_ref!=null:
			var lighting=_lighting_ref.get_ref()
			if lighting!=null:row["lamp_funded"]=bool(lighting.state(row.id).get("lit",false))
		if Footpath.is_route(str(row.definition_id)):
			var projection:=_surface_for_path(world,owner,r,work_budget)
			if not projection.ok:return {"ok":false,"reason":"path_surface_unavailable"}
			if projection.pending:pending_routes+=1;continue
			row["path_surface"]=projection.samples
		# Optional scalar progress from the existing owner, selected local rows
		# only. No stage data, receipts, new state or data mutation crosses.
		if row.status in ["planned","building"] and owner.has_method("progress"):
			var progress=owner.progress(row.id)
			if progress is Dictionary and int(progress.get("labor_total",0))>0:
				row["labor_progress_bp"]=clampi(floori(10000.0*float(progress.labor_done)/float(progress.labor_total)),0,10000)
			if progress is Dictionary and progress.get("stage_action") in ["collect","build"]:
				var total:int=int(progress.get("material_total",0))
				var delivered:int=int(progress.get("material_done",0))
				if total>=0 and delivered>=0 and delivered<=total:
					row["stage_action"]=str(progress.stage_action)
					row["material_progress_bp"]=clampi(floori(10000.0*float(delivered)/float(total)),0,10000) if total>0 else 10000
		rows.append(row)
	var out:={"ok":true,"version":API_VERSION,"world_seed":str(world.world_seed),"rows":rows}
	# Preserve exact completed v1 snapshots; additive marker only when the
	# approved long-route preparation is genuinely pending.
	if pending_routes>0:out["pending_routes"]=pending_routes
	return out
