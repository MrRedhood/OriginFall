extends Node3D
const UITheme=preload("res://game/ui/workbench_theme.gd")
const PhysicalGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const SelectedCitizenProfile=preload("res://game/scripts/city_selected_citizen_profile.gd")
const StaffingReport=preload("res://game/scripts/city_staffing_report.gd")
const DemographicCohorts=preload("res://game/scripts/city_demographic_cohorts.gd")
const HaulPanel=preload("res://game/scripts/city_haul_panel.gd")
const BlueprintPanel=preload("res://game/scripts/city_blueprint_panel.gd")
const Zoning=preload("res://game/scripts/city_zoning_registry.gd")
var city_zoning
const PlanningCoverageMesh=preload("res://game/scripts/city_planning_coverage_mesh.gd")
const HaulPresenter=preload("res://game/scripts/city_haul_presenter.gd")
const GeographyObserved=preload("res://game/scripts/geography_observed.gd")
signal world_return
signal world_settings_requested
signal world_saved(seed:int,game_day:int)
const Graphics=preload("res://game/scripts/preview_quality_profiles.gd")
const AutoGraphics=preload("res://game/scripts/auto_graphics_quality.gd")
const TerrainPresentation=preload("res://game/scripts/terrain_presentation.gd")
const LocalWaterAudio=preload("res://game/scripts/local_water_audio.gd")
const NaturalPackMeshIndex=preload("res://game/scripts/natural_pack_mesh_index.gd")
var graphics_requested:Dictionary=Graphics.default_preferences()
var graphics_preferences:Dictionary=graphics_requested.duplicate(true)
var auto_graphics:=AutoGraphics.new()
var _graphics_focused:=true
var requested_start_seed:=0
var requested_restore:=false
var requested_virtual:=false
var requested_difficulty:="normal"
var requested_climate:="temperate"
const ClimateScenarios=preload("res://game/scripts/virtual_world_environment.gd")
const StartPresets=preload("res://game/scripts/virtual_start_presets.gd")
const SetupPreview=preload("res://game/scripts/world_setup_preview.gd")
var _requested_start_site:Dictionary={}
const OpeningCamp=preload("res://game/scripts/settler_camp.gd")
const FaunaRoster=preload("res://game/scripts/v1_roster_policy.gd")
const VirtualWorld=preload("res://game/scripts/virtual_world.gd")
const VirtualCoordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const VirtualHorizon=preload("res://game/scripts/virtual_horizon.gd")
const CivilCalendar=preload("res://game/scripts/settlement_calendar.gd")
const SettlementJournal=preload("res://game/scripts/settlement_event_journal.gd")
var city_journal
var _journal_poll_ms:=-1000
var _journal_tax_choice_active:=false
var _journal_reserve_key:Array=[]
var _journal_reserve_alerts:Array[Dictionary]=[]
var _journal_diet:Dictionary={}
const VirtualRegionState=preload("res://game/scripts/virtual_region_state.gd")
const VirtualBenchmark=preload("res://game/scripts/virtual_benchmark_overlay.gd")
const VirtualMarkers=preload("res://game/scripts/virtual_structure_markers.gd")
var virtual_horizon
var virtual_regions
var virtual_benchmark
var virtual_markers
var _virtual_marker_dirty:=true
var _virtual_citizen_art_ready:=false
var _virtual_setup_error:=""
var virtual_rebases:=0
var prepared_map_sha256:=""
var render_window_km:=12
func set_requested_difficulty(challenge:String)->bool:
	if is_inside_tree() or requested_restore or not OpeningCamp.valid_difficulty(challenge):return false
	requested_difficulty=challenge
	return true

func set_requested_climate(scenario:String)->bool:
	if is_inside_tree() or requested_restore or not ClimateScenarios.valid_climate(scenario):return false
	requested_climate=scenario
	return true

func set_requested_start_site(site:Dictionary)->bool:
	if is_inside_tree() or requested_restore or not requested_virtual or not SetupPreview.valid_site_payload(site,requested_start_seed,requested_climate):return false
	_requested_start_site=site.duplicate(true)
	return true

func set_virtual_world_requested()->void:
	if not is_inside_tree():requested_virtual=true

func _is_virtual_world()->bool:
	return world is VirtualWorld

func _virtual_window_config()->int:
	var wanted:=int(ProjectSettings.get_setting("originfall/virtual_world/render_window_km",12))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--render-window-km=") and arg.get_slice("=",1).is_valid_int():wanted=int(arg.get_slice("=",1))
	return clampi(wanted,8,12)-clampi(wanted,8,12)%2

func set_render_window_km(value:int)->void:
	render_window_km=clampi(value,8,12)-clampi(value,8,12)%2
	if virtual_horizon!=null:
		virtual_horizon.set_window_km(render_window_km)
		zoom=minf(zoom,_maximum_zoom())
		_camera_input_dirty=true

func _maximum_zoom()->float:
	return render_window_km*500.0 if _is_virtual_world() else 600.0

func _virtual_ready()->bool:
	_virtual_setup_error=""
	if workshop==null or not workshop.ready:
		_virtual_setup_error="Construction or resource catalog did not validate"
		return false
	var package:bool=_v1_package()
	# Full developer/recovery builds may intentionally carry the original
	# full-art catalog but not V1 derivative packs. Only V1 production
	# requires optimized art completeness; do not silently substitute there.
	var representative:="res://citizen_assets/"+"v1/SPC-000001/"+"CIT-SPC-000001-adult-female-01.glb"
	if package or ResourceLoader.exists(representative):
		if settler_view!=null and settler_view.has_method("enable_v1"):
			_virtual_citizen_art_ready=bool(settler_view.enable_v1())
			if _virtual_citizen_art_ready:
				for row in settler_view.resolver.rows.values():
					for lod in row.lods.values():
						if not ResourceLoader.exists(str(lod.path)):
							_virtual_setup_error="Missing V1 citizen derivative "+str(lod.path).get_file()
							_virtual_citizen_art_ready=false;break
					if not _virtual_citizen_art_ready:break
		if not _virtual_citizen_art_ready:
			if package:
				if _virtual_setup_error.is_empty():_virtual_setup_error="V1 citizen registry did not validate"
				return false
			# Optional V1 art in a recovery build was incomplete; preserve
			# that build's existing full-art resolver instead.
			if settler_view!=null and settler_view.has_method("enable_v1"):
				settler_view._v1_enabled=false;settler_view.resolver.load_catalog()
	var card_ready:=false
	if build_catalog!=null and build_catalog.has_method("set_v1_mode"):
		card_ready=bool(build_catalog.set_v1_mode(true))
		if not card_ready and not package:build_catalog.set_v1_mode(false)
	if package and not card_ready:
		_virtual_setup_error="V1 construction cards did not validate"
		return false
	render_window_km=_virtual_window_config()
	material.set_shader_parameter("stylized_valley",world.side_length_m==VirtualCoordinates.PLAY_SIDE_M)
	map.set_virtual_world(true,world.side_length_m)
	hud_layout._decorate(hud_layout._map_button,"World map","Map","map","WorldHUDMap")
	hud_layout._map_button.text="World map"
	hud_layout._queue_layout()
	if world.virtual_contract() in [VirtualCoordinates.CONTRACT,VirtualCoordinates.PLAY_CONTRACT]:
		hud_layout.enable_city_layout(_open_build_category,_city_status,_city_inventory,workshop.catalog,_city_inventory_revision,_city_reserved_inventory)
		hud_layout.configure_city_storage(_city_storage_view)
		hud_layout.configure_city_accessible_rations(_city_accessible_rations)
		hud_layout.configure_city_storage_stock(_city_storage_stock)
		hud_layout.configure_city_stock_guide(_open_city_stock_guide)
		if _choose_camp and workshop.camp==null:_starting_speed=1.0
		recipe_book.enable_asset_group_icons()
		profile_panel.enable_city_style()
		construction_panel.enable_city_style()
		build_catalog.enable_city_dock(_city_build_bounds)
		construction_panel.configure_floating_placement(build_catalog.get_parent(),_city_placement_bounds)
		construction_panel.bind_station_workers(_city_station_worker_names)
		city_journal=SettlementJournal.new()
		city_zoning=Zoning.new()
		hud_layout.configure_city_journal(_city_journal_view,_city_journal_choice,_city_life_history_view)
		if workshop.research!=null:
			hud_layout.configure_city_research(_city_research_view,_city_research_buy)
			hud_layout.configure_city_residential(func():return workshop!=null and workshop.ResidentialAllocation.eligible(workshop),func():return workshop.residential_view(_current_game_day()),func(id,orientation):return workshop.residential_review(id,_planning_point(),orientation,_current_game_day()),_workshop_command,func(id):return str(workshop.catalog.resource(id).get("name","Unknown material")))
			hud_layout.configure_city_finance(_city_finance_view,_city_retail_reserve)
			hud_layout.configure_city_workforce(_city_workforce_view,_city_staffing_view,_answer_immigration)
			if not is_instance_valid(planning_panel):
				planning_coverage_mesh=PlanningCoverageMesh.new();add_child(planning_coverage_mesh)
				planning_panel=BlueprintPanel.new()
				planning_panel.theme=UITheme.create_city()
				planning_panel.add_theme_stylebox_override("panel",UITheme.city_panel(10,8))
				ui_root.add_child(planning_panel)
				planning_panel.configure(func():return workshop,_planning_point,_planning_dispatch)
				planning_panel.configure_zoning(func():return city_zoning)
				planning_panel.quote_changed.connect(_show_blueprint_quote)
				planning_panel.coverage_changed.connect(_show_planning_coverage)
				planning_panel.maintenance_site_requested.connect(_open_planned_maintenance_site)
				planning_panel.visibility_changed.connect(_refresh_virtual_benchmark_visibility)
				ui_root.resized.connect(_layout_planning_panel)
				_layout_planning_panel()
			# District planning remains an internal historical compatibility API.
			# Player construction uses the direct category-card placement flow.
	new_button.text="New world"
	virtual_horizon=VirtualHorizon.new();virtual_horizon.name="VirtualHorizon";add_child(virtual_horizon)
	virtual_horizon.configure(world,render_window_km)
	virtual_regions=VirtualRegionState.new();virtual_regions.configure(world.world_seed,int(world.side_length_m)/VirtualCoordinates.REGION_M)
	virtual_markers=VirtualMarkers.new();virtual_markers.name="VirtualStructureMarkers";add_child(virtual_markers)
	virtual_markers.bind(world,workshop.construction)
	virtual_benchmark=VirtualBenchmark.new();virtual_benchmark.bind(snapshot_metrics,set_render_window_km,_benchmark_context);add_child(virtual_benchmark)
	if world.virtual_contract() in [VirtualCoordinates.CONTRACT,VirtualCoordinates.PLAY_CONTRACT]:
		virtual_benchmark.set_secondary_only(true)
		hud_layout.configure_virtual_benchmark(_open_virtual_benchmark)
	_refresh_virtual_benchmark_visibility()
	# Existing independent construction/stock owner stays authoritative.
	return true


func _open_virtual_benchmark()->void:
	if virtual_benchmark==null:return
	_refresh_virtual_benchmark_visibility()
	virtual_benchmark.set_open(true)

func _refresh_virtual_benchmark_visibility()->void:
	if virtual_benchmark==null:return
	# The diagnostic layer must never intercept camp confirmation, build
	# previews, card menus, map gestures, or real modal actions.
	var want:=camp_picker==null and not map_open
	if want:
		for panel in [profile_panel,construction_panel,build_catalog,recipe_book,gather_panel,cultivation_panel,haul_panel,planning_panel,leave_dialog,recovery_dialog,repair_dialog]:
			if is_instance_valid(panel) and panel.visible:want=false;break
	if want and hud_layout!=null:
		if is_instance_valid(hud_layout._city_menu_panel) and hud_layout._city_menu_panel.visible:want=false
		for dialog in [hud_layout._details,hud_layout._calendar,hud_layout._world_dialog,hud_layout._needs_dialog,hud_layout._economy_dialog,hud_layout._stock_dialog,hud_layout._journal_dialog,hud_layout._research_dialog,hud_layout._finance_dialog,hud_layout._workforce_dialog]:
			if is_instance_valid(dialog) and dialog.visible:want=false;break
	if virtual_benchmark.visible==want:return
	if virtual_benchmark.has_method("set_interaction_enabled"):
		virtual_benchmark.set_interaction_enabled(want)
	else:
		if not want:virtual_benchmark.set_open(false)
		virtual_benchmark.visible=want

## Cheap observation context: checked every sampled process frame so speed,
## graphics profile or render-window changes cannot silently mix workloads.
func _benchmark_context()->Dictionary:
	if not _is_virtual_world():return {}
	var details_pending:=terrain_detail_pending.size()+(1 if chunk_worker!=null and job_detail_only else 0)
	var ready:bool=camp_picker==null and not map_open and worker==null and details_pending==0 and living!=null and living.ready_for_life and living.focus_job==null and workshop!=null and workshop.ready and not chunks.is_empty()
	return {"ready":ready,"world_seed":str(world.world_seed),"game_speed":living.game_speed if living!=null else 0.0,
		"game_day":_current_game_day(),"calendar_target":living.calendar_target if living!=null else 0,
		"quality":str(graphics_preferences.profile),"fps_cap":int(graphics_preferences.fps_cap),
		"auto_quality":auto_graphics.enabled(),"render_window_km":render_window_km,"map_open":map_open}

func snapshot_metrics()->Dictionary:
	if not _is_virtual_world() or virtual_horizon==null:return {}
	var report:Dictionary=virtual_horizon.metrics()
	report.merge(_benchmark_context())
	report["loaded_chunks"]=chunks.size()+int(report.coarse_loaded)
	report["detailed_chunks"]=chunks.size()
	report["detail_max_upload_msec"]=max_chunk_apply_ms
	report["origin_chunk"]=[world.origin_chunk.x,world.origin_chunk.y]
	report["origin_shifts"]=virtual_rebases
	report["background_tick_usec"]=virtual_regions.last_tick_usec if virtual_regions!=null else 0
	report["background_regions"]=virtual_regions.metrics() if virtual_regions!=null else {}
	if workshop!=null and workshop.ready:report["ledger_capacity"]=workshop.ledger_capacity_report()
	report["far_structure_markers"]=virtual_markers.metrics() if virtual_markers!=null else {}
	report["v1_citizen_registry_ready"]=_virtual_citizen_art_ready
	if settler_view!=null and settler_view.has_method("v1_metrics"):report["citizen_lod"]=settler_view.v1_metrics()
	if living!=null and living.presenter!=null and living.presenter.has_method("get_visual_counts"):
		report["fauna_lod"]=living.presenter.get_visual_counts()
	if building_presenter!=null and building_presenter.has_method("batch_metrics"):
		report["building_batches"]=building_presenter.batch_metrics()
	if haul_presenter!=null:report["haul_lod"]=haul_presenter.metrics()
	var geometry:=_virtual_geometry_metrics()
	report["active_triangles"]=geometry.triangles if geometry.complete else null
	report["geometry"]=geometry
	# Exact coarse triangles only; terrain detail, instanced art and actors
	# are additionally visible, so do not mislabel a partial figure as total.
	report["world_size_km"]=[int(world.side_length_m)/1000,int(world.side_length_m)/1000]
	var regions_per_side:int=int(world.side_length_m)/VirtualCoordinates.REGION_M
	report["region_capacity"]=regions_per_side*regions_per_side
	report["world_position"]=VirtualCoordinates.from_meters(world.origin_chunk.x*World.CHUNK_M+target.x,world.origin_chunk.y*World.CHUNK_M+target.z,world.side_length_m)
	if not report.world_position.is_empty():report["regional_environment"]=world.region_summary(int(report.world_position.region_id),_current_game_day())
	return report

## Resident visible mesh geometry, not GPU-visible primitives or frustum
## timing. The overlay separately reports Godot's actual submissions.
func _virtual_geometry_metrics()->Dictionary:
	var stack:Array[Node]=[self]
	var counts:Dictionary={}
	var total:=0
	var complete:=true
	var visible_meshes:=0
	while not stack.is_empty():
		var node:Node=stack.pop_back()
		if node.is_queued_for_deletion():continue
		for child in node.get_children():stack.append(child)
		if not node is GeometryInstance3D or not node.is_visible_in_tree():continue
		var mesh:Mesh
		var instances:=1
		if node is MeshInstance3D:
			mesh=node.mesh
		elif node is MultiMeshInstance3D and node.multimesh!=null:
			mesh=node.multimesh.mesh
			instances=node.multimesh.instance_count if node.multimesh.visible_instance_count<0 else node.multimesh.visible_instance_count
		else:
			# Non-mesh particles/decals are not included in triangle counts.
			continue
		if mesh==null or instances<=0:continue
		var id:=mesh.get_instance_id()
		if not counts.has(id):
			var triangles:=0
			if mesh is ArrayMesh:
				for i in mesh.get_surface_count():
					if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:
						complete=false;continue
					var count:int=mesh.surface_get_array_index_len(i)
					if count<=0:count=mesh.surface_get_array_len(i)
					triangles+=count/3
			elif mesh is PrimitiveMesh:
				var arrays:Array=mesh.get_mesh_arrays()
				if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty():triangles=arrays[Mesh.ARRAY_INDEX].size()/3
				elif arrays[Mesh.ARRAY_VERTEX]!=null:triangles=arrays[Mesh.ARRAY_VERTEX].size()/3
				else:complete=false
			else:complete=false
			counts[id]=triangles
		total+=int(counts[id])*instances
		visible_meshes+=1
	return {"triangles":total,"complete":complete,"visible_mesh_nodes":visible_meshes,"unique_mesh_resources":counts.size(),"scope":"resident visible mesh geometry; not GPU primitive submissions"}

func _sync_virtual_window()->void:
	if virtual_horizon==null:return
	var x:float=world.origin_chunk.x*World.CHUNK_M+target.x
	var z:float=world.origin_chunk.y*World.CHUNK_M+target.z
	virtual_horizon.update_window(x,z,world.origin_chunk)
	virtual_horizon.set_detail_mask(needed_cells,chunks)
	if virtual_regions!=null:
		var b:Array=virtual_horizon.metrics().coarse_bounds_m
		virtual_regions.set_active_bounds(VirtualCoordinates.region(b[0],b[1],world.side_length_m),VirtualCoordinates.region(b[2]-.01,b[3]-.01,world.side_length_m))
		if settler_view!=null and settler_view.has_method("set_virtual_render_bounds"):settler_view.set_virtual_render_bounds(b[0],b[1],b[2],b[3])
	_refresh_virtual_markers()

func _refresh_virtual_markers(force:bool=false)->void:
	if virtual_markers==null or virtual_horizon==null or workshop==null or not workshop.ready:return
	var ll:Array=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	var bounds:Array=virtual_horizon.metrics().coarse_bounds_m
	virtual_markers.refresh(ll[0],ll[1],render_window_km,zoom,force or _virtual_marker_dirty,bounds)
	_virtual_marker_dirty=false

func _v1_package()->bool:
	return ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"

var menu_managed:=false
var menu_button:Button
var leave_dialog:ConfirmationDialog
var clock_picker:OptionButton
var local_clock_label:Label

func set_graphics_preferences(preferences:Dictionary)->void:
	if not Graphics.is_valid(preferences):return
	graphics_requested=Graphics.normalize(preferences)
	auto_graphics.configure(graphics_requested)
	_apply_auto_visual_profile()

func _apply_auto_visual_profile()->void:
	# Only the existing visual quality path; the selected ceiling stays in
	# graphics_requested and device settings, never overwritten by observation.
	graphics_preferences=auto_graphics.effective_preferences()
	if is_inside_tree() and camera!=null and living!=null:
		Graphics.apply_preferences(graphics_preferences,get_viewport(),camera,living.presenter)
		if _is_virtual_world() and world.virtual_contract() in [VirtualCoordinates.CONTRACT,VirtualCoordinates.PLAY_CONTRACT]:
			living.presenter.set_detail_limit(mini(living.presenter.max_near,6))
	_refresh_water_materials()
	if sky_environment!=null:world_effects.reset(sky_environment,animated_water_material);last_solar_tick=-1
	TerrainPresentation.apply_quality(material,graphics_preferences.profile)
	if is_inside_tree():_refresh_terrain_detail();_refresh_virtual_skirt_visibility()
	if is_inside_tree():_refresh_vegetation_lod(Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M)))
	_update_close_wildlife_inspection()

# Close art is opt-in via both explicit Detail preference and actual
# high effective quality, a close zoom, and the current visible asset card.
func _update_close_wildlife_inspection()->void:
	if living==null:return
	var id:=""
	if graphics_requested.profile=="high" and graphics_preferences.profile=="high" and zoom<=55.0 and not map_open and worker==null and is_instance_valid(profile_panel) and profile_panel.is_visible_in_tree():
		id=str(profile_panel.current.get("instance_id",""))
	living.set_close_inspection(id,Vector2(target.x,target.z))

func _observe_auto_quality(now_us:int,eligible:bool)->void:
	if auto_graphics.sample(now_us,eligible):_apply_auto_visual_profile()

func _auto_quality_eligible()->bool:
	if not _graphics_focused or worker!=null or chunk_worker!=null or map_open or workshop_save!="" or not pending.is_empty() or not terrain_detail_pending.is_empty() or not decoration_queue.is_empty() or not pack_requests.is_empty():return false
	if living==null or not living.ready_for_life or living.focus_job!=null or workshop==null or not workshop.ready or chunks.is_empty():return false
	if (is_instance_valid(leave_dialog) and leave_dialog.visible) or (is_instance_valid(recovery_dialog) and recovery_dialog.visible) or (is_instance_valid(repair_dialog) and repair_dialog.visible):return false
	return hud_layout==null or not hud_layout.frame_observation.running

func set_requested_world(seed:int,restore:bool)->void:
	# Controller configures this before adding the scene to the tree.
	if is_inside_tree():return
	requested_start_seed=seed;requested_restore=restore;menu_managed=true
## Development-only interactive world inspection, not game implementation.
const World=preload("res://planet_world.gd")
const Living=preload("res://game/scripts/living_world.gd")
const Motion=preload("res://vegetation_motion.gd")
const FloraLod=preload("res://game/scripts/vegetation_lod_policy.gd")
const Solar=preload("res://game/scripts/solar_presentation.gd")
var sun_light:DirectionalLight3D
var sky_environment:Environment
const WorldEffects=preload("res://game/scripts/world_effects.gd")
var world_effects=WorldEffects.new()
var last_solar_tick:=-1
var last_solar_target:=Vector3(INF,INF,INF)
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const ResourceVisuals=preload("res://game/scripts/resource_visuals.gd")
const Pick=preload("res://game/scripts/asset_pick.gd")
const ProductionCatalog=preload("res://production_catalog.gd")
const IndependentSession=preload("res://game/scripts/independent_session.gd")
const ConstructionPanel=preload("res://game/scripts/construction_panel.gd")
const CultivationPanel=preload("res://game/scripts/cultivation_panel.gd")
var cultivation_panel
var haul_panel
var planning_panel
var planning_coverage_mesh
var haul_presenter
var haul_last_refresh:=-1000
var haul_last_anchor:Array=[]
const CultivationProjection=preload("res://game/scripts/cultivation_projection.gd")
var cultivation_projection
var cultivation_last_refresh:=-1000
const SiteFootprint=preload("res://game/scripts/site_footprint_preview.gd")
var site_footprint
const BuildingPresenter=preload("res://game/scripts/building_presenter.gd")
const RecipeBook=preload("res://game/scripts/recipe_book_panel.gd")
const GatherPanel=preload("res://game/scripts/nearby_gather_panel.gd")
const AtlasPanel=preload("res://game/scripts/planet_atlas_panel.gd")
const OverviewMap=preload("res://game/scripts/planet_overview_map.gd")
var atlas_panel
var gather_panel
var pending_discovery:=false
var pending_loose:=""
var recipe_book
var workshop
var construction_panel
var build_catalog
var building_presenter
const SettlerView=preload("res://game/scripts/settler_view.gd")
var settler_view:SettlerView
var settler_refresh:=0.0
const CampPlacement=preload("res://game/ui/camp_placement.gd")
var camp_picker:CampPlacement
var _choose_camp:=false
var _suggested_camp:Array=[]
var _camp_preview_key:Array=[]
var _starting_speed:=0.0

# Only player-initiated new worlds enter the placement step. Direct scene
# previews, development fixtures and existing saves keep their own startup.
func request_camp_placement()->void:
	if not is_inside_tree() and not requested_restore:_choose_camp=true

var workshop_status:Label
const READOUT_PERIOD_MS:=250
var _readout_last_ms:=-READOUT_PERIOD_MS
var _readout_updates:=0
var workshop_button:Button
var workshop_save:=""
var _development_fixture_mode:=false
var recovery_dialog:ConfirmationDialog
var repair_dialog:ConfirmationDialog
var pending_gather:Dictionary={}
var selected_natural_id:=""
var workshop_dirty:=true
var _needs_revision:=0
var _needs_cache_key:Array=[]
var _needs_cache:Dictionary={}
var _economy_ledger=preload("res://game/scripts/economy_ledger_view.gd").new()
var workshop_view_wait:=false
var workshop_last_day:=-1
var ui_root:Control
const HUDLayout=preload("res://game/scripts/world_hud_layout.gd")
var hud_layout

var profile_catalog
var profile_panel
const CameraGestures=preload("res://game/scripts/camera_gestures.gd")
var _camera_gestures=CameraGestures.new()
var _plot_pointer:=-2 # -2 none, -1 physical mouse, otherwise touch index
var _camera_input_dirty:=false
var last_pick_ms:=-1000
const MIN_CITY_ZOOM:=5.0
const FOLLOW_START_ZOOM:=12.0
var followed_citizen_id:=""
var _follow_profile_day:=-1
var _follow_profile_owner:=0
var follow_button:Button
var _follow_stream_target:=Vector3(INF,INF,INF)
var _follow_caption:=""


var living
var motion=Motion.new()
var flora_lod=FloraLod.new()
var _flora_lod_focus:=Vector2i.ZERO
var _flora_lod_profile:=""
var _flora_lod_groups:Dictionary={}
var _flora_lod_swaps:Dictionary={}
var _flora_lod_missing:Dictionary={}
var _prefer_flora_swap:=true
var wind_cache:Dictionary={}
var chunk_natural:Dictionary={}
var plant_chunks:Dictionary={}
var dirty_chunks:Dictionary={}
var falling_nodes:Array[Dictionary]=[]
var life_label:Label
var vegetation_bindings:Dictionary={}
var world:=World.new()
var chunks:Dictionary={}
var pending:Array[Vector2i]=[]
var camera:Camera3D
var label:Label
var map:OverviewMap
var target:=Vector3.ZERO
var zoom:=260.0
var material:=TerrainPresentation.create()
var water_material:=StandardMaterial3D.new()
const WaterSurfaceShader=preload("res://water_surface.gdshader")
var animated_water_material:=ShaderMaterial.new()
var binds:Dictionary={}
var meshes:Dictionary={}
var pack_cache:Dictionary={}
var day:=180
var map_open:=false
var worker:Thread
var chunk_worker:Thread
var stream_revision:=0
var job_revision:=-1
var job_cell:=Vector2i.ZERO
var job_detail_only:=false
var terrain_detail_pending:Array[Vector2i]=[]
var max_terrain_detail_apply_ms:=0
var needed_cells:Array[Vector2i]=[]
var max_chunk_apply_ms:=0
var _decoration_cold_work:=false
var _chunk_publish_waited:=false
var chunk_publish_deferrals:=0
var max_decoration_apply_ms:=0
var decoration_queue:Array[Dictionary]=[]
var pack_requests:Dictionary={}
var pack_failures:Dictionary={}
var new_button:Button
var generation_seed:=0
# Materialized data has a single owner; the loader reports real milestones.
var _startup_mutex:=Mutex.new()
var _startup_worker_phase:="Preparing terrain"
var _startup_error:=""
var _startup_restore_requested:=false
var _startup_calendar_held:=false
var _world_settings_open:=false
var _settings_input_flags:=Vector2i.ZERO
var _settings_ui_visible:=false

func begin_world_settings()->bool:
	if _world_settings_open or _startup_calendar_held or not menu_managed or not is_instance_valid(living) or not living.ready_for_life or worker!=null or living.focus_job!=null or not is_instance_valid(ui_root):return false
	_world_settings_open=true
	# Real calendar gate, not a new speed option. The selected speed and
	# accumulated game-time credit are not overwritten, including pause.
	living.startup_calendar_held=true
	if is_instance_valid(settler_view):settler_view.set_simulation_speed(0.0)
	_settings_input_flags=Vector2i(int(is_processing_input()),int(is_processing_unhandled_input()))
	set_process_input(false);set_process_unhandled_input(false)
	if _plot_pointer!=-2:_cancel_stale_plot_drag(_plot_pointer)
	_area_pointer=-2 # Release a stale drag without enqueueing its draft area.
	_camera_gestures.reset(true)
	if is_instance_valid(map):map.cancel_contacts()
	if hud_layout!=null:hud_layout.interrupt_observation()
	auto_graphics.reset_observation()
	_settings_ui_visible=ui_root.visible;ui_root.hide()
	return true

func end_world_settings()->void:
	if not _world_settings_open:return
	_world_settings_open=false
	if is_instance_valid(living):living.startup_calendar_held=_startup_calendar_held
	set_process_input(bool(_settings_input_flags.x));set_process_unhandled_input(bool(_settings_input_flags.y))
	if is_instance_valid(ui_root):ui_root.visible=_settings_ui_visible
	auto_graphics.reset_observation()
	if hud_layout!=null:hud_layout._queue_layout()

func set_startup_calendar_held(active:bool)->void:
	# Called only by the actual world-entry controller; not a persistent
	# player setting, never changes the selected simulation speed or credit.
	_startup_calendar_held=active
	if is_instance_valid(living):living.startup_calendar_held=active or _world_settings_open

var _startup_restore_handled:=false
var _startup_begin_ms:=0
const STARTUP_DEADLINE_MS:=240000
func _startup_set_worker_phase(phase:String)->void:
	_startup_mutex.lock();_startup_worker_phase=phase;_startup_mutex.unlock()
func _startup_get_worker_phase()->String:
	_startup_mutex.lock();var phase:=_startup_worker_phase;_startup_mutex.unlock()
	return phase
func _startup_citizen_counts()->Dictionary:
	# The initial view never materializes all citizens: inspect only actual
	# ≤64 local presentation targets and the existing authored LOD policy.
	if workshop==null or workshop.camp==null:return {"expected":0,"published":0,"bound":true}
	if settler_view==null or settler_view._camp_id!=workshop.camp.get_instance_id():return {"expected":0,"published":0,"bound":false}
	var expected:=0
	var failed_required:=0
	for i in mini(settler_view._targets.size(),SettlerView.V1_INSTANCE_CAP):
		var distance:float=settler_view._targets[i].pos.distance_to(target)
		var want:bool=(zoom<=215.0 and distance<=SettlerView.LIMIT_M) or (settler_view._v1_enabled and zoom<=SettlerView.V1_CROWD_ZOOM and distance<=SettlerView.V1_CROWD_DISTANCE)
		if want:
			expected+=1
			if settler_view._failed.has(i):failed_required+=1
	var visible:Dictionary=settler_view.v1_metrics()
	return {"expected":expected,"published":int(visible.individual_actors)+int(visible.crowd_instances),"bound":true,"failed_required":failed_required}
func startup_loading_snapshot()->Dictionary:
	if not _startup_error.is_empty():return {"failed":true,"detail":_startup_error}
	if worker!=null:return {"title":_startup_get_worker_phase(),"detail":"Preparing the selected seed and verified data offline."}
	if _startup_begin_ms>0 and Time.get_ticks_msec()-_startup_begin_ms>STARTUP_DEADLINE_MS:
		return {"failed":true,"detail":"The initial local view did not finish. Try again or return to the menu. Your saved files were not replaced."}
	if _startup_restore_requested and not _startup_restore_handled:
		return {"title":"Restoring your settlement…","detail":"Waiting for the validated save and local simulation boundary."}
	if _startup_restore_handled and is_instance_valid(recovery_dialog) and recovery_dialog.visible:
		# Explicit recovery choice belongs to the original real recovery UI.
		return {"ready":true}
	var total:=needed_cells.size()
	var count:=chunks.size()
	var owners_ready:bool=workshop!=null and workshop.ready and living!=null and living.ready_for_life and living.focus_job==null and living.requested.is_empty()
	# Actual first-view mesh count; do not confuse 12km with loading the full world.
	var terrain_ready:=total>0 and count>=total and pending.is_empty()
	if not terrain_ready:
		return {"title":"Streaming local terrain…","detail":"%d / %d local chunks published."%[count,total],"fraction":float(count)/float(total) if total>0 and count<total else -1.0}
	if _is_virtual_world() and virtual_horizon!=null:
		var coarse:Dictionary=virtual_horizon.metrics()
		# At close settlement zoom all base detail chunks are already present.
		# One nearest coarse sector suffices behind them; a saved distant
		# camera requests its complete bounded coarse window.
		var coarse_needed:int=int(coarse.coarse_requested) if zoom>=500.0 else mini(1,int(coarse.coarse_requested))
		if int(coarse.coarse_loaded)<coarse_needed:
			return {"title":"Preparing the surrounding view…","detail":"%d / %d needed terrain sectors."%[int(coarse.coarse_loaded),coarse_needed],"fraction":float(coarse.coarse_loaded)/float(coarse_needed)}
	# Scenery streaming still uses its normal bounded queue. Only currently
	# visible local groups hold the curtain; far decoration/optional LOD
	# upgrades do not. Missing decor has the existing safe terrain fallback.
	var center:=Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M))
	var visible_ring:=clampi(ceili(zoom*1.25/World.CHUNK_M),0,2)
	var local_groups:=0
	for q in decoration_queue:
		var d:Vector2i=q.cell-center
		if q.revision==stream_revision and maxi(absi(d.x),absi(d.y))<=visible_ring and not pack_failures.has(str(binds.get(q.id,""))):local_groups+=1
	if local_groups>0:
		return {"title":"Placing local scenery…","detail":"%d visible-area decoration groups remaining."%local_groups}
	if not owners_ready:return {"title":"Preparing local life…","detail":"Waiting for the actual settlement and ecology boundary."}
	var animal_expected:int=mini(living.actor_snapshots.size(),living.presenter.max_entities)
	var animal_published:int=living.placed_animals
	# Wildlife is optional presentation; a missing ambient animal pack
	# must not strand a valid settlement. Its existing failed-pack receipt
	# remains available for diagnostics. Pending real requests still settle.
	if not living.presenter._pending_packs.is_empty() or (animal_published<animal_expected and living.presenter._failed_packs.is_empty()):
		return {"title":"Publishing nearby wildlife…","detail":"%d / %d local animals rendered."%[animal_published,animal_expected],"fraction":float(animal_published)/float(animal_expected) if animal_expected>0 and animal_published<animal_expected else -1.0}
	var citizens:=_startup_citizen_counts()
	if int(citizens.get("failed_required",0))>0:return {"failed":true,"detail":"A nearby resident could not be rendered from its required model. Your settlement save was not modified."}
	if not citizens.bound or int(citizens.published)<int(citizens.expected):
		return {"title":"Publishing nearby residents…","detail":"%d / %d eligible local citizens rendered."%[int(citizens.published),int(citizens.expected)],"fraction":float(citizens.published)/float(citizens.expected) if int(citizens.expected)>0 else -1.0}
	var hud_ready:bool=is_instance_valid(ui_root) and ui_root.is_visible_in_tree() and is_instance_valid(menu_button) and is_instance_valid(camera) and hud_layout!=null
	if not hud_ready:return {"title":"Preparing settlement controls…","detail":"Waiting for the actual interactive HUD."}
	return {"ready":true}

func enable_development_fixture_before_tree()->void:
	# Explicit host QA only. Not a player command, not serialized, no menu path.
	if not is_inside_tree():_development_fixture_mode=true

func _ready()->void:
	auto_graphics.configure(graphics_requested)
	graphics_preferences=auto_graphics.effective_preferences()
	# Geography preparation is pure data on the worker for both initial seed
	# paths. Build only the selected world; never materialize a temporary
	# reference atlas/workshop when entering a different seed.
	TerrainPresentation.apply_quality(material,graphics_preferences.profile)
	_configure_water_materials()
	sun_light=DirectionalLight3D.new()
	sun_light.rotation_degrees=Vector3(-42,-36,0);sun_light.light_energy=1.15
	add_child(sun_light)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new();sky_environment=env.environment
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#a1c3d1")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#bfc8c1")
	env.environment.ambient_light_energy=0.75
	add_child(env)
	camera=Camera3D.new()
	camera.near=0.5;camera.far=2500.0;camera.fov=52
	add_child(camera);camera.current=true
	var layer:=CanvasLayer.new();add_child(layer)
	var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.theme=UITheme.create(false);layer.add_child(root);ui_root=root
	living=Living.new();living.startup_calendar_held=_startup_calendar_held;add_child(living);living.vegetation_changed.connect(_vegetation_changed);living.calendar_gate=_calendar_gate
	Graphics.apply_preferences(graphics_preferences,get_viewport(),camera,living.presenter)
	profile_catalog=Profiles.new(ProductionCatalog.new())
	building_presenter=BuildingPresenter.new();add_child(building_presenter)
	haul_presenter=HaulPresenter.new();add_child(haul_presenter)
	settler_view=SettlerView.new();add_child(settler_view)
	cultivation_projection=CultivationProjection.new();add_child(cultivation_projection)
	construction_panel=ConstructionPanel.new();root.add_child(construction_panel)
	construction_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	construction_panel.offset_left=-390;construction_panel.offset_right=-12;construction_panel.offset_top=142;construction_panel.offset_bottom=-12
	construction_panel.hide()
	site_footprint=SiteFootprint.new();add_child(site_footprint)
	site_footprint.presenter=building_presenter
	build_catalog=preload("res://game/ui/build_catalog.gd").new()
	build_catalog.configure(root,construction_panel)
	build_catalog.configure_research_shortcut(_build_card_research_gate,_open_build_card_research,_build_card_research_title)
	build_catalog.exterior_profiles=profile_catalog
	construction_panel.catalog=build_catalog
	build_catalog.preview_requested.connect(func(id:String):
		# Start at a useful inspection scale. The camera target remains the
		# exact chosen location. Normal pinch and drag controls stay active.
		var d:Dictionary=workshop.construction.definition(id) if construction_panel.survey.is_empty() else construction_panel.survey
		var art=preload("res://game/ui/colony_art.gd")
		var market_range:=art.market_preview_spec(id)
		var radius:=maxf(float(art.RANGES.get(id,0)),float(market_range.get("manual_reach",0.0)))
		zoom=clampf(maxf(maxf(d.site_width_m,d.site_depth_m)*3.5,radius*2.9),35,600)
		_camera_input_dirty=true)
	construction_panel.site_preview_changed.connect(_show_site_quote)
	construction_panel.stock_reference_requested.connect(_open_stock_reference)
	construction_panel.haul_requested.connect(func(_id):_open_haul_panel())
	construction_panel.supply_reference_requested.connect(_open_supply_reference)
	construction_panel.visibility_changed.connect(func():
		if not construction_panel.visible:site_footprint.clear())
	workshop_button=Button.new();workshop_button.text="Build & craft";workshop_button.position=Vector2(18,144);workshop_button.custom_minimum_size=Vector2(125,40);root.add_child(workshop_button);workshop_button.pressed.connect(_toggle_workshop)
	build_catalog.build_toggle=workshop_button
	build_catalog.camp_requested.connect(func():
		if worker!=null or workshop==null or workshop.camp==null:return
		zoom=38
		_jump(workshop.camp.point[0],workshop.camp.point[1]))
	workshop_status=Label.new();workshop_status.position=Vector2(445,153);workshop_status.add_theme_color_override("font_outline_color",UITheme.OUTLINE);workshop_status.add_theme_constant_override("outline_size",5);root.add_child(workshop_status)
	var world_icon_source=ResourceVisuals.new()
	recipe_book=RecipeBook.new(world_icon_source);root.add_child(recipe_book)
	recipe_book.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	recipe_book.offset_left=-430;recipe_book.offset_right=-12;recipe_book.offset_top=142;recipe_book.offset_bottom=-12
	recipe_book.asset_catalog=profile_catalog;recipe_book.bind(profile_catalog.production_catalog)
	recipe_book.bind_wildlife_observations(_wildlife_reference_rows)
	if workshop!=null and workshop.ready:recipe_book.bind_workshop(workshop.construction,workshop.production,_workshop_context)
	var guide:=Button.new();guide.text="World guide";guide.position=Vector2(158,144);guide.custom_minimum_size=Vector2(125,40);root.add_child(guide);guide.pressed.connect(_toggle_recipe_book)
	gather_panel=GatherPanel.new(world_icon_source);root.add_child(gather_panel)
	gather_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	gather_panel.offset_left=-420;gather_panel.offset_right=-12;gather_panel.offset_top=142;gather_panel.offset_bottom=-12
	gather_panel.collect_requested.connect(func(id):
		if pending_loose.is_empty():pending_loose=id)
	gather_panel.refresh_requested.connect(func():pending_discovery=true)
	recipe_book.gathering_requested.connect(func(id):
		if not pending_loose.is_empty() or map_open or workshop==null or not workshop.ready:return
		gather_panel.request_resource(id);pending_discovery=true;living.message="Finding nearby "+workshop.catalog.resource_name(id))
	recipe_book.recipe_workshop_requested.connect(func(instance_id,recipe_id):
		if map_open or workshop==null or not workshop.ready:return
		construction_panel.refresh()
		if construction_panel.select_building_instance(instance_id) and construction_panel.select_recipe(recipe_id):
			recipe_book.hide();gather_panel.hide();construction_panel.show())
	recipe_book.asset_transport_requested.connect(func(_id):_open_haul_panel())
	recipe_book.asset_build_requested.connect(func(id):
		if map_open or workshop==null or not workshop.ready or workshop.construction.definition(id).is_empty():return
		construction_panel.refresh()
		if construction_panel.select_building_definition(id):
			recipe_book.hide();gather_panel.hide();construction_panel.show()
			if not construction_panel._review_mode:construction_panel._toggle_review_mode()
			else:construction_panel._refresh_site())
	var nearby:=Button.new();nearby.text="Gather nearby";nearby.position=Vector2(298,144);nearby.custom_minimum_size=Vector2(137,40);root.add_child(nearby);nearby.pressed.connect(func():pending_discovery=true;living.message="Discovering reachable sources")
	cultivation_panel=CultivationPanel.new();root.add_child(cultivation_panel);cultivation_panel.bind(_cultivation_view,_workshop_command);cultivation_panel.area_control=_area_control if IndependentSession.Tiles.enabled(world) else Callable();cultivation_panel.hide()
	haul_panel=HaulPanel.new();root.add_child(haul_panel);haul_panel.bind(_haul_view,_haul_quote,_workshop_command);haul_panel.hide()
	var cultivate:=Button.new();cultivate.text="Cultivate";cultivate.custom_minimum_size=Vector2(115,40);root.add_child(cultivate);cultivate.pressed.connect(_toggle_cultivation)
	profile_panel=ProfilePanel.new(world_icon_source);root.add_child(profile_panel);profile_panel.reference_requested.connect(_open_asset_reference)
	profile_panel.visibility_changed.connect(_update_close_wildlife_inspection)
	follow_button=Button.new();follow_button.name="StopCitizenFollow"
	follow_button.custom_minimum_size=Vector2(120,48);follow_button.text="Stop follow";follow_button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	follow_button.pressed.connect(_stop_citizen_follow);root.add_child(follow_button);follow_button.hide()

	var vb=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	if vb is Dictionary:vegetation_bindings=vb
	label=Label.new();label.position=Vector2(18,12);label.add_theme_font_size_override("font_size",18);label.add_theme_color_override("font_color",Color.WHITE);label.add_theme_color_override("font_outline_color",UITheme.OUTLINE);label.add_theme_constant_override("outline_size",6);root.add_child(label)
	var globe:=Button.new();globe.text="Planet map";globe.position=Vector2(18,76);root.add_child(globe);globe.pressed.connect(_toggle_map)
	new_button=Button.new();new_button.text="New planet";new_button.position=Vector2(284,76);root.add_child(new_button);new_button.pressed.connect(_start_new)
	new_button.visible=not menu_managed
	var seasons:=Button.new();seasons.text="+91 days";seasons.position=Vector2(148,76);root.add_child(seasons);seasons.pressed.connect(_season)
	var cut:=Button.new();cut.text="Cut tree";cut.position=Vector2(405,76);root.add_child(cut);cut.pressed.connect(_queue_nearest_tree)
	var save_life:=Button.new();save_life.text="Save world";save_life.position=Vector2(505,76);root.add_child(save_life);save_life.pressed.connect(_queue_world_save)
	var restore_life:=Button.new();restore_life.text="Load world";restore_life.position=Vector2(605,76);root.add_child(restore_life);restore_life.pressed.connect(func():workshop_save="restore")
	recovery_dialog=ConfirmationDialog.new();recovery_dialog.title="Recover previous world?";recovery_dialog.dialog_text="The current world could not be validated. Restore the verified previous generation? The damaged current file will remain preserved.";root.add_child(recovery_dialog)
	recovery_dialog.get_ok_button().text="Restore previous";recovery_dialog.confirmed.connect(func():recovery_dialog.hide();workshop_save="restore_previous")
	repair_dialog=ConfirmationDialog.new();repair_dialog.title="Save recovered world?";repair_dialog.dialog_text="This explicitly replaces the damaged current save. The previous generation and quarantined damaged bytes are preserved.";root.add_child(repair_dialog)
	repair_dialog.get_ok_button().text="Save recovered";repair_dialog.confirmed.connect(func():repair_dialog.hide();workshop_save="save_recovered")
	var days:=Button.new();days.text="+30 days";days.position=Vector2(710,76);root.add_child(days);days.pressed.connect(func():living.request_days(30))
	var year:=Button.new();year.text="+1 year";year.position=Vector2(825,76);root.add_child(year);year.pressed.connect(func():living.request_days(365))
	life_label=Label.new();life_label.position=Vector2(18,112);life_label.add_theme_color_override("font_outline_color",UITheme.OUTLINE);life_label.add_theme_constant_override("outline_size",5);root.add_child(life_label)
	if menu_managed:
		menu_button=Button.new();menu_button.text="Menu";menu_button.position=Vector2(884,12);menu_button.custom_minimum_size=Vector2(60,42);root.add_child(menu_button)
		leave_dialog=ConfirmationDialog.new();leave_dialog.title="Return to menu?";leave_dialog.dialog_text="Unsaved progress will be lost. Save world before leaving if you want to keep the current state.";root.add_child(leave_dialog)
		menu_button.pressed.connect(func():
			if worker==null and living.focus_job==null:leave_dialog.popup_centered())
		leave_dialog.confirmed.connect(func():
			if worker==null:world_return.emit())
	var clock_bar:=HBoxContainer.new();clock_bar.position=Vector2(18,548);clock_bar.add_theme_constant_override("separation",8);root.add_child(clock_bar)
	clock_picker=OptionButton.new();clock_picker.custom_minimum_size=Vector2(128,42)
	for i in HUDLayout.SPEEDS.size():
		var speed:float=HUDLayout.SPEEDS[i]
		clock_picker.add_item("Paused" if speed==0.0 else "%d×"%int(speed));clock_picker.set_item_metadata(i,speed)
	clock_picker.select(1);clock_bar.add_child(clock_picker)
	clock_picker.item_selected.connect(func(i):
		var speed:Variant=clock_picker.get_item_metadata(i)
		if (speed is int or speed is float) and speed in HUDLayout.CITY_SPEEDS:living.game_speed=float(speed))
	local_clock_label=Label.new();local_clock_label.add_theme_color_override("font_outline_color",UITheme.OUTLINE);local_clock_label.add_theme_constant_override("outline_size",5);clock_bar.add_child(local_clock_label)
	map=OverviewMap.new();map.position=Vector2(12,145);map.size=Vector2(490,245);map.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;map.stretch_mode=TextureRect.STRETCH_SCALE;map.visible=false;root.add_child(map);map.configure_toolbar(root)
	map.point_requested.connect(func(lat:float,lon:float):_atlas_locate("map",lat,lon,world.world_seed))
	map.close_requested.connect(_toggle_map)
	map.browser_visibility_requested.connect(func(show_browser:bool):
		if show_browser and not _is_virtual_world():atlas_panel.open_atlas()
		else:atlas_panel.hide()
		if hud_layout!=null:hud_layout._queue_layout())
	atlas_panel=AtlasPanel.new();root.add_child(atlas_panel);atlas_panel.locate_requested.connect(_atlas_locate);atlas_panel.atlas_closed.connect(func():map_open=false;map.visible=false;map.reset_browser())
	hud_layout=HUDLayout.new()
	hud_layout.configure(root,label,life_label,workshop_status,[globe,seasons,new_button,cut,save_life,restore_life,days,year],[workshop_button,guide,nearby,cultivate],menu_button,clock_bar,map,local_clock_label)
	if menu_managed:hud_layout.configure_city_settings(func():world_settings_requested.emit())
	hud_layout.configure_time(func():
		if living==null:return {}
		var completed_day:int=int(living.ecology.tick)/21600 if living.ecology!=null else 0
		return {"speed":living.game_speed,"day":completed_day,"message":living.message,"calendar_target":living.calendar_target,"calendar_pending":living.calendar_target>completed_day})
	hud_layout.configure_observation(_frame_observation_snapshot)
	hud_layout.configure_region_status(_visible_region_status)
	hud_layout.configure_needs(_settlement_needs_view,_open_needs_target,_city_clothing_distribution,_city_preventive_wash_priority,_city_vulnerable_ration_priority)
	hud_layout.configure_economy(_economy_view,_open_economy_target)
	hud_layout.configure_stocks(func():
		var values:Dictionary={}
		if workshop==null or not workshop.ready:return values
		for id in HUDLayout.STOCK_KEYS:values[id]=workshop.production.available(id)
		return values)
	for card in [[construction_panel,390.0],[recipe_book,430.0],[gather_panel,420.0],[profile_panel,365.0],[atlas_panel,444.0],[cultivation_panel,400.0],[haul_panel,430.0]]:hud_layout.register_card(card[0],card[1])
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/natural_asset_bindings.json"))
	for row in data:binds[row.id]=row.path.get_file()
	binds["PRS-000117"]="Gravemica_Cave_Exterior.glb"
	if _choose_camp and not _development_fixture_mode:
		_starting_speed=living.game_speed
		living.game_speed=0
		hud_layout.choosing_camp(true)
		camp_picker=CampPlacement.new()
		camp_picker.configure(root,_place_camp,_reset_camp_site)
		if requested_difficulty!="normal":camp_picker.heading.text=OpeningCamp.difficulty_name(requested_difficulty)+" · 30 settlers"
	generation_seed=requested_start_seed if requested_start_seed!=0 else World.SEED
	new_button.disabled=true
	label.text="Preparing seamless virtual world…" if requested_virtual else ("Loading reference planet offline…" if generation_seed==World.SEED else "Preparing archived geography…")
	_startup_restore_requested=requested_restore
	_startup_begin_ms=Time.get_ticks_msec()
	worker=Thread.new()
	if worker.start(_prepare_world_start.bind(generation_seed,requested_restore,profile_catalog.production_catalog))!=OK:
		worker=null;new_button.disabled=false
		label.text="Could not start world preparation. Return to the menu and try again."
		_startup_error=label.text

func _initial_focus()->void:
	if _is_virtual_world():
		# Optional exact suggested starts never grant or reserve anything.
		# Real camp validation is repeated, and any failed witness falls back
		# to the ordinary bounded seeded search. Saved camera is unchanged.
		if camp_picker!=null and not requested_restore:
			if not _requested_start_site.is_empty():
				var chosen:Array=SetupPreview.resolve_site(world,_requested_start_site)
				_requested_start_site.clear()
				if not chosen.is_empty() and _camp_candidate(chosen):
					zoom=38
					_jump(chosen[0],chosen[1])
					return
				push_warning("Selected preview site did not match generated terrain; choose a legal camp site.")
			var suggested:Array=StartPresets.point(world)
			if not suggested.is_empty() and _camp_candidate(suggested):
				zoom=38
				_jump(suggested[0],suggested[1])
				return
		# Fixed bounded spiral samples of the actual new seed. No reliance on
		# the legacy global profile/feature arrays. Camp uses real site approval.
		var found:=false
		var fallback:Array=[]
		for radius in range(0,46):
			for phase in range(24 if radius>0 else 1):
				var angle:=phase*TAU/24.0
				var x:=float(world.side_length_m)*.5+float(radius)*10000.0*cos(angle)
				var z:=float(world.side_length_m)*.5+float(radius)*10000.0*sin(angle)
				var p:Array=world.from_global_meters(x,z)
				var sample:Dictionary=world.sample(p[0],p[1],180)
				if sample.water!="none":continue
				if not world.assess_site(p[0],p[1],14.0,180).result=="suitable":continue
				if fallback.is_empty() and (camp_picker==null or _camp_candidate(p)):fallback=p
				if sample.biome not in [2,3] or sample.moisture<.38:continue
				var eligible:Array=world.habitat.flora_eligible(sample.vegetation_pool,sample,p[0])
				var trees:=false
				for plant_id in eligible:
					if vegetation_bindings.get("PLT-%06d"%int(plant_id),{}).get("can_fell",false):trees=true;break
				if trees and (camp_picker==null or _camp_candidate(p)):
					if camp_picker!=null:zoom=38
					_jump(p[0],p[1]);found=true;break
			if found:return
		if not fallback.is_empty():
			if camp_picker!=null:zoom=38
			_jump(fallback[0],fallback[1]);return
		_jump(0.0,0.0);return
	# Deterministically choose an actual eligible wooded habitat, not merely a
	# macro biome label. This gives the living preview an honest tree fixture.
	var found:=false
	var settle:bool=camp_picker!=null and workshop!=null and workshop.ready
	for i in range(world.environment.provinces.size()):
		if world.environment.provinces[i] not in [6,42,44]:continue
		var p:=world.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:=world.sample(p[0],p[1],180)
		if sample.water!="none":continue
		var eligible:Array=world.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,p[0])
		var trees:=false
		for plant_id in eligible:
			var id:="PLT-%06d"%int(plant_id)
			if vegetation_bindings.get(id,{}).get("can_fell",false):trees=true;break
		if trees:
			if settle and not _camp_candidate(p):continue
			if settle:zoom=38
			_jump(p[0],p[1]);found=true;break
	if not found:
		if settle:
			for i in 256:
				var at:=int(i*world.environment.provinces.size()/256)
				var cell:=world.center(Vector2i(at%World.WIDTH,at/World.WIDTH))
				if _camp_candidate(cell):
					zoom=38
					_jump(cell[0],cell[1])
					return
		_jump(.18,.4)

func _camp_candidate(point:Array)->bool:
	if not IndependentSession.Camp.site(world,point[0],point[1]).is_empty():return false
	_suggested_camp=point.duplicate()
	return true

func _reset_camp_site()->void:
	if camp_picker==null or map_open or _suggested_camp.is_empty():return
	zoom=38
	_jump(_suggested_camp[0],_suggested_camp[1])

func _preview_camp()->void:
	camp_picker.visible=not map_open
	if map_open or worker!=null or world.atlas.is_empty() or workshop==null or not workshop.ready:return
	var cell:=Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M))
	var ready:bool=chunks.has(cell) and living.ready_for_life and living.focus_job==null and living.requested.is_empty()
	var key:=[world.anchor_lat,world.anchor_lon,target,ready,zoom<90]
	if key==_camp_preview_key:return
	_camp_preview_key=key
	var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	var issue:=IndependentSession.Camp.site(world,ll[0],ll[1])
	if not ready:issue="Preparing terrain…"
	camp_picker.display(issue)
	camp_picker.reset_site.disabled=_suggested_camp.is_empty()
	var status:="pending" if not ready else ("suitable" if issue.is_empty() else "prohibited")
	site_footprint.show_quote(world,{"lat":ll[0],"lon":ll[1],"width_m":18.0,"depth_m":18.0,"orientation_deg":0,"status":status},day)
	site_footprint.orientation_marker.hide()
	settler_view.preview_fire(target,issue.is_empty(),zoom)

func _place_camp()->void:
	if camp_picker==null or map_open or worker!=null or workshop==null:return
	_flush_camera_input()
	_preview_camp()
	if camp_picker.confirm.disabled:return
	var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	if not workshop.found_camp(ll[0],ll[1],requested_difficulty,true):
		camp_picker.display("Cannot settle here. Try another site.")
		return
	if virtual_regions!=null:
		var point:Array=world.global_meters(ll[0],ll[1])
		var region:=VirtualCoordinates.region(point[0],point[1],world.side_length_m)
		# Population is the real camp roster. Its construction and inventory
		# remain owned by IndependentSession, even when the camera leaves.
		if virtual_regions.register_region(region,workshop.camp.residents.size()):
			virtual_regions.claim_active(region)
	camp_picker.hide()
	camp_picker.queue_free()
	camp_picker=null
	_refresh_virtual_benchmark_visibility()
	site_footprint.clear()
	_camera_gestures.reset()
	# A modestly closer initial city view preserves the selected site and all gesture limits.
	zoom=30.0
	_camera_input_dirty=true
	living.game_speed=_starting_speed
	living.message="30 settlers arrived at the settlement marker"
	if city_journal!=null:city_journal.observe_calendar(0,workshop.camp.residents.size(),"")
	hud_layout.choosing_camp(false)
	hud_layout._refresh_stocks()
	workshop_dirty=true
	settler_refresh=0
	building_presenter.bind_lighting(workshop.lighting)
	settler_view.begin_arrival(world,workshop.camp,workshop.construction,target,zoom,str(graphics_preferences.profile))

func _toggle_map()->void:
	_hide_planning_panel()
	_stop_citizen_follow()
	if haul_panel!=null:haul_panel.hide()
	_camera_gestures.reset()
	if map_open:
		map_open=false;map.visible=false;map.reset_browser()
		if atlas_panel!=null:atlas_panel.close_atlas()
		_refresh_virtual_benchmark_visibility()
		return
	if worker!=null or world.atlas.is_empty():return
	var current:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	map.set_world_view(current[0],current[1]);map_open=true;map.visible=true
	if profile_panel!=null:profile_panel.close_profile()
	if construction_panel!=null:construction_panel.hide()
	if recipe_book!=null:recipe_book.hide()
	if gather_panel!=null:gather_panel.hide()
	if cultivation_panel!=null:cultivation_panel.hide()
	if _is_virtual_world():
		map._toggle_expanded()
	elif atlas_panel!=null:atlas_panel.open_atlas()
	_refresh_virtual_benchmark_visibility()

func _atlas_locate(_key:String,lat:float,lon:float,seed:int)->void:
	if worker!=null or world.atlas.is_empty() or living.focus_job!=null or seed!=world.world_seed:return
	_jump(lat,lon)
	if map_open:_toggle_map()

func _season()->void:
	if living!=null:living.request_days(91)

func _jump(lat:float,lon:float,keep_gesture:bool=false)->void:
	_hide_planning_panel()
	_stop_citizen_follow()
	if haul_panel!=null:haul_panel.hide()
	if site_footprint!=null:site_footprint.clear()
	_camp_preview_key.clear()
	if cultivation_panel!=null:cultivation_panel.hide()
	if cultivation_projection!=null:cultivation_projection.clear_view()
	cultivation_last_refresh=-1000
	_camera_input_dirty=false
	if not keep_gesture:_camera_gestures.reset()
	stream_revision+=1
	_chunk_publish_waited=false
	last_solar_tick=-1
	world_effects.reset(sky_environment,animated_water_material)
	workshop_dirty=true
	if profile_panel!=null:profile_panel.close_profile()
	for node in chunks.values():node.queue_free()
	chunks.clear();pending.clear();terrain_detail_pending.clear();decoration_queue.clear();chunk_natural.clear();plant_chunks.clear();dirty_chunks.clear();falling_nodes.clear()
	_flora_lod_groups.clear();_flora_lod_swaps.clear()
	if living!=null:living.clear_watches();living.reset_visual_focus()
	# Mesh resource caches are bounded to the current biome; no global asset residency.
	meshes.clear();pack_cache.clear();wind_cache.clear()
	if _is_virtual_world():
		var point:Array=world.global_meters(lat,lon)
		var safe:=VirtualCoordinates.bound_meters(point[0],point[1],world.side_length_m)
		var geo:Array=world.from_global_meters(safe[0],safe[1])
		lat=geo[0];lon=geo[1]
	world.set_anchor(lat,lon);target=Vector3.ZERO
	if _is_virtual_world():
		var local:Array=world.local_xy(lat,lon)
		target=Vector3(local[0],float(world.sample(lat,lon,day).height),local[1])
	settler_refresh=0.0
	_update_surface_phase(lat,lon)
	if living!=null:living.focus(world,lat,lon)
	_update_camera();_schedule()

func _update_surface_phase(lat:float,lon:float)->void:
	if _is_virtual_world():
		var x:float=world.origin_chunk.x*World.CHUNK_M
		var z:float=world.origin_chunk.y*World.CHUNK_M
		TerrainPresentation.apply_virtual_anchor(material,world.world_seed,x,z)
		animated_water_material.set_shader_parameter("origin_wave_a",fposmod(x*.69+z*.28,TAU))
		animated_water_material.set_shader_parameter("origin_wave_b",fposmod(-x*.23+z*.47,TAU))
	else:
		TerrainPresentation.apply_anchor(material,world.world_seed,lat,lon,World.RADIUS_M)
		animated_water_material.set_shader_parameter("origin_wave_a",0.0)
		animated_water_material.set_shader_parameter("origin_wave_b",0.0)

var _city_temperature:String="—"
# Last actual camera-local climate/vegetation sample, shared with visual
# sky and HUD. Audio never performs a new world/terrain survey.
var _audio_surface:Dictionary={}
var _audio_daylight:=false

func local_audio_context()->Dictionary:
	# Called at most once every 1.2 real seconds by the single scene
	# audio owner. No background region, full citizen or world scan.
	if not is_visible_in_tree() or map_open or camp_picker!=null or worker!=null or zoom>220 or _audio_surface.is_empty() or chunks.is_empty() or living==null or not living.ready_for_life or living.focus_job!=null:
		return {}
	var climate:Dictionary=_audio_surface.get("climate",{})
	var rain:=float(climate.get("precipitation_mm_day",0.0))
	var wind:=float(climate.get("wind_m_s",0.0))
	var storm:=bool(climate.get("storm",false))
	var wet:=rain>3.0 and not bool(climate.get("freeze",false))
	var weather:="rain" if wet else "wind" if wind>5.0 or storm else ""
	var weather_volume:=clampf(rain/22.0,.12,.72) if wet else clampf(wind/14.0,.12,.6) if weather=="wind" else 0.0
	var birds:=0.0
	# Forest is witnessed by the same actual rendered terrain and climate.
	# A generic forest bed is not an individual animal action or spawn.
	var forest:=int(_audio_surface.get("forest_id",0))>0 or int(_audio_surface.get("biome",-1)) in [1,2,3]
	if forest and _audio_daylight and not storm and not wet:birds=.38
	# A nearby rendered wild bird can also give low background chirps in
	# open terrain; no claim it is vocalising, and no fabricated animal.
	if _audio_daylight and not storm and not wet and living.presenter!=null:
		for row in living.presenter.inspection_candidates():
			if str(row.get("adult","")) in ["FAU-000061","FAU-000063","FAU-000064","FAU-000065","FAU-000066"] and (row.transform.origin-target).length_squared()<14400.0:
				birds=.58;break
	var people:=0
	# Bounded published resident instances only, not the settlement's
	# off-window population. No dialogues or individual speech content.
	if settler_view!=null and zoom<=160:
		for row in settler_view.inspection_candidates():
			if (row.transform.origin-target).length_squared()<10000.0:people+=1
	var crowd:=clampf(float(people-4)/20.0,0.0,.65) if people>=5 else 0.0
	var work:Dictionary={}
	# Actual near visible construction changes only. Presentation snapshots
	# compare cumulative paid labor, not a requested crew or assumed event.
	# Work is sampled at a settled simulation boundary to avoid partial data.
	if zoom<=160 and building_presenter!=null and workshop!=null and workshop.ready and workshop.synchronized(_current_game_day()):
		for row in building_presenter.inspection_candidates():
			if (row.transform.origin-target).length_squared()>14400.0:continue
			var p:Dictionary=workshop.construction.progress(str(row.id))
			if not p.is_empty() and p.get("status","") in ["planned","building","complete"]:
				work[str(row.id)]=int(p.get("labor_done",0))
	var water_volume:=LocalWaterAudio.volume(_audio_surface,to_global(target),chunks) if weather.is_empty() else 0.0
	return {"ready":true,"birds":birds,"crowd":crowd,"weather":weather,"weather_volume":weather_volume,"water_volume":water_volume,"work":work,"paused":_startup_calendar_held or _world_settings_open or living.game_speed<=0.0}

func _update_camera(sampled_surface:Dictionary={})->void:
	if _is_virtual_world() and living!=null and living.has_method("set_virtual_view_zoom"):living.set_virtual_view_zoom(zoom)
	if _is_virtual_world():
		camera.far=maxf(2500.0,minf(render_window_km*1700.0,zoom*3.8+1500.0))
		camera.near=maxf(.5,zoom/2600.0)
	camera.position=target+Vector3(0,zoom*0.8,zoom*0.78)
	camera.look_at(target,Vector3.UP)
	var f:=world.local_sample(target.x,target.z,day) if sampled_surface.is_empty() else sampled_surface
	_audio_surface={"biome":f.get("biome",-1),"forest_id":f.get("forest_id",0),"climate":f.get("climate",{}).duplicate(),"water":f.get("water",""),"freshwater_distance_m":f.get("freshwater_distance_m",INF),"coast_distance_m":f.get("coast_distance_m",INF)}
	_city_temperature="%.1f"%float(f.temp)
	var title:String=World.BIOMES[f.biome]
	if f.ocean>0:title=world.features.oceans[f.ocean-1].name
	elif f.forest_id>0:title=world.features.forests[f.forest_id-1].name+" • "+title
	var area_text: String=("%d × %d km" % [int(world.side_length_m)/1000,int(world.side_length_m)/1000]) if _is_virtual_world() else "10,000,000,000,000 km² (legacy)"
	label.text="ORIGINFALL  •  %s  •  seed %s\n%s | %.1f°C | %s | %s | %s | chunks %d/%d"%[area_text,world.world_seed,Solar.weather(f.get("climate",{})).caption,f.temp,f.get("landform",title),f.season,f.get("soil_type","terrain"),chunks.size(),needed_cells.size()]

func _schedule()->void:
	var c:=Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M))
	var needed:Array[Vector2i]=[]
	for z in range(-2,3):
		for x in range(-2,3):
			var key:=c+Vector2i(x,z)
			if _is_virtual_world():
				var absolute:Vector2i=world.origin_chunk+key
				if absolute.x<0 or absolute.y<0 or absolute.x*World.CHUNK_M>=world.side_length_m or absolute.y*World.CHUNK_M>=world.side_length_m:continue
			needed.append(key)
	needed_cells=needed
	for key in chunks.keys():
		if key not in needed:
			_drop_flora_lod_chunk(key)
			chunks[key].queue_free();chunks.erase(key)
			for item in chunk_natural.get(key,[]):plant_chunks.erase(item.id)
			chunk_natural.erase(key);dirty_chunks.erase(key)
			if living!=null:living.unwatch_chunk(key)
	_refresh_virtual_skirt_visibility()
	pending.clear()
	for key in needed:
		if not chunks.has(key) and not (chunk_worker!=null and not job_detail_only and job_revision==stream_revision and key==job_cell):pending.append(key)
	pending.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))
	_refresh_vegetation_lod(c)
	_refresh_terrain_detail()
	workshop_dirty=true
	_sync_virtual_window()
	if living!=null:
		var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
		living.focus(world,ll[0],ll[1])

func _update_solar()->void:
	if living==null or living.ecology==null or living.focus_job!=null or sun_light==null:return
	var tick:int=living.render_solar_tick()
	var sampling_step:=1800 if _is_virtual_world() else 24
	if last_solar_tick>=0 and abs(tick-last_solar_tick)<sampling_step and last_solar_target.distance_to(target)<8:return
	last_solar_tick=tick;last_solar_target=target
	var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	# Actual camera-local sample, not last published life-focus weather. Reuse
	# this one bounded sample for camera HUD; no separate weather query/scan.
	var sampled:Dictionary=world.sample(ll[0],ll[1],180+tick/Solar.DAY_TICKS)
	var sky:=Solar.state(ll[0],ll[1],tick,sampled.get("climate",{}))
	_audio_daylight=float(sky.altitude_degrees)>0.0
	if building_presenter!=null and building_presenter.set_lighting_night(float(sky.altitude_degrees)<0.0):workshop_dirty=true
	day=int(sky.day)
	var light_position:Vector3=sky.direction*1000.0
	var axis:=Vector3.FORWARD if absf(sky.direction.y)>.99 else Vector3.UP
	sun_light.look_at_from_position(light_position,Vector3.ZERO,axis)
	sun_light.light_energy=float(sky.sun_energy);sun_light.light_color=sky.sun_color
	sky_environment.background_color=sky.sky
	if virtual_horizon!=null:virtual_horizon.set_sky_color(sky.sky)
	sky_environment.ambient_light_energy=float(sky.ambient_energy)
	sky_environment.ambient_light_color=sky.ambient_color
	world_effects.apply(graphics_preferences.profile,sky_environment,camera,animated_water_material,sky,sampled.get("climate",{}))
	if local_clock_label!=null:
		var hh:=floori(float(sky.local_hour));var mm:=floori((float(sky.local_hour)-hh)*60)
		local_clock_label.text="%02d:%02d local • game day %d"%[hh,mm,tick/21600]
	_update_camera(sampled)

func _frame_observation_snapshot()->Dictionary:
	var life_ready:bool=living!=null and living.ready_for_life and living.focus_job==null
	var detail_pending:=terrain_detail_pending.size()+(1 if chunk_worker!=null and job_detail_only else 0)
	return {"ready":worker==null and detail_pending==0 and life_ready and workshop!=null and workshop.ready and not chunks.is_empty(),"world_seed":str(world.world_seed),"quality":str(graphics_preferences.profile),"auto_quality":auto_graphics.enabled(),"quality_ceiling":auto_graphics.maximum_profile(),"fps_cap":int(graphics_preferences.fps_cap),"chunks":chunks.size(),"expected_chunks":needed_cells.size(),"pending_decorations":decoration_queue.size(),"pending_terrain_detail":detail_pending,"pending_natural_packs":pack_requests.size(),"rendered_animals":living.placed_animals if living!=null else 0,"animal_entities":living.ecology.entities.size() if life_ready else -1,"plant_entities":living.plants.plants.size() if life_ready else -1,"game_speed":living.game_speed if living!=null else 0.0,"map_open":map_open,"zoom":zoom}

# Match the 250ms HUD cadence; simulation updates retain the same authority.
func _refresh_readout_labels(now_ms:int,force:bool=false)->void:
	if not force and now_ms>=_readout_last_ms and now_ms-_readout_last_ms<READOUT_PERIOD_MS:return
	_readout_last_ms=now_ms;_readout_updates+=1
	if living!=null and is_instance_valid(life_label):
		var life_text:String=living.status_text()
		if life_label.text!=life_text:life_label.text=life_text
	if workshop!=null and workshop.ready and is_instance_valid(workshop_status) and workshop.last_error.is_empty():
		var text:="Manual workshop  •  Day %d  •  %d buildings"%[workshop.construction.current_day(),workshop.construction.instance_count()]
		if workshop.camp!=null:text="%s  •  %d settlers  •  %d buildings"%[workshop.current_era(),workshop.living_population(),workshop.camp.completed]
		if workshop.safety!=null:text+="  •  %d last-day safety staff"%workshop.safety.staff_count()
		if auto_graphics.enabled():text+="  •  "+auto_graphics.label()
		if workshop_status.text!=text:workshop_status.text=text

func _process(_delta:float)->void:
	if _world_settings_open:return
	_refresh_virtual_benchmark_visibility()
	if auto_graphics.enabled():_observe_auto_quality(Time.get_ticks_usec(),_auto_quality_eligible())
	_refresh_readout_labels(Time.get_ticks_msec())
	if hud_layout!=null:hud_layout.observe_frame()
	_camera_gestures.reconcile()
	_flush_camera_input()
	_update_close_wildlife_inspection()
	_update_solar()
	if camp_picker!=null:_preview_camp()
	else:_process_workshop()
	_city_journal_tick()
	if is_instance_valid(settler_view) and living!=null:settler_view.set_simulation_speed(living.effective_speed())
	if virtual_regions!=null and virtual_regions.day<_current_game_day():
		virtual_regions.advance_budgeted(_current_game_day(),128)
	settler_refresh-=_delta
	if worker==null and settler_view!=null and workshop!=null and workshop.ready and settler_refresh<=0:
		settler_refresh=.35
		# The survival owner supplies a render-only projection capped at the
		# display budget; gameplay still uses its full authoritative roster.
		var roster:Dictionary=workshop.survival.render_roster(SettlerView.V1_INSTANCE_CAP) if workshop.survival!=null else {}
		var work_visuals:Variant=null
		if workshop.careers!=null and workshop.careers.has_method("construction_visual_assignments"):
			work_visuals=workshop.careers.construction_visual_assignments(workshop.careers.last_day)
		settler_view.refresh(world,workshop.camp,workshop.construction,target,zoom,_startup_calendar_held or living.game_speed<=0,null,null,workshop.search_walks,roster,followed_citizen_id,str(graphics_preferences.profile),work_visuals)
	_update_citizen_follow()
	_update_vegetation_motion()
	if worker!=null:
		if not worker.is_alive():
			var generated:Variant=worker.wait_to_finish();worker=null;new_button.disabled=false
			# The same generation worker prepares the CPU map pixels. The
			# main/render thread only creates the texture after joining it.
			if generated is Dictionary and generated.get("recovery_required",false):
				label.text="This saved world uses archived geography or damaged metadata. Open the full recovery build. No files were changed."
				_startup_error=label.text
			elif generated is Dictionary and generated.get("world") is World and generated.get("map_image") is Image and not generated.map_image.is_empty():
				world=generated.world
				_setup_workshop(generated.get("prepared_workshop"))
				if workshop==null or not workshop.ready:
					_startup_error="The settlement catalog failed validation. Existing saves were not modified.";return
				if _is_virtual_world():
					if not _virtual_ready():
						world=World.new();workshop.ready=false
						label.text="V1 content stage incomplete: "+_virtual_setup_error+". No existing save was modified; return to the menu."
						_startup_error=label.text
						push_error("V1 startup rejected: "+_virtual_setup_error)
						return
				else:atlas_panel.bind_world(world)
				prepared_map_sha256=str(generated.get("map_sha256",""))
				map.texture=ImageTexture.create_from_image(generated.map_image);_initial_focus()
				if requested_restore:workshop_save="restore";requested_restore=false
			else:
				label.text="Could not prepare world. Your existing save and legacy source are unchanged. Return to menu."
				_startup_error=label.text
		return
	if world.atlas.is_empty():return
	# Cold pack/wind work and a new chunk upload used to accumulate in
	# the same frame. A finished valid chunk may wait at most one frame;
	# then give that upload exclusive optional-render work priority.
	var force_chunk:=_chunk_publish_waited and chunk_worker!=null and not chunk_worker.is_alive()
	if not force_chunk:
		_process_dirty_vegetation()
		_process_decorations()
		if _decoration_cold_work and chunk_worker!=null and not chunk_worker.is_alive() and job_revision==stream_revision and job_cell in needed_cells:
			_chunk_publish_waited=true;chunk_publish_deferrals+=1;return
	_chunk_publish_waited=false
	if chunk_worker!=null:
		if chunk_worker.is_alive():return
		var prepared=chunk_worker.wait_to_finish();chunk_worker=null
		if job_revision==stream_revision and job_cell in needed_cells:
			if job_detail_only:
				if chunks.has(job_cell) and _terrain_detail_wanted(job_cell):
					var began:=Time.get_ticks_msec()
					_apply_terrain_detail(job_cell,prepared)
					max_terrain_detail_apply_ms=maxi(max_terrain_detail_apply_ms,Time.get_ticks_msec()-began)
			elif not chunks.has(job_cell):
				var began:=Time.get_ticks_msec()
				_create_chunk(job_cell,prepared)
				max_chunk_apply_ms=maxi(max_chunk_apply_ms,Time.get_ticks_msec()-began)
				_update_camera()
	if not pending.is_empty():
		job_cell=pending.pop_front();job_revision=stream_revision;job_detail_only=false
		var snapshot=world.render_snapshot()
		chunk_worker=Thread.new()
		chunk_worker.start(_prepare.bind(snapshot,job_cell,day))
	elif not terrain_detail_pending.is_empty():
		# Share the existing single worker, and prioritize baseline streaming.
		var detail_cell:Vector2i=terrain_detail_pending.pop_front()
		if chunks.has(detail_cell) and _terrain_detail_wanted(detail_cell):
			job_cell=detail_cell;job_revision=stream_revision;job_detail_only=true
			var snapshot=world.render_snapshot()
			var base:Dictionary=chunks[detail_cell].get_meta("terrain_base_data")
			chunk_worker=Thread.new()
			chunk_worker.start(_prepare_terrain_detail.bind(snapshot,base))

func _prepare(snapshot,c:Vector2i,d:int)->Dictionary:
	return snapshot.prepare_chunk_data(c,d)

func _prepare_terrain_detail(snapshot,base:Dictionary)->Dictionary:
	return snapshot.prepare_ground_detail(base)

func _terrain_detail_wanted(c:Vector2i)->bool:
	var focus:=Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M))
	var distance:=c-focus
	return graphics_preferences.profile=="high" and maxi(absi(distance.x),absi(distance.y))<=1 and chunks.has(c) and not chunks[c].get_meta("terrain_detail_unavailable",false)

func _refresh_terrain_detail()->void:
	# Called only on stream/focus/quality changes. Max 25 holders; the
	# retained 3x3 detailed ring is never allowed to grow.
	terrain_detail_pending.clear()
	for c:Vector2i in chunks.keys():
		var holder:Node3D=chunks[c]
		var ground:=holder.get_node_or_null("TerrainSurface") as MeshInstance3D
		if ground==null:continue
		var base:Mesh=holder.get_meta("terrain_base_mesh")
		if not _terrain_detail_wanted(c):
			if ground.mesh!=base:ground.mesh=base
		elif ground.mesh==base and not (chunk_worker!=null and job_detail_only and job_revision==stream_revision and job_cell==c):
			terrain_detail_pending.append(c)
	var focus:=Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M))
	terrain_detail_pending.sort_custom(func(a,b):return a.distance_squared_to(focus)<b.distance_squared_to(focus))

func _apply_terrain_detail(c:Vector2i,prepared:Dictionary)->void:
	var holder:Node3D=chunks[c]
	var ground:=holder.get_node_or_null("TerrainSurface") as MeshInstance3D
	if ground==null:return
	if prepared.is_empty():
		holder.set_meta("terrain_detail_unavailable",true);return
	ground.mesh=world.mesh_from_prepared(prepared,false)

func _create_chunk(c:Vector2i,prepared:Dictionary)->void:
	var holder:=Node3D.new();holder.position=Vector3(c.x*World.CHUNK_M,0,c.y*World.CHUNK_M);add_child(holder);chunks[c]=holder
	var ground:=MeshInstance3D.new();ground.name="TerrainSurface";ground.mesh=world.mesh_from_prepared(prepared,false);ground.material_override=material;holder.add_child(ground)
	holder.set_meta("terrain_base_mesh",ground.mesh)
	if _is_virtual_world():
		_make_virtual_skirts(holder,prepared)
		_refresh_virtual_skirt_visibility()
		if virtual_horizon!=null:virtual_horizon.set_detail_mask(needed_cells,chunks)
	# Compact, immutable presentation input only, no owner or natural-instance
	# records retained. Excluding wet chunks also preserves the old shoreline.
	holder.set_meta("terrain_detail_unavailable",prepared.get("partial_edge",false) or prepared.has_wet_samples or not prepared.water_vertices.is_empty())
	if not holder.get_meta("terrain_detail_unavailable"):
		var base:Dictionary={}
		for key in ["chunk","sample_day","ground_vertices","ground_colors","ground_conditions","ground_indices","water_vertices","has_wet_samples"]:base[key]=prepared[key]
		base["ground_coarse_normals"]=world.coarse_ground_normals(ground.mesh)
		holder.set_meta("terrain_base_data",base)
	_refresh_terrain_detail()
	var wm:=world.water_visual_mesh(prepared)
	if wm.get_surface_count()>0:
		var water:=MeshInstance3D.new();water.name="WaterSurface";water.mesh=wm;water.material_override=_water_surface_material();holder.add_child(water)
	chunk_natural[c]=prepared.natural
	if living!=null:living.watch_chunk(c,prepared.natural)
	for item in prepared.natural:plant_chunks[item.id]=c
	_queue_life_decorations(c,holder)

func _make_virtual_skirts(holder:Node3D,prepared:Dictionary)->void:
	# Connect the exact bumpy fine edge toward the coarse underlay. These
	# small perimeter strips have no selection or physics representation.
	var ground_vertices:PackedVector3Array=prepared.ground_vertices
	var colors:PackedColorArray=prepared.ground_colors
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:int=prepared.get("edge_cols",World.GRID)
	var rows:int=prepared.get("edge_rows",World.GRID)
	var stride:int=cols+1
	for edge in range(4):
		for i in range(cols if edge<2 else rows):
			var a:int=[i,rows*stride+i,i*stride,i*stride+cols][edge]
			var b:int=[i+1,rows*stride+i+1,(i+1)*stride,(i+1)*stride+cols][edge]
			var va:Vector3=ground_vertices[a]
			var vb:Vector3=ground_vertices[b]
			var down:=Vector3(0,-100.0,0)
			for item in [[va,colors[a]],[vb,colors[b]],[va+down,colors[a]],[vb,colors[b]],[vb+down,colors[b]],[va+down,colors[a]]]:
				st.set_color(item[1]);st.add_vertex(item[0])
	st.generate_normals()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var strip:=MeshInstance3D.new();strip.name="VirtualTerrainSkirt";strip.mesh=st.commit();strip.material_override=m;strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;holder.add_child(strip)

## Fine chunk edges share the same authoritative sample. A fully surrounded
## holder cannot have a fine/coarse seam. Retain its actual mesh but suppress
## its redundant interior skirt only in Performance. Every exposed edge
## returns immediately on neighbor eviction, before the coarse detail mask.
func _refresh_virtual_skirt_visibility()->void:
	if not _is_virtual_world():return
	var low:bool=graphics_preferences.profile=="low"
	for cell in chunks:
		var holder:Node3D=chunks[cell]
		var strip:=holder.get_node_or_null("VirtualTerrainSkirt") as MeshInstance3D
		if strip==null:continue
		var enclosed:bool=low and chunks.has(cell+Vector2i.LEFT) and chunks.has(cell+Vector2i.RIGHT) and chunks.has(cell+Vector2i.UP) and chunks.has(cell+Vector2i.DOWN)
		if strip.visible==enclosed:strip.visible=not enclosed

func _configure_water_materials()->void:
	water_material.albedo_color=Color.WHITE
	water_material.vertex_color_use_as_albedo=true
	water_material.roughness=0.24
	water_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	animated_water_material.shader=WaterSurfaceShader

func _water_surface_material()->Material:
	# Performance mode retains the exact original cheap static material.
	return water_material if graphics_preferences.profile=="low" else animated_water_material

func _refresh_water_materials()->void:
	# Only at a valid graphics preference change. No per-frame traversal.
	var selected:=_water_surface_material()
	for holder in chunks.values():
		var surface:=holder.get_node_or_null("WaterSurface") as MeshInstance3D
		if surface!=null:surface.material_override=selected

func _queue_life_decorations(c:Vector2i,holder:Node3D)->void:
	var groups:Dictionary={}
	for raw in chunk_natural.get(c,[]):
		var item:Dictionary=raw.duplicate(true)
		var asset:String=item.asset
		var v:Dictionary=living.vegetation_visual(item.id,asset) if living!=null else {"visible":true,"state":"mature","mesh":asset+"_R1"}
		if not v.visible:continue
		var mesh_name:String=v.mesh
		var falling:bool=v.state=="falling"
		var key:=mesh_name+(":"+str(item.id) if falling else "")
		item.growth_scale=v.get("growth_scale",1.0)
		var lod_eligible:bool=v.state=="mature" and mesh_name==asset+"_R1" and float(item.growth_scale)>=.999 and vegetation_bindings.has(asset) and flora_lod.has_variants(asset)
		if not groups.has(key):groups[key]={"asset":asset,"mesh":mesh_name,"falling":falling,"lod_eligible":lod_eligible,"items":[]}
		if item.get("floating_stock",false):
			# Multiple actual original mat meshes, one stable source identity.
			# Rebuilt together from its single authoritative lifecycle.
			for position in item.get("floating_visual_positions",[]):
				var fragment:=item.duplicate(true)
				fragment.position=position;fragment.erase("floating_visual_positions")
				groups[key].items.append(fragment)
		else:groups[key].items.append(item)
	for key in groups:
		var group:Dictionary=groups[key]
		decoration_queue.append({"cell":c,"revision":stream_revision,"holder":holder,"id":group.asset,"mesh_name":group.mesh,"falling":group.falling,"lod_eligible":group.lod_eligible,"items":group.items})

func _vegetation_changed(ids:Array)->void:
	for id in ids:
		if plant_chunks.has(id):dirty_chunks[plant_chunks[id]]=true

func _process_dirty_vegetation()->void:
	if dirty_chunks.is_empty():return
	var c=dirty_chunks.keys()[0];dirty_chunks.erase(c)
	if not chunks.has(c):return
	var holder:Node3D=chunks[c]
	_drop_flora_lod_chunk(c)
	for i in range(decoration_queue.size()-1,-1,-1):
		if decoration_queue[i].cell==c:decoration_queue.remove_at(i)
	for node in holder.get_children():
		if node is MultiMeshInstance3D:node.queue_free()
	_queue_life_decorations(c,holder)

func _update_vegetation_motion()->void:
	if living==null:return
	var wind_enabled:bool=graphics_preferences.profile!="low"
	motion.update_active_weather(living.climate,living.environment_seconds,wind_enabled,not wind_enabled)
	if wind_enabled:
		animated_water_material.set_shader_parameter("simulation_seconds",living.environment_seconds)
		if is_instance_valid(world_effects.particles) and world_effects.particles.visible:
			world_effects.particle_material.set_shader_parameter("simulation_seconds",living.environment_seconds)
	for i in range(falling_nodes.size()-1,-1,-1):
		var row:Dictionary=falling_nodes[i]
		if not is_instance_valid(row.node):falling_nodes.remove_at(i);continue
		var v:Dictionary=living.vegetation_visual(row.item.id,row.item.asset)
		if not v.visible or v.state!="falling":
			row.node.multimesh.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ZERO),row.base.origin));falling_nodes.remove_at(i);continue
		row.node.multimesh.set_instance_transform(0,living.journal.apply_visual(row.base,v))

# Render-local chunk bands change only on camera-cell or quality changes.
# No lifecycle writes or per-frame traversal of stationary vegetation.
func _compact_life_lod()->bool:
	return _is_virtual_world() and world.virtual_contract() in [VirtualCoordinates.CONTRACT,VirtualCoordinates.PLAY_CONTRACT]

func _refresh_vegetation_lod(focus:Vector2i)->void:
	var profile:String=graphics_preferences.profile
	if focus==_flora_lod_focus and profile==_flora_lod_profile:return
	var old_focus:=_flora_lod_focus
	var old_profile:=_flora_lod_profile
	_flora_lod_focus=focus;_flora_lod_profile=profile
	if old_profile!="" and old_profile!=profile:
		# Retain checked raw variants within the original eight-pack cap.
		# Releasing only incompatible prepared motion variants avoids a
		# texture-pack reload and duplicate texture residency on a toggle.
		# Live MultiMeshes still own their meshes until the in-place swap.
		for key in wind_cache.keys():
			if (str(key).ends_with("_R0") and not (profile=="high" or _compact_life_lod() and profile=="balanced")) or (str(key).ends_with("_R2") and profile!="low" and not _compact_life_lod()):wind_cache.erase(key)
	for c in _flora_lod_groups:
		if FloraLod.ring_tier(old_profile,c,old_focus,_compact_life_lod())==FloraLod.ring_tier(profile,c,focus,_compact_life_lod()):continue
		for ref in _flora_lod_groups[c]:
			var node:=ref.get_ref() as MultiMeshInstance3D
			if not is_instance_valid(node) or node.is_queued_for_deletion():continue
			var id:String=node.get_meta("flora_lod_asset","")
			var tier:String=_flora_tier(id,c)
			if tier!=node.get_meta("flora_lod_tier","R1"):_flora_lod_swaps[node.get_instance_id()]={"cell":c,"node":ref,"revision":stream_revision}
			else:_flora_lod_swaps.erase(node.get_instance_id())

func _flora_tier(id:String,c:Vector2i)->String:
	var tier:String=flora_lod.select(id,graphics_preferences.profile,c,_flora_lod_focus,true,_compact_life_lod())
	return "R1" if _flora_lod_missing.has(id+"_"+tier) else tier

func _drop_flora_lod_chunk(c:Vector2i)->void:
	for ref in _flora_lod_groups.get(c,[]):
		var node:=ref.get_ref() as MultiMeshInstance3D
		if is_instance_valid(node):_flora_lod_swaps.erase(node.get_instance_id())
	_flora_lod_groups.erase(c)

func _motion_mesh(id:String,raw:Mesh,mkey:String)->Mesh:
	if not wind_cache.has(mkey):
		if wind_cache.size()>=64:wind_cache.erase(wind_cache.keys()[0])
		var tier:="R2" if mkey.ends_with("_R2") else "R0" if mkey.ends_with("_R0") else "R1"
		# The selected authored LOD is the source of truth. Use the actual
		# imported tree geometry, normals, UVs and albedo; never substitute
		# a generic procedural crown for the original artwork.
		wind_cache[mkey]=motion.build_mesh(raw,vegetation_bindings[id],tier,tier=="R2" and flora_lod.allowed(id,"R2"))
	var mesh:Mesh=wind_cache[mkey]
	motion.update_weather(mesh,living.climate if living!=null else {},living.environment_seconds if living!=null else 0.0,graphics_preferences.profile!="low")
	return mesh

func _request_decoration_pack(file:String)->bool:
	if file.is_empty() or pack_cache.has(file) or pack_failures.has(file) or pack_requests.has(file) or pack_requests.size()>=2:return false
	var path:="res://natural_assets/"+file
	if not ResourceLoader.exists(path):pack_failures[file]=true;return true
	var error:=ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)
	if error==OK:pack_requests[file]=path
	else:pack_failures[file]=true
	return true

func _process_flora_lod_swap()->bool:
	# At most four pending tickets examined and one actual mesh swap or
	# pack request per frame; waiting groups rotate, never block other work.
	for attempt in range(mini(4,_flora_lod_swaps.size())):
		var ticket_id:Variant=null
		for first in _flora_lod_swaps:
			ticket_id=first;break
		var q:Dictionary=_flora_lod_swaps[ticket_id];_flora_lod_swaps.erase(ticket_id)
		var node:=q.node.get_ref() as MultiMeshInstance3D
		if q.revision!=stream_revision or not is_instance_valid(node) or node.is_queued_for_deletion() or not chunks.has(q.cell) or node.get_parent()!=chunks[q.cell]:continue
		var id:String=node.get_meta("flora_lod_asset","")
		var tier:String=_flora_tier(id,q.cell)
		if tier==node.get_meta("flora_lod_tier","R1"):continue
		var start:=Time.get_ticks_msec()
		var key:=id+"_"+tier
		var file:String=binds.get(id,"")
		if pack_failures.has(file) or file.is_empty():continue # keep actual prior visual
		var raw:Mesh=_cached_mesh(id,file,key)
		if wind_cache.has(key) or raw!=null:
			if not wind_cache.has(key):_decoration_cold_work=true
			# Existing instance transforms, phase data, picking metadata and
			# node identity remain exactly unchanged. Never duplicate a plant.
			node.multimesh.mesh=_motion_mesh(id,raw,key)
			node.set_meta("flora_lod_tier",tier)
			max_decoration_apply_ms=maxi(max_decoration_apply_ms,Time.get_ticks_msec()-start)
			return true
		if pack_cache.has(file):
			# Optional authored variant missing: keep/select canonical R1.
			if tier!="R1":
				_flora_lod_missing[key]=true
				if node.get_meta("flora_lod_tier","R1")!="R1":_flora_lod_swaps[ticket_id]=q
			continue
		_flora_lod_swaps[ticket_id]=q
		if _request_decoration_pack(file):return true
	return false

func _process_decorations()->void:
	# Drop groups from unloaded chunks and stale anchors. At most two engine
	# background requests; expensive work remains one operation per frame.
	# Cheap, already-cached ready groups may share a short main-thread window.
	var frame_start:=Time.get_ticks_usec()
	_decoration_cold_work=false
	for i in range(decoration_queue.size()-1,-1,-1):
		var q:=decoration_queue[i]
		if q.revision!=stream_revision or not is_instance_valid(q.holder) or not chunks.has(q.cell) or chunks[q.cell]!=q.holder:decoration_queue.remove_at(i)
	for file in pack_requests.keys():
		var path:String=pack_requests[file]
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		pack_requests.erase(file)
		# Failed accepted requests still own a ResourceLoader token.
		var ps:PackedScene=null
		if state!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ps=ResourceLoader.load_threaded_get(path) as PackedScene
		if state!=ResourceLoader.THREAD_LOAD_LOADED or ps==null:
			pack_failures[file]=true;continue
		_decoration_cold_work=true
		var start:=Time.get_ticks_msec()
		var indexed:=NaturalPackMeshIndex.extract(ps,_is_pack_mesh_name)
		var found:Dictionary={}
		if indexed.ok:
			found=indexed.meshes
		else:
			# Imported static packs take the metadata-only path. Preserve
			# the legacy path for inherited/scripted or ambiguous scenes.
			var tree:=ps.instantiate()
			_collect(tree,found);tree.free()
		if pack_cache.size()>=8:pack_cache.erase(pack_cache.keys()[0])
		pack_cache[file]=found
		max_decoration_apply_ms=maxi(max_decoration_apply_ms,Time.get_ticks_msec()-start)
		return
	# Loader polling/pack integration remains once per frame. No new work is
	# attempted after a request, cold mesh preparation, or a flora LOD swap.
	const MAX_READY_GROUPS:=3
	const BATCH_WINDOW_USEC:=1800
	const CHEAP_OPERATION_USEC:=800
	# Reserve time for a final cheap operation instead of starting it at
	# the end of the budget. A running mesh operation cannot be interrupted.
	var latest_start:=frame_start+BATCH_WINDOW_USEC-CHEAP_OPERATION_USEC
	for operation in range(MAX_READY_GROUPS):
		if operation>0 and Time.get_ticks_usec()>=latest_start:break
		var started:=Time.get_ticks_usec()
		if not _apply_decoration_group(operation>0,latest_start):break
		if Time.get_ticks_usec()-started>=CHEAP_OPERATION_USEC:break

func _apply_decoration_group(ready_only:bool,latest_start:int)->bool:
	# Only the first operation may request a pack or perform an LOD swap.
	if ready_only and not _flora_lod_swaps.is_empty():return false
	var tried_swap:bool=false
	if _prefer_flora_swap or decoration_queue.is_empty():
		tried_swap=true
		if _process_flora_lod_swap():
			_prefer_flora_swap=false;return false
	for i in range(decoration_queue.size()):
		if ready_only and Time.get_ticks_usec()>=latest_start:return false
		var q:=decoration_queue[i]
		var id:String=q.id
		var file:String=binds.get(id,"")
		if file.is_empty() or pack_failures.has(file):
			if ready_only:return false
			decoration_queue.remove_at(i);_prefer_flora_swap=true;return false
		var mkey:String=q.get("mesh_name",id+"_R1")
		var tier:="R1"
		if q.get("lod_eligible",false):
			tier=_flora_tier(id,q.cell);mkey=id+"_"+tier
		# A second/third group may only reuse an already selected mesh and
		# prepared motion variant. Stop before any first-time cache work.
		if ready_only and not meshes.has(mkey):
			if pack_cache.has(file) or (not pack_requests.has(file) and pack_requests.size()<2):return false
			continue
		var was_warm:=meshes.has(mkey) and (not vegetation_bindings.has(id) or (wind_cache.has(mkey) and meshes.has(id+"_R1")))
		var mesh:=_cached_mesh(id,file,mkey)
		if mesh==null and tier!="R1" and pack_cache.has(file):
			_flora_lod_missing[mkey]=true;tier="R1";mkey=id+"_R1"
			mesh=_cached_mesh(id,file,mkey)
		if mesh!=null:
			if ready_only and (Time.get_ticks_usec()>=latest_start or q.items.size()>32 or not was_warm):return false
			var start:=Time.get_ticks_msec()
			if vegetation_bindings.has(id) and not wind_cache.has(mkey):
				# Duplicate/prepare one shared species/LOD wind mesh now.
				# Retain the group ticket; allocate the actual MultiMesh in
				# a subsequent frame using the cached exact same variant.
				_motion_mesh(id,mesh,mkey)
				_cached_mesh(id,file,id+"_R1")
				_decoration_cold_work=true
				max_decoration_apply_ms=maxi(max_decoration_apply_ms,Time.get_ticks_msec()-start)
				_prefer_flora_swap=false
				return false
			var mm:MultiMesh
			if vegetation_bindings.has(id):
				var wind_mesh:Mesh=_motion_mesh(id,mesh,mkey)
				var base_mesh:=_cached_mesh(id,file,id+"_R1")
				mm=motion.prepare_multimesh(wind_mesh,q.items,base_mesh,mesh)
			else:
				mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=q.items.size()
				for j in range(mm.instance_count):
					var item:Dictionary=q.items[j]
					mm.set_instance_transform(j,Transform3D(Basis(Vector3.UP,item.rotation).scaled(Vector3.ONE*item.scale),item.position))
			var node:=MultiMeshInstance3D.new();node.multimesh=mm;q.holder.add_child(node)
			node.set_meta("inspect_items",q.items)
			if q.get("lod_eligible",false):
				node.set_meta("flora_lod_asset",id);node.set_meta("flora_lod_tier",tier)
				if not _flora_lod_groups.has(q.cell):_flora_lod_groups[q.cell]=[]
				_flora_lod_groups[q.cell].append(weakref(node))
			if q.get("falling",false) and mm.instance_count==1:
				falling_nodes.append({"node":node,"item":q.items[0],"base":mm.get_instance_transform(0)})
			decoration_queue.remove_at(i)
			max_decoration_apply_ms=maxi(max_decoration_apply_ms,Time.get_ticks_msec()-start)
			_prefer_flora_swap=true;return was_warm
		if pack_cache.has(file):
			if ready_only:return false
			# Checked pack without the needed mesh is a genuine binding error.
			push_warning("Missing named R1 mesh: "+id+" in "+file);decoration_queue.remove_at(i);_prefer_flora_swap=true;return false
		if ready_only:
			if not pack_requests.has(file) and pack_requests.size()<2:return false
		elif _request_decoration_pack(file):
			_prefer_flora_swap=true;return false
	if not ready_only and not tried_swap and _process_flora_lod_swap():_prefer_flora_swap=false
	return false

func _cached_mesh(id:String,file:String,mesh_name:String="")->Mesh:
	var selected:=mesh_name if not mesh_name.is_empty() else id+"_R1"
	if meshes.has(selected):return meshes[selected]
	if not pack_cache.has(file):return null
	var wanted:String=flora_lod.mesh_name(id,"R2") if selected==id+"_R2" else selected
	for meshname in pack_cache[file]:
		if str(meshname)==wanted or (selected==id+"_R1" and str(meshname).replace("_","-").contains(id) and str(meshname).ends_with("R1")):
			var raw:Mesh=pack_cache[file][meshname]
			# Never fall back to a rejected original card just because the
			# approved versioned sibling is absent or has the wrong geometry.
			if wanted!=selected and not flora_lod.validate_mobile_mesh(id,file,raw):return null
			if meshes.size()>=48:meshes.erase(meshes.keys()[0])
			meshes[selected]=raw;return meshes[selected]
	return null

func _is_pack_mesh_name(nm:String)->bool:
	var far_id:=nm.trim_suffix("_R2_mobile_v1") if nm.ends_with("_R2_mobile_v1") else nm.trim_suffix("_R2")
	var optional:bool=(nm.ends_with("_R0") and flora_lod.allowed(nm.trim_suffix("_R0"),"R0")) or (flora_lod.allowed(far_id,"R2") and flora_lod.mesh_name(far_id,"R2")==nm)
	return optional or nm.ends_with("R1") or nm.ends_with("_seedling") or nm.ends_with("_harvested") or nm.ends_with("_dead") or nm.ends_with("_vegetative") or nm.ends_with("_flowering") or nm.ends_with("_stressed")

func _collect(n:Node,found:Dictionary)->void:
	if n is MeshInstance3D and _is_pack_mesh_name(str(n.name)):found[str(n.name)]=n.mesh
	for child in n.get_children():_collect(child,found)

## Query five deterministic points only when the status card opens. No
## hidden-region meshes, residents or economic resources are allocated.
func _visible_region_status()->String:
	if not _is_virtual_world() or virtual_regions==null:return ""
	var gx:float=world.origin_chunk.x*World.CHUNK_M+target.x
	var gz:float=world.origin_chunk.y*World.CHUNK_M+target.z
	var address:Dictionary=VirtualCoordinates.from_meters(gx,gz,world.side_length_m)
	if address.is_empty():return ""
	var regional:Dictionary=world.region_summary(int(address.region_id),_current_game_day())
	if regional.is_empty():return ""
	var r:=Vector2i(int(regional.region_x),int(regional.region_z))
	var ledger:Dictionary=virtual_regions.region_snapshot(r)
	var authority:Dictionary=virtual_regions.metrics()
	var history:="No registered regional population or economic balances." if ledger.is_empty() else "%d registered residents • %d resource balances"%( [int(ledger.get("population",0)),ledger.get("stocks",{}).size()] )
	var summary:="Region %d of %d • 10 × 10 km\n%s • mean elevation %.0f m • %.1f°C • rainfall %.1f mm/day\nTerrain/climate: five sampled locations, not full survey.\n%s\nRegional equation clock: day %d • %d recorded regions • %d coarse-owned • render window %d km."%[int(address.region_id)+1,int(authority.addressable_regions),regional.dominant_biome,float(regional.mean_elevation_m),float(regional.mean_temperature_c),float(regional.mean_rain_mm_day),history,int(authority.day),int(authority.regions),int(authority.coarse_regions),render_window_km]
	if _is_virtual_world() and world.climate_scenario()!="temperate":summary+="\nClimate: "+ClimateScenarios.climate_name(world.climate_scenario())
	if workshop!=null and workshop.camp!=null and workshop.camp.difficulty!="normal":summary+="\nOpening challenge: "+OpeningCamp.difficulty_name(workshop.camp.difficulty)
	if workshop!=null and workshop.safety!=null:
		var security:Dictionary=workshop.safety.view()
		summary+="\n\nPublic safety • last completed day %d\n%d guards · %d watch guards · %d police officers\nTheft risk: %.1f%% per opportunity · %d prevented · %d cases recovered"%[int(security.day),int(security.guard_count),int(security.watch_count),int(security.police_count),float(security.risk_permille)/10,int(security.prevented),int(security.recovered)]
		if int(security.get("ranger_count",0))>0:summary+="\nForest conservation: %d named ranger duty shifts; local selective-felling protection, no theft bonus."%int(security.ranger_count)
		var missing:PackedStringArray=[]
		for id in security.missing_stock:missing.append("%s %d"%[workshop.catalog.resource_name(str(id)),int(security.missing_stock[id])])
		if not missing.is_empty():summary+="\nMissing stock held in theft escrow: "+", ".join(missing)
	if workshop!=null and workshop.education!=null:
		var study:Dictionary=workshop.education.view();summary+="\n\nEducation • last day %d"%int(study.day)
		for tier in study.tiers:summary+="\n%s: %d attending, %d graduated"%[str(tier).capitalize(),int(study.tiers[tier].attending),int(study.tiers[tier].graduates)]
	if workshop!=null and workshop.water_service!=null:
		var shifts:Array=workshop.water_service.staffed_assignments(workshop.water_service.clock)
		var volume:=0
		for shift in shifts:volume+=int(shift.units)
		summary+="\n\nRainwater collection: %d active collectors · %d actual raw water units moved today."%[shifts.size(),volume]
	if workshop!=null and workshop.civic!=null:
		var care:Dictionary=workshop.civic.view()
		summary+="\n\nSupportive care: %d actual visits · %d staffed workplaces · %d lifetime clinic / %d hospital visits."%[int(care.visits_today),care.staff.size(),int(care.total_clinic_visits),int(care.total_hospital_visits)]
		if int(care.get("memorialized_total",0))>0 or int(care.get("memorial_waiting",0))>0:
			summary+="\nMemorial ground: %d actual burials today, %d lifetime memorials, %d awaiting burial."%[care.get("burials_today",[]).size(),int(care.get("memorialized_total",0)),int(care.get("memorial_waiting",0))]
			for memorial in care.get("burials_today",[]):
				summary+="\n%s (%s) · died day %d: %s."%[memorial.name,memorial.profession if not memorial.profession.is_empty() else "no recorded profession",memorial.death_day,memorial.cause]

	if workshop!=null and workshop.hygiene!=null:
		var comfort:Dictionary=workshop.hygiene.view()
		summary+="\n\nPublic wash and comfort: %d wash visits · %d herbal supply visits · %d actual staff."%[int(comfort.today.wash),int(comfort.today.herbal),comfort.staff.size()]
	if workshop!=null and workshop.snack_market!=null:
		var retail:Dictionary=workshop.snack_market.view()
		summary+="\n\nOptional snack retail: %d purchases today · %d OriginCoin returned to communal treasury · %d lifetime paid sales."%[retail.sales.size(),int(retail.coin_today),int(retail.total_sales)]
	if workshop!=null and workshop.leisure!=null:
		var leisure:Dictionary=workshop.leisure.view()
		if not str(leisure.get("festival","")).is_empty():
			summary+="\n\n%s · days 1–3 of this month. Visits to a local meeting or leisure venue grant 1 extra wellbeing, subject to daily limits."%leisure.festival
		summary+="\n\nCommunal wellbeing: %d voluntary visits today · %d venue types used."%[leisure.visits_today.size(),leisure.total_by_venue.size()]
	if workshop!=null and workshop.money!=null:
		var finances:Dictionary=workshop.money.view()
		if not finances.get("active",false):summary+="\n\nResource economy · OriginCoin not yet researched."
		else:
			var today:Dictionary=finances.get("last_totals",{})
			summary+="\n\nOriginCoin • %s · day %d\nPlayer trade balance: %d · finite merchant reserve: %d\nGoods sold: %d OC · goods purchased: %d OC\nBuildings and internal cargo require materials and labor; no tax or construction fee."%[str(finances.get("stage","")),int(finances.day),int(finances.public_balance),int(finances.treasury),int(finances.get("trade_sales_coin",0)),int(finances.get("trade_purchases_coin",0))]
	return summary

func _inspect_candidates()->Array:
	var candidates:Array=[]
	for holder in chunks.values():
		if not is_instance_valid(holder):continue
		for n in holder.get_children():
			if not n is MultiMeshInstance3D or n.is_queued_for_deletion() or not n.is_visible_in_tree() or not n.has_meta("inspect_items"):continue
			var mm:MultiMesh=n.multimesh
			if mm==null or mm.mesh==null:continue
			var items:Array=n.get_meta("inspect_items")
			for i in range(mini(mm.instance_count,items.size())):
				var xf:Transform3D=n.global_transform*mm.get_instance_transform(i)
				if absf(xf.basis.determinant())<.0000001:continue
				var item:Dictionary=items[i]
				candidates.append({"id":item.id,"asset":item.asset,"kind":"natural","bounds":mm.mesh.get_aabb(),"transform":xf})
	if living!=null and living.presenter!=null:candidates.append_array(living.presenter.inspection_candidates())
	if settler_view!=null:candidates.append_array(settler_view.inspection_candidates())
	candidates.append_array(construction_inspection_candidates())
	if haul_presenter!=null:candidates.append_array(haul_presenter.inspection_candidates())
	return candidates

func _citizen_health_observed(id:String)->Dictionary:
	if workshop==null or workshop.survival==null:return {}
	var st:Dictionary=workshop.survival.states.get(id,{})
	var resident:Dictionary=workshop.survival.resident_profile(id)
	if st.is_empty() or resident.is_empty():return {}
	var crisis:Dictionary=workshop.survival.crisis_status(id)
	var age:int=int(resident.age_years)
	var illness:int=int(crisis.get("illness_days",0))
	var availability:Dictionary=workshop.survival.selected_work_status(id)
	var status:=str(availability.get("status","Record unavailable"))
	var observed:Dictionary={"Hunger deficit":int(st.hunger),"Water deficit":int(st.thirst),"Wellbeing":int(st.wellbeing),
		"Work status":status,"Age (game years)":age,"Relationship":str(resident.get("relationship_status","single")).capitalize() if age>=18 else "Not applicable",
		"Sanitation illness":"Recovering; %d game day(s) remaining"%illness if illness>0 else "No current modeled illness"}
	var injury:Dictionary=workshop.survival.occupational_status(id)
	if not injury.is_empty():observed["Occupational injury"]="Surface extraction recovery, level %d; %d game day(s) remaining"%[int(injury.severity),maxi(0,int(injury.until)-int(workshop.survival.last_day))]
	return observed

# Read only the actual selected citizen at a coherent completed owner
# boundary. No projection of the rest of the resident roster.
func _selected_citizen_career_observed(id:String)->Dictionary:
	if workshop==null or workshop.survival==null or workshop.careers==null or workshop.education==null:return {}
	var day:int=workshop.survival.last_day
	if not workshop.synchronized(day):return {"Career & education":"Awaiting completed citizen day."}
	var record:=SelectedCitizenProfile.report(id,day,workshop.survival,workshop.careers,workshop.education,workshop.construction,workshop.production,workshop.current_techs(),workshop.current_era())
	return {} if record.is_empty() else {"Career & education":SelectedCitizenProfile.profile_text(record)}

# Selected-only live care projection; don't query mutable ecology while
# either generation/focus work or calendar/stock transactions are pending.
func _selected_managed_livestock_observed(id:String)->Dictionary:
	if workshop==null or not workshop.ready or living==null or worker!=null or living.focus_job!=null or not living.ready_for_life or living.world!=world or not living._at_boundary() or not workshop.synchronized(_current_game_day()):
		return {"Care details":"Select again at a settled game boundary for the authoritative record."} if id.begins_with("M:") else {}
	if workshop.gathering==null or workshop.gathering.ecology!=living.ecology:return {}
	return Profiles.managed_livestock_observed(living.ecology,workshop.construction,workshop.survival,id,workshop.production,workshop.current_era())

func inspect_screen(pos:Vector2)->Dictionary:
	if map_open or camera==null:return {}
	var hit:=Pick.nearest(camera.project_ray_origin(pos),camera.project_ray_normal(pos),_inspect_candidates())
	if hit.is_empty():return {}
	var observed:Dictionary={}
	var asset:String=hit.asset
	if hit.kind=="animal":
		if living!=null:
			observed=living.inspect_observed("animal",hit.id)
			observed.merge(_selected_managed_livestock_observed(str(hit.id)),true)
			if workshop!=null and observed.get("Wildlife sighting eligible",false):
				observed.merge(workshop.wildlife_observations.profile_details(living.ecology,str(observed.get("Observed species key",""))),true)
		if profile_catalog.definition(asset).is_empty():asset=str(hit.get("adult",asset))
	elif hit.kind=="citizen":
		observed=hit.get("observed",{}).duplicate(true)
		observed.merge(_citizen_health_observed(str(hit.id)),true)
		observed.merge(_selected_citizen_career_observed(str(hit.id)),true)
		if workshop!=null and workshop.money!=null and workshop.money.purchase_state().get("active",false):
			var wallet:Dictionary=workshop.money.profile(str(hit.id))
			observed["Personal OriginCoin"]=int(wallet.balance);observed["Wages (last day)"]=int(wallet.last_income);observed["Wages (lifetime)"]=int(wallet.total_income);observed["Living costs (last day)"]=int(wallet.last_living_cost)
	elif hit.kind=="building" and workshop!=null:
		var state:Dictionary=workshop.construction.progress(hit.id)
		observed={"Construction status":state.get("status","unknown"),"Current stage":state.get("stage_name",""),"Labor":"%d / %d"%[int(state.get("labor_done",0)),int(state.get("labor_total",0))],"Condition":"%.1f%%"%float(state.get("condition_percent",0))}
	elif hit.kind=="carrier":
		observed=hit.get("observed",{}).duplicate(true)
	elif hit.kind=="natural":
		observed["World object"]="Observed exterior at current location"
		if living!=null:observed.merge(living.inspect_observed("natural",hit.id),true)
		if atlas_panel!=null:observed.merge(GeographyObserved.inspect(atlas_panel.catalog,str(hit.id),asset,world.world_seed),true)
		if str(hit.id).begins_with("DETAIL:"):observed["Availability"]="Decorative terrain; not an authoritative resource stock."
	if workshop!=null and workshop.ready:profile_catalog.bind_gameplay_scope(world,living.ecology if living!=null else null,workshop.production)
	return profile_catalog.inspect(asset,hit.id,observed)

func _tap_profile(pos:Vector2)->void:
	if Time.get_ticks_msec()-last_pick_ms<100:return
	last_pick_ms=Time.get_ticks_msec()
	var selected:=inspect_screen(pos)
	if not selected.is_empty():
		_hide_planning_panel()
		construction_panel.hide();recipe_book.hide();gather_panel.hide()
		if cultivation_panel!=null:cultivation_panel.hide()
		if haul_panel!=null:haul_panel.hide()
		selected_natural_id=str(selected.get("instance_id",""))
		if workshop!=null and workshop.ready and not workshop.construction.get_instance(selected_natural_id).is_empty() and selected.get("observed",{}).has("Construction status") and construction_panel._city_style:
			if construction_panel.focus_queue_item("project",selected_natural_id):
				profile_panel.close_profile()
				construction_panel.show()
				if not construction_panel._recipes.is_empty():construction_panel._switch_tab(2)
				_stop_citizen_follow()
				return
		profile_panel.open_profile(selected,_gather_actions(selected),_queue_selected_gather)
		_update_close_wildlife_inspection()
		var resident_id:=str(selected.get("observed",{}).get("Resident ID",""))
		if not resident_id.is_empty():_start_citizen_follow(resident_id)
		else:_stop_citizen_follow()

func _start_citizen_follow(entity_id:String)->bool:
	if settler_view==null or worker!=null or map_open:return false
	var sample:Dictionary=settler_view.follow_sample(entity_id)
	if sample.is_empty():return false
	followed_citizen_id=entity_id
	_follow_profile_day=-1
	_follow_profile_owner=0
	_follow_stream_target=Vector3(INF,INF,INF)
	zoom=minf(zoom,FOLLOW_START_ZOOM)
	settler_refresh=0.0
	_update_citizen_follow()
	return true

func _stop_citizen_follow()->void:
	followed_citizen_id=""
	_follow_profile_day=-1
	_follow_profile_owner=0
	_follow_stream_target=Vector3(INF,INF,INF)
	_follow_caption=""
	if is_instance_valid(follow_button):follow_button.hide()

func _update_citizen_follow()->void:
	if followed_citizen_id.is_empty():return
	if worker!=null or map_open or settler_view==null or (is_instance_valid(construction_panel) and construction_panel.visible):
		_stop_citizen_follow();return
	var sample:Dictionary=settler_view.follow_sample(followed_citizen_id)
	if sample.is_empty():_stop_citizen_follow();return
	var next:Vector3=sample.position
	if not next.is_finite():_stop_citizen_follow();return
	# Camera-only per-frame interpolation; expensive terrain, ecology focus
	# and chunk scheduling are updated only after meaningful movement.
	target=next
	if not _follow_stream_target.is_finite() or target.distance_to(_follow_stream_target)>=4.0 or (_is_virtual_world() and (absf(target.x)>512.0 or absf(target.z)>512.0)):
		_camera_input_dirty=true;_flush_camera_input();_follow_stream_target=target
	else:
		camera.position=target+Vector3(0,zoom*.8,zoom*.78)
		camera.look_at(target,Vector3.UP)
	if is_instance_valid(follow_button):
		var activity_label:=str(sample.activity).get_slice(" · ",0)
		var caption:="Stop follow · "+str(sample.name)+"\n"+activity_label
		if _follow_caption!=caption:
			_follow_caption=caption;follow_button.text=caption
		follow_button.tooltip_text="Following "+str(sample.name)+"\n"+str(sample.activity)
		# Match the HUD's real 48px touch target even with a scaled mobile
		# canvas. This changes only the visible stop control, not tracking.
		var physical:=PhysicalGeometry.window_from_local(follow_button)
		# Give the resident name and current movement label readable space,
		# not merely a legal tap target. Preserve narrow viewport bounds.
		var label_width_px:=minf(180.0,maxf(48.0,ui_root.size.x*physical.x.length()*.35))
		var minimum:=Vector2(maxf(120.0,ceilf(label_width_px/maxf(.15,physical.x.length()))),maxf(48.0,ceilf(48.0/maxf(.15,physical.y.length()))))
		if follow_button.custom_minimum_size!=minimum:follow_button.custom_minimum_size=minimum
		var wanted:=follow_button.get_combined_minimum_size()
		follow_button.size=Vector2(maxf(minimum.x,minf(wanted.x,maxf(120.0,ui_root.size.x*.44))),maxf(minimum.y,wanted.y))
		follow_button.position=Vector2((ui_root.size.x-follow_button.size.x)*.5,(hud_layout.hud_bottom if hud_layout!=null else 90.0)+8.0)
		follow_button.show()
	if profile_panel!=null and profile_panel.visible and str(profile_panel.current.get("instance_id",""))==followed_citizen_id:
		var updates:Dictionary={}
		if str(profile_panel.current.get("observed",{}).get("Follow activity",""))!=str(sample.activity):updates["Follow activity"]=sample.activity
		if workshop!=null and workshop.survival!=null and (workshop.survival.last_day!=_follow_profile_day or workshop.survival.get_instance_id()!=_follow_profile_owner) and workshop.synchronized(workshop.survival.last_day):
			_follow_profile_day=workshop.survival.last_day;_follow_profile_owner=workshop.survival.get_instance_id()
			updates.merge(_citizen_health_observed(followed_citizen_id),true)
			# Replace the entire selected career/education section once per
			# completed day. A finished or lost shift cannot remain stale.
			var career:=_selected_citizen_career_observed(followed_citizen_id)
			updates["Career & education"]=str(career.get("Career & education",""))
		if not updates.is_empty():profile_panel.update_action_observed(updates)

func _input(e:InputEvent)->void:
	# Raw observation does not consume GUI events. It sees releases and extra
	# fingers even when a Control consumes the dispatched event.
	_camera_gestures.observe(e)
	if _area_pointer!=-2 and _area_input(e):get_viewport().set_input_as_handled();return
	if _plot_pointer!=-2:
		# Once an unobstructed terrain press captures the resize gesture, the
		# same pointer stays captured even when crossing a HUD control.
		if e is InputEventScreenTouch and e.index!=_plot_pointer and e.pressed:
			_cancel_stale_plot_drag(_plot_pointer)
		elif _plot_input(e):
			get_viewport().set_input_as_handled();return
		elif e is InputEventScreenTouch and e.index==_plot_pointer and not e.pressed:
			_cancel_stale_plot_drag(_plot_pointer)
	if map_open and is_instance_valid(map):map.observe_raw(e)

func _cancel_stale_plot_drag(pointer:int)->void:
	if _plot_pointer!=pointer:return
	_plot_pointer=-2
	if is_instance_valid(construction_panel):construction_panel.finish_plot_drag([],true)
	_camera_gestures.reset()
func _terrain_pointer_geo(point:Vector2)->Array:
	if not point.is_finite():return []
	var origin:=camera.project_ray_origin(point);var ray:=camera.project_ray_normal(point)
	if ray.y>=-.05:return []
	var height:=target.y
	for i in 6:
		var t:float=(height-origin.y)/ray.y
		if t<0 or t>camera.far:return []
		var hit:=origin+ray*t
		height=float(world.local_sample(hit.x,hit.z,day).height)-world.anchor_height
		if absf(height-hit.y)<.5:return world.geodesic(world.anchor_lat,world.anchor_lon,hit.x,-hit.z)
	return []
var _area_pointer:=-2
var _area_origin:=Vector2i(-1,-1)
var _area_rect:=Rect2i()

func _area_control(action:String,task:String)->Dictionary:
	if action=="cancel_pending":
		if workshop==null or worker!=null or living==null or living.focus_job!=null:return {"ok":false,"reason":"Wait for the settled world"}
		return workshop.cancel_area_orders(_current_game_day())
	var result:Dictionary={"ok":true,"reason":""}
	if action=="send":
		if not _area_rect.has_area() or not cultivation_panel.visible or living==null or living.focus_job!=null or not living.ready_for_life or worker!=null:return {"ok":false,"reason":"Select settled terrain first"}
		var pt:Array=world.from_global_meters(_area_rect.position.x*32+16,_area_rect.position.y*32+16)
		if pt.size()!=2:return {"ok":false,"reason":"Outside the map"}
		result=workshop.queue_area(task,pt[0],pt[1],_area_rect.size.x,_area_rect.size.y,_current_game_day())
		if not result.ok:return result
	_area_pointer=-2;_area_rect=Rect2i()
	_camera_gestures.reset()
	if site_footprint!=null:site_footprint.clear()
	return result

func _area_input(e:InputEvent)->bool:
	if e.device==InputEvent.DEVICE_ID_EMULATION or not is_instance_valid(cultivation_panel) or not cultivation_panel.visible or not cultivation_panel.area_pick.button_pressed:return false
	var finger:=-2;var point:=Vector2.ZERO;var start:=false;var finish:=false
	if e is InputEventScreenTouch:
		finger=e.index;point=e.position;start=e.pressed;finish=not e.pressed
		if e.canceled:_area_control("cancel","");cultivation_panel.area_selection(0,0);return true
	elif e is InputEventScreenDrag:finger=e.index;point=e.position
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		finger=-1;point=e.position;start=e.pressed;finish=not e.pressed
	elif e is InputEventMouseMotion and _area_pointer==-1:finger=-1;point=e.position
	else:return false
	if start and _area_pointer==-2:
		_flush_camera_input();_area_pointer=finger;_camera_gestures.reset()
	elif finger!=_area_pointer:return true
	if finish:_area_pointer=-2
	var geo:=_terrain_pointer_geo(point)
	if geo.is_empty() or not world.valid_location(geo[0],geo[1]):
		_area_control("cancel","");cultivation_panel.area_selection(0,0);return true
	var meters:Array=world.global_meters(geo[0],geo[1])
	var cell:=Vector2i(floori(meters[0]/32.0),floori(meters[1]/32.0))
	if start:_area_origin=cell
	var delta_cell:=(cell-_area_origin).clampi(-5,5)
	var first:=_area_origin+delta_cell.mini(0)
	var span:=delta_cell.abs()+Vector2i.ONE
	_area_rect=Rect2i(first,span)
	var centre:Array=world.from_global_meters(first.x*32+span.x*16,first.y*32+span.y*16)
	if centre.size()!=2:_area_control("cancel","");cultivation_panel.area_selection(0,0);return true
	cultivation_panel.area_selection(span.x,span.y)
	site_footprint.show_quote(world,{"lat":centre[0],"lon":centre[1],"width_m":float(span.x*32),"depth_m":float(span.y*32),"orientation_deg":0,"status":"pending"},day)
	site_footprint.orientation_marker.hide()
	return true

func _plot_input(e:InputEvent)->bool:
	if e.device==InputEvent.DEVICE_ID_EMULATION or not is_instance_valid(construction_panel):return false
	if not construction_panel.plot_drag_enabled():
		if _plot_pointer!=-2:_cancel_stale_plot_drag(_plot_pointer)
		return false
	var pointer:=-2;var pressed:=false;var released:=false;var moving:=false;var cancelled:=false;var p:=Vector2.ZERO
	if e is InputEventScreenTouch:
		pointer=e.index;p=e.position;pressed=e.pressed and not e.canceled;released=not e.pressed or e.canceled;cancelled=e.canceled
	elif e is InputEventScreenDrag:pointer=e.index;p=e.position;moving=true
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		pointer=-1;p=e.position;pressed=e.pressed;released=not e.pressed
	elif e is InputEventMouseMotion and _plot_pointer==-1:pointer=-1;p=e.position;moving=true
	else:return false
	if pressed and _plot_pointer==-2:
		_flush_camera_input()
		if pointer>=0 and _camera_gestures.raw.size()!=1:return false
		var geo:=_terrain_pointer_geo(p)
		if geo.is_empty():return false
		if not construction_panel.begin_plot_drag(geo):return false
		_plot_pointer=pointer;_camera_gestures.reset()
		return true
	if pointer!=_plot_pointer:return false
	if moving:
		var geo:=_terrain_pointer_geo(p)
		if not geo.is_empty():construction_panel.update_plot_drag(geo)
		return true
	if released:
		var geo:=_terrain_pointer_geo(p)
		construction_panel.finish_plot_drag(geo,cancelled or geo.is_empty());_plot_pointer=-2;_camera_gestures.reset()
		return true
	return false

func _unhandled_input(e:InputEvent)->void:
	# UI owns input first; pending generation and open atlas own no 3D gestures.
	if map_open or worker!=null or camera==null or world.atlas.is_empty():return
	if _area_input(e) or _plot_input(e):get_viewport().set_input_as_handled();return
	var gesture:Dictionary=_camera_gestures.accept(e)
	if gesture.is_empty():return
	get_viewport().set_input_as_handled()
	if gesture.has("tap"):
		_flush_camera_input()
		if camp_picker!=null or (construction_panel.visible and not build_catalog.visible and (not construction_panel.survey.is_empty() or (construction_panel._active_tab==0 and not construction_panel._current_def.is_empty() and not construction_panel._preview_cancelled))):
			# Recenter on tapped terrain. No tap places or reserves a site.
			var origin:=camera.project_ray_origin(gesture.tap)
			var ray:=camera.project_ray_normal(gesture.tap)
			if ray.y>=-.05:return
			var height:=target.y
			for i in 4:
				var t:float=(height-origin.y)/ray.y
				if t<0 or t>camera.far:return
				var hit:=origin+ray*t
				height=float(world.local_sample(hit.x,hit.z,day).height)-world.anchor_height
				if absf(height-hit.y)<.25:
					target=hit;_camera_input_dirty=true;_flush_camera_input()
					if camp_picker!=null:_preview_camp()
					else:construction_panel._refresh_site()
					break
			return
		_tap_profile(gesture.tap)
		return
	var pan:Vector2=gesture.get("pan",Vector2.ZERO)
	var factor:float=gesture.get("factor",1.0)
	if not pan.is_finite() or not is_finite(factor) or factor<=0:return
	# Guard against malformed giant input packets, not ordinary screen movement.
	pan=Vector2(clampf(pan.x,-4096,4096),clampf(pan.y,-4096,4096))
	var old_zoom:=zoom
	if pan!=Vector2.ZERO:_stop_citizen_follow()
	zoom=clampf(zoom*factor,MIN_CITY_ZOOM,_maximum_zoom())
	target+=Vector3(-pan.x,0,-pan.y)*((old_zoom+zoom)*.5/550.0)
	if pan!=Vector2.ZERO or old_zoom!=zoom:_camera_input_dirty=true

func _flush_camera_input()->void:
	if not _camera_input_dirty or camera==null or worker!=null:return
	_camera_input_dirty=false
	# At most one terrain/camera/streaming refresh per rendered frame, not
	# per individual touch packet. Rebase only render-local coordinates.
	if _is_virtual_world():
		var point:=VirtualCoordinates.bound_meters(world.origin_chunk.x*World.CHUNK_M+target.x,world.origin_chunk.y*World.CHUNK_M+target.z,world.side_length_m)
		target.x=point[0]-world.origin_chunk.x*World.CHUNK_M
		target.z=point[1]-world.origin_chunk.y*World.CHUNK_M
		if absf(target.x)>512.0 or absf(target.z)>512.0:_rebase_virtual(point[0],point[1])
	elif absf(target.x)>10000 or absf(target.z)>10000:
		var p:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
		_jump(p[0],p[1],true);return
	target.y=world.local_sample(target.x,target.z,day).height-world.anchor_height
	_update_camera();_schedule()

func _shift_chunk_keys(source:Dictionary,delta:Vector2i)->Dictionary:
	var shifted:Dictionary={}
	for key in source:shifted[key-delta]=source[key]
	return shifted

func _rebase_virtual(x:float,z:float)->void:
	if is_instance_valid(planning_coverage_mesh):planning_coverage_mesh.clear()
	var old_origin:Vector2i=world.origin_chunk
	var geo:Array=world.from_global_meters(x,z)
	world.set_anchor(geo[0],geo[1])
	var delta:Vector2i=world.origin_chunk-old_origin
	if delta==Vector2i.ZERO:return
	virtual_rebases+=1;stream_revision+=1;_chunk_publish_waited=false
	# Keep loaded detail meshes, decorations and their local vertices. Only
	# integer keys and holder transforms move. Old worker results are stale.
	target.x=x-world.origin_chunk.x*World.CHUNK_M
	target.z=z-world.origin_chunk.y*World.CHUNK_M
	chunks=_shift_chunk_keys(chunks,delta)
	chunk_natural=_shift_chunk_keys(chunk_natural,delta)
	dirty_chunks=_shift_chunk_keys(dirty_chunks,delta)
	_flora_lod_groups=_shift_chunk_keys(_flora_lod_groups,delta)
	_flora_lod_focus-=delta
	for id in plant_chunks:plant_chunks[id]-=delta
	for key in chunks:
		var holder:Node3D=chunks[key]
		holder.position.x=key.x*World.CHUNK_M;holder.position.z=key.y*World.CHUNK_M
		if holder.has_meta("terrain_base_data"):
			var base:Dictionary=holder.get_meta("terrain_base_data")
			base.chunk=key;holder.set_meta("terrain_base_data",base)
	for row in decoration_queue:
		row.cell-=delta;row.revision=stream_revision
	for ticket in _flora_lod_swaps.values():
		ticket.cell-=delta;ticket.revision=stream_revision
	pending.clear();terrain_detail_pending.clear()
	if living!=null:
		living.watched_by_chunk=_shift_chunk_keys(living.watched_by_chunk,delta)
		living.reset_visual_focus()
	if site_footprint!=null:site_footprint.clear()
	if cultivation_projection!=null:cultivation_projection.clear_view()
	cultivation_last_refresh=-1000;settler_refresh=0.0
	last_solar_tick=-1
	_update_surface_phase(world.anchor_lat,world.anchor_lon)
	workshop_dirty=true
	_sync_virtual_window()

func _setup_workshop(prepared=null)->void:
	_readout_last_ms=-READOUT_PERIOD_MS
	_stop_citizen_follow()
	if workshop!=null and workshop.has_method("close_site_clearance"):workshop.close_site_clearance()
	if settler_view!=null:settler_view.reset()
	if haul_presenter!=null:haul_presenter.clear()
	if haul_panel!=null:haul_panel.hide()
	if prepared!=null:
		workshop=prepared
		if not workshop.ready or workshop.world!=world:return
	else:
		workshop=IndependentSession.new(_development_fixture_mode)
		if not workshop.configure(world,profile_catalog.production_catalog):return
	workshop.set_site_read_guard(func():return living!=null and living.focus_job==null and living.ready_for_life and living.world==world and living._at_boundary() and workshop.synchronized(_current_game_day()))
	workshop.set_site_async_generation(true)
	building_presenter.bind(world,workshop.construction)
	building_presenter.bind_farms(workshop.farms)
	building_presenter.bind_lighting(workshop.lighting)
	profile_catalog.construction_catalog=workshop.construction
	profile_catalog.bind_gameplay_scope(world,living.ecology if living!=null else null,workshop.production)
	construction_panel.bind(workshop.construction,workshop.production,_workshop_context,_workshop_command)
	construction_panel.bind_route_planner(_route_strip_quote)
	construction_panel.bind_density_redevelopment(_density_redevelopment_quote)
	construction_panel.bind_livestock_keeper_options(workshop.livestock_keeper_options)
	construction_panel.bind_livestock_supply_check(workshop.livestock_supply_check)
	construction_panel.bind_notice_board(_public_notice_board_view)
	construction_panel.bind_weather_refuge(_weather_refuge_view)
	construction_panel.bind_material_trade(_material_trade_view,_material_trade_quote,_material_barter_quote)
	if recipe_book!=null:recipe_book.bind_workshop(workshop.construction,workshop.production,_workshop_context)
	workshop_dirty=true;workshop_last_day=-1;workshop_save="";pending_gather={};selected_natural_id="";pending_discovery=false;pending_loose=""

# Cache copied owner projections by world, revision and completed day.
# UI polling asks only a cheap readiness/epoch check on an unchanged day.
func _settlement_needs_view()->Dictionary:
	if workshop==null or not workshop.ready or living==null or not living.ready_for_life or living.focus_job!=null or living.world!=world or worker!=null:
		return {"ok":false,"reason":"Workshop preparing. Settle a local area first."}
	if not workshop.synchronized(_current_game_day()):
		return {"ok":false,"reason":"Workshop advancing. Wait for its completed game day."}
	var owner=workshop.construction
	var owner_key:=str(owner.get_instance_id())+":"+str(owner.view_binding_revision())
	var key:Array=[owner_key,owner.current_day(),_needs_revision,workshop_dirty]
	if key!=_needs_cache_key:
		_needs_cache=owner.settlement_needs_snapshot()
		_needs_cache["quotas"]=workshop.quota_view()
		if workshop.survival!=null:_needs_cache["thermal_clothing"]=workshop.survival.thermal_clothing_view()
		if workshop.survival!=null:_needs_cache["vulnerable_rations"]=workshop.survival.vulnerable_ration_view()
		if workshop.hygiene!=null and workshop.survival!=null:_needs_cache["preventive_wash"]=workshop.hygiene.preventive_view(workshop.survival,workshop.current_techs(),workshop.current_era())
		_needs_cache["owner_key"]=owner_key;_needs_cache_key=key
	return _needs_cache

func _economy_identity()->String:
	if workshop==null or not workshop.ready:return ""
	var owner=workshop.construction
	return str(owner.get_instance_id())+":"+str(owner.view_binding_revision())

func _economy_settled()->bool:
	return workshop!=null and workshop.ready and living!=null and living.ready_for_life and living.focus_job==null and living.world==world and worker==null and living._at_boundary() and workshop.synchronized(_current_game_day())

func _economy_view(mode:String,query:String,offset:int)->Dictionary:
	if mode=="close":_economy_ledger.cancel_partial();return {}
	var settled:=_economy_settled()
	var quotas:Array=[]
	if settled and mode=="targets":quotas=_settlement_needs_view().get("quotas",[])
	var view:Dictionary=_economy_ledger.page(workshop.production if workshop!=null and workshop.ready else null,_economy_identity(),settled,_current_game_day(),mode,query,offset,quotas)
	if mode=="flows" and view.get("settled",false):
		# At most one exact receipt lookup per displayed external row. Never
		# scan ecology histories or infer an asset from a similar resource name.
		for row in view.rows:
			if row.get("kind")=="external":_economy_external_source(row)
	return view

func _economy_external_source(row:Dictionary)->void:
	var id:String=row.id;var seed_text:=str(world.world_seed)
	var proof:Dictionary={};var asset:=""
	var gather_prefix:="gather:"+seed_text+":"
	var loose_prefix:="loose:"+seed_text+":"
	var water_prefix:="utility:rain:"+seed_text+":"
	if id.begins_with(gather_prefix) and workshop.gathering!=null:
		proof=workshop.gathering.receipts.get(id.substr(gather_prefix.length()),{})
		asset=str(proof.get("asset",""))
	elif id.begins_with(loose_prefix) and workshop.loose!=null:
		proof=workshop.loose.receipts.get(id.substr(loose_prefix.length()),{})
	elif id.begins_with(water_prefix) and workshop.water_service!=null:
		proof=workshop.water_service.collections.get(id.substr(water_prefix.length()),{})
		var instance:Dictionary=workshop.construction.get_instance(str(proof.get("instance_id","")))
		asset=str(instance.get("definition_id",""))
	elif id.begins_with("carcass:"+seed_text+":") and living!=null and living.ecology!=null:
		proof=living.ecology.carcass_claims.get(id,{})
	if proof.is_empty() or proof.get("receipt_id")!=id or row.outputs.is_empty() or proof.get("resource_id")!=row.outputs[0].id or int(proof.get("units",-1))!=int(row.outputs[0].units):return
	row["source_id"]=str(proof.get("source_id",proof.get("instance_id","")))
	if not asset.is_empty():row["source_asset"]=asset

func _open_economy_target(identity:String,kind:String,id:String)->bool:
	if not _economy_settled() or identity!=_economy_identity():return false
	if kind=="quota":return _open_needs_target(identity,kind,id)
	if kind not in ["resource","recipe","asset"] or recipe_book==null:return false
	if map_open:_toggle_map()
	if cultivation_panel!=null:cultivation_panel.hide()
	if construction_panel!=null:construction_panel.hide()
	if gather_panel!=null:gather_panel.hide()
	if profile_panel!=null:profile_panel.close_profile()
	if kind=="asset":return recipe_book.open_asset_reference(id)
	return recipe_book.open_resource_reference(id) if kind=="resource" else recipe_book.open_recipe_reference(id)

func _open_needs_target(owner_key:String,kind:String,id:String)->bool:
	var view:=_settlement_needs_view()
	if not view.get("ok",false) or view.get("owner_key")!=owner_key:return false
	if not construction_panel.focus_queue_item(kind,id):return false
	if map_open:_toggle_map()
	if cultivation_panel!=null:cultivation_panel.hide()
	if recipe_book!=null:recipe_book.hide()
	if gather_panel!=null:gather_panel.hide()
	if profile_panel!=null:profile_panel.close_profile()
	construction_panel.show()
	return true

func _route_strip_quote(request:Dictionary)->Dictionary:
	if workshop==null or not workshop.ready or living==null or worker!=null or map_open:return {"ok":false,"pending":true,"reason":"Wait for the local world and workshop boundary","rows":[]}
	return workshop.route_strip_quote(request,_current_game_day())

func _density_redevelopment_quote(id:String)->Dictionary:
	if workshop==null or not workshop.ready or living==null or worker!=null or map_open:return {"ok":false,"reason":"Wait for the local world boundary."}
	return workshop.density_redevelopment_quote(id,_current_game_day())

func _weather_refuge_view(id:String)->Dictionary:
	if workshop==null or workshop.survival==null or not workshop.synchronized(_current_game_day()):return {}
	return workshop.survival.thermal.refuge_view(id,_current_game_day())

func _workshop_context()->Dictionary:
	if workshop==null or not workshop.ready:return {}
	var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	return workshop.context(ll[0],ll[1])

func _calendar_gate(game_day:int)->bool:
	if camp_picker!=null:return false
	if workshop!=null and workshop.extinct() and workshop.synchronized(game_day):return false
	return workshop==null or not workshop.ready or workshop.synchronized(game_day)

func _current_game_day()->int:
	if living==null or living.ecology==null:return 0
	return int(living.ecology.tick)/21600

func _workshop_command(cmd:Dictionary)->Dictionary:
	if camp_picker!=null:return {"ok":false,"reason":"Place the settlement marker first"}
	if workshop!=null and workshop.extinct():return {"ok":false,"reason":"Settlement ended: no living citizens remain"}
	if living==null or living.focus_job!=null or not living.ready_for_life or workshop==null:return {"ok":false,"reason":"World is preparing"}
	var result:Dictionary={}
	if str(cmd.get("action",""))=="clear_site_obstruction":
		if cmd.get("api")!=1 or not cmd.get("definition_id") is String or not cmd.get("source_id") is String:return {"ok":false,"reason":"Invalid clear site command"}
		var ctx:=_workshop_context()
		if not ctx.has("lat") or not ctx.has("lon"):return {"ok":false,"reason":"Select an actual world location"}
		# Ignore submitted actor/footprint coordinates; use trusted current context.
		var site:Dictionary=construction_panel._site_context() if construction_panel.visible and construction_panel._current_def==str(cmd.definition_id) else ctx
		result=workshop.clear_site_obstruction(living.ecology,str(cmd.definition_id),float(site.lat),float(site.lon),str(cmd.source_id),float(ctx.lat),float(ctx.lon),_current_game_day(),cmd.get("orientation_deg",0),site.get("plot_width",0),site.get("plot_depth",0))
		if result.ok:
			living.accept_gather_visual(result.source_id,result.asset,result.kind)
			living.message="Cleared actual tree; recovered %d %s units"%[int(result.units),str(result.resource_id)]
	elif str(cmd.get("action",""))=="queue_site_clearance":
		if cmd.get("api")!=1 or not cmd.get("definition_id") is String or cmd.size()!=4 or not construction_panel.visible or construction_panel._current_def!=str(cmd.definition_id):return {"ok":false,"reason":"Confirm the currently reviewed construction site"}
		var site:Dictionary=construction_panel._site_context()
		if not site.has("lat") or not site.has("lon"):return {"ok":false,"reason":"Review a valid site"}
		result=workshop.queue_site_clearance(living.ecology,str(cmd.definition_id),float(site.lat),float(site.lon),_current_game_day(),cmd.get("orientation_deg",0),site.get("plot_width",0),site.get("plot_depth",0))
	elif str(cmd.get("action",""))=="cancel_site_clearance":
		if cmd.get("api")!=1 or cmd.size()!=2:return {"ok":false,"reason":"Invalid clearance cancellation"}
		result=workshop.cancel_site_clearance(_current_game_day())
	elif str(cmd.get("action",""))=="search_wild_animals":
		var ctx:=_workshop_context()
		if ctx.is_empty() or cmd.size()!=2 or cmd.get("api")!=1:return {"ok":false,"reason":"Select a real wilderness location"}
		result=workshop.search_wild_animals(float(ctx.lat),float(ctx.lon),_current_game_day())
		if result.get("ok",false):living.message=str(result.reason)
	elif str(cmd.get("action",""))=="search_wild_seeds":
		var ctx:=_workshop_context()
		if ctx.is_empty():return {"ok":false,"reason":"Select a real wilderness location"}
		result=workshop.search_wild_seeds(float(ctx.lat),float(ctx.lon),_current_game_day())
		if result.get("ok",false):living.message=str(result.get("reason","Seeds found"))
	elif str(cmd.get("action","")) in ["plant_hazel","harvest_hazel","plant_crop","harvest_plot","irrigate_crop"]:
		var ctx:=_workshop_context()
		if not ctx.has("lat") or not ctx.has("lon"):return {"ok":false,"reason":"Select an actual world location"}
		result=workshop.command_cultivation(living.ecology,cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
		if result.ok:
			living.message=str(result.reason)
			cultivation_last_refresh=-1000
	elif str(cmd.get("action","")) in ["portable_relocate","portable_cancel"]:
		var ctx:=_workshop_context()
		if ctx.is_empty():return {"ok":false,"reason":"Select a genuine local target."}
		result=workshop.command_portable_shelter(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
	elif str(cmd.get("action","")) in ["confirm_material_trade","confirm_material_barter"]:
		var ctx:=_workshop_context()
		if not ctx.has("lat") or not ctx.has("lon"):return {"ok":false,"reason":"Select a genuine local trade yard."}
		result=workshop.command_material_barter(cmd,float(ctx.lat),float(ctx.lon),_current_game_day()) if str(cmd.action)=="confirm_material_barter" else workshop.command_material_trade(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
	elif str(cmd.get("action","")) in ["surface_bind","surface_clear"]:
		var ctx:=_workshop_context()
		if ctx.is_empty():return {"ok":false,"reason":"Select an actual collection worksite."}
		result=workshop.command_surface_worksite(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
	elif str(cmd.get("action","")) in ["set_outdoor_light","commission_solar_light","retire_solar_light","commission_oil_fixture"]:
		var ctx:=_workshop_context()
		if ctx.is_empty():return {"ok":false,"reason":"Select an actual lamp."}
		result=workshop.command_outdoor_light(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
	elif str(cmd.get("action","")) in ["raw_tank_transfer","raw_tank_withdraw","raw_tank_cancel"]:
		var ctx:=_workshop_context()
		if ctx.is_empty():return {"ok":false,"reason":"Select an actual water facility"}
		result=workshop.command_raw_water_tank(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
	elif str(cmd.get("action","")) in ["haul_assemble","haul_cancel_assembly","haul_request","haul_cancel","haul_replenish_set","haul_replenish_remove"]:
		var ctx:=_workshop_context()
		if ctx.is_empty():return {"ok":false,"reason":"Select an actual depot location"}
		result=workshop.command_haul(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
	elif str(cmd.get("action","")) in ["cache_deposit","cache_retrieve","cache_filter"]:
		var ctx:=_workshop_context()
		if not ctx.has("lat") or not ctx.has("lon"):return {"ok":false,"reason":"Select an actual world location"}
		result=workshop.command_local_cache(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
	elif str(cmd.get("action",""))=="collect_rainwater":
		var ctx:=_workshop_context()
		if not ctx.has("lat") or not ctx.has("lon"):return {"ok":false,"reason":"Select an actual world location"}
		result=workshop.command_local_water(cmd,float(ctx.lat),float(ctx.lon),_current_game_day())
		if result.ok:living.message="Collected %d raw rainwater units (not potable)"%int(result.units)
	else:result=workshop.command(cmd,_current_game_day())
	if cmd.get("action","")=="paste_blueprint" and result.get("planned_ids",[]) is Array and not result.get("planned_ids",[]).is_empty():
		_virtual_marker_dirty=true
		if city_journal!=null:
			for id in result.planned_ids:
				var row:Dictionary=workshop.construction.get_instance(str(id))
				if not row.is_empty():
					var definition:Dictionary=workshop.construction.definition(str(row.get("definition_id","")))
					city_journal.track_project(str(id),str(definition.get("name","Building")))
			city_journal.record(_current_game_day(),str(result.get("reason","District plans accepted.")),"result")
	if result.get("ok",false):
		_virtual_marker_dirty=true
		# Same-day demolition/relocation can change heating coverage even if
		# no available stock changes. Invalidate the live advisory on success.
		_journal_reserve_key=[]
		if city_journal!=null and not (_journal_tax_choice_active and str(cmd.get("action",""))=="set_origincoin_tax") and str(cmd.get("action","")) in ["answer_immigration","set_origincoin_tax","place","redevelop_housing_density","repair","plant_hazel","plant_crop","harvest_hazel","harvest_plot","irrigate_crop","cancel","search_wild_seeds","farm_sow","farm_harvest","farm_auto_harvest","demolish","haul_assemble","haul_cancel_assembly","haul_request","haul_cancel","raw_tank_transfer","raw_tank_withdraw","raw_tank_cancel","surface_bind","surface_clear","portable_relocate","portable_cancel","set_livestock_breeding_target","set_livestock_supply_priority","set_livestock_welfare_triage","set_livestock_protect_staples","set_livestock_preferred_keeper"]:
			var action:String=str(cmd.action)
			var text:String=str(result.get("reason",""))
			if action=="demolish":
				var event:Dictionary=result.get("demolition",{})
				text="Building removed; recovered "+str(event.get("refund_pct",0))+"% of eligible paid materials (rounded down)."
			if action=="redevelop_housing_density" and result.get("instance") is Dictionary:
				var building:Dictionary=workshop.construction.definition(str(result.instance.definition_id))
				city_journal.track_project(str(result.instance.id),str(building.name))
				text="Redeveloped old shelter site; %s planned (new beds only on completion). Recovered %d%% of paid materials."%[str(building.name),int(result.demolition.refund_pct)]
			if action=="place" and result.get("instance") is Dictionary:
				var building:Dictionary=workshop.construction.definition(str(cmd.get("definition_id","")))
				var name:String=str(building.get("name","Building"))
				city_journal.track_project(str(result.instance.id),name);text=name+" construction planned."
			if text.is_empty():text=action.capitalize().replace("_"," ")+" accepted."
			city_journal.record(_current_game_day(),text,"result")
	workshop_dirty=true
	return result

func _open_asset_reference(asset_id:String)->void:
	if map_open or recipe_book==null or profile_panel==null or not profile_panel.visible:return
	if str(profile_panel.current.get("asset_id",""))!=asset_id:return
	if workshop!=null and workshop.ready:profile_catalog.bind_gameplay_scope(world,living.ecology if living!=null else null,workshop.production)
	if recipe_book.open_asset_reference(asset_id):
		profile_panel.close_profile();gather_panel.hide();construction_panel.hide()

func _open_supply_reference(resource_id:String)->void:
	if map_open or not construction_panel.visible or resource_id!=construction_panel._supply_id or resource_id.is_empty():return
	if recipe_book.open_resource_reference(resource_id):
		construction_panel.hide();gather_panel.hide();profile_panel.close_profile()

func _open_city_stock_guide(resource_id:String)->bool:
	if map_open or recipe_book==null or workshop==null or not workshop.ready or not workshop.catalog.has_resource(resource_id):return false
	if not recipe_book.open_resource_reference(resource_id):return false
	_hide_planning_panel()
	if haul_panel!=null:haul_panel.hide()
	if cultivation_panel!=null:cultivation_panel.hide()
	if gather_panel!=null:gather_panel.hide()
	if profile_panel!=null:profile_panel.close_profile()
	construction_panel.hide()
	return true

func _open_stock_reference(resource_id:String)->void:
	if map_open or not construction_panel.visible or resource_id!=construction_panel._selected_stock_id:return
	if recipe_book.open_resource_reference(resource_id):
		construction_panel.hide();gather_panel.hide();profile_panel.close_profile()

func _wildlife_reference_rows()->Array[Dictionary]:
	if workshop==null or living==null or living.ecology==null or living.world!=world:return []
	return workshop.wildlife_observations.list_reference(living.ecology)

func _toggle_recipe_book()->void:
	_hide_planning_panel()
	if haul_panel!=null:haul_panel.hide()
	if recipe_book==null:return
	if cultivation_panel!=null:cultivation_panel.hide()
	if gather_panel!=null:gather_panel.hide()
	if profile_panel!=null:profile_panel.close_profile()
	construction_panel.hide()
	if recipe_book.visible:recipe_book.hide()
	else:recipe_book.open_guide()

func _show_site_quote(quote:Dictionary)->void:
	if site_footprint==null:return
	var browsing:bool=is_instance_valid(build_catalog) and build_catalog.visible
	if browsing or not construction_panel.visible or map_open or worker!=null or quote.is_empty():
		site_footprint.clear();return
	if quote.has("strip"):
		site_footprint.show_strip(world,quote.strip,day)
	else:site_footprint.show_quote(world,quote,day)

func _city_journal_tick()->void:
	if city_journal==null or workshop==null or not workshop.ready or workshop.camp==null or not _economy_settled():return
	var d:=_current_game_day()
	if is_instance_valid(planning_coverage_mesh) and planning_coverage_mesh.visible and planning_coverage_mesh.report_day!=d:planning_coverage_mesh.clear()
	var ms:=Time.get_ticks_msec()
	if city_journal.last_day!=d:
		city_journal.begin_owner_catchup()
		var prior_day:int=city_journal.visible_prior(city_journal.last_day,d)
		if workshop.survival!=null:
			for event in workshop.survival.report_since(prior_day):
				var caption:String=str(event.text)
				if event.has("entity_id") and event.has("cause") and event.get("profession","")=="" and workshop.safety!=null:
					var profession:String=workshop.careers.last_profession(str(event.entity_id)) if workshop.careers!=null else workshop.safety.last_profession(str(event.entity_id))
					if not profession.is_empty():caption="%s (last duty: %s) died: %s."%[event.name,profession,event.cause]
				city_journal.record(int(event.day),caption,"event")
			city_journal.observe_population_months(prior_day,d,workshop.survival)
			if workshop.extinct():
				city_journal.record(d,"Settlement ended: no living citizens remain.","event");living.game_speed=0.0
		if workshop.safety!=null:
			for event in workshop.safety.report_since(prior_day):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.education!=null:
			for event in workshop.education.report_since(prior_day,workshop.survival):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.careers!=null:
			for event in workshop.careers.report_since(prior_day):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.civic!=null:
			for event in workshop.civic.report_since(prior_day):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.haul!=null:
			var assignments:Array=workshop.haul.daily_assignments(d)
			if not assignments.is_empty():city_journal.record(d,"%d named workers completed real carrier assembly or travel work."%assignments.size(),"result")
			for completed_day in workshop.haul.regional_report_days(prior_day,d):
				for cargo in workshop.haul.regional_report(completed_day):
					var resource:String=workshop.catalog.resource_name(str(cargo.resource))
					var destination:String=str(cargo.destination) if cargo.status=="delivered" else str(cargo.source)
					var depot:Dictionary=workshop.construction.get_instance(destination)
					var depot_name:String=str(workshop.construction.definition(str(depot.get("definition_id",""))).get("name",destination)) if not depot.is_empty() else destination
					var text:="Regional freight delivered %d %s to %s."%[int(cargo.units),resource,depot_name] if cargo.status=="delivered" else "Regional freight returned %d %s to %s."%[int(cargo.units),resource,depot_name] if cargo.dispatched else "Regional freight cancelled before departure; no cargo moved."
					if int(cargo.lost)>0:text+=" Spoilage: %d units."%int(cargo.lost)
					if int(cargo.fee)>0:text+=" Freight charge: %d OriginCoin."%int(cargo.fee)
					city_journal.record(completed_day,text,"result")
		if workshop.surface_worksites!=null:
			var surface_shifts:Array=workshop.surface_worksites.daily_assignments(d)
			if not surface_shifts.is_empty():
				var collected_units:=0
				for shift in surface_shifts:collected_units+=int(shift.units)
				city_journal.record(d,"%d surface collectors brought %d finite material units to the settlement."%[surface_shifts.size(),collected_units],"result")
		if workshop.snack_market!=null:
			for event in workshop.snack_market.report_since(prior_day):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.hygiene!=null:
			for event in workshop.hygiene.report_since(prior_day):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.leisure!=null:
			for event in workshop.leisure.report_since(prior_day):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.water_service!=null:
			var collectors:Array=workshop.water_service.staffed_assignments(d)
			if not collectors.is_empty():
				var units:=0
				for collector in collectors:units+=int(collector.units)
				city_journal.record(d,"%d water collectors carried %d raw rainwater units from working catchments."%[collectors.size(),units],"result")

		if workshop.money!=null:
			for event in workshop.money.report_since(prior_day,workshop.survival):city_journal.record(int(event.day),str(event.text),"event")
		if workshop.gathering!=null:
			var ecology=workshop.gathering.ecology
			for hunt in ecology.hunting_state.records.values():
				if int(hunt.day)<=prior_day or int(hunt.day)>d:continue
				var items:PackedStringArray=[]
				for claim_id in hunt.claim_ids:
					var claim:Dictionary=ecology.carcass_claims.get(claim_id,{})
					if not claim.is_empty():items.append("%d %s"%[int(claim.units),workshop.catalog.resource_name(str(claim.resource_id))])
				if not items.is_empty():city_journal.record(int(hunt.day),"Hunting expedition returned: "+", ".join(items),"result")
		if workshop.farms!=null:
			for event in workshop.farms.report_since(prior_day):city_journal.record(int(event.day),str(event.text),"event")
			for cycle in workshop.farms.rows.values():
				var harvested:int=int(cycle.harvest_day)
				if harvested>prior_day and harvested<=d:
					var crop:Dictionary=workshop.farms.CROPS[cycle.crop]
					var units:int=workshop.farms.harvested_units(str(cycle.id))
					var straw:int=workshop.farms.harvested_straw_units(str(cycle.id))
					var caption:="Farm harvest completed: %d %s"%[units,workshop.catalog.resource_name(str(crop.get("output",cycle.crop)))]
					if straw>0:caption+=" and %d wheat straw"%straw
					city_journal.record(harvested,caption+".","result")

		var point:Array=workshop.camp.point
		var climate:Dictionary=world.sample(point[0],point[1],180+d).get("climate",{})
		var hazard:="Storm" if climate.get("storm",false) else "Drought" if climate.get("drought",false) else "Freezing conditions" if climate.get("freeze",false) else ""
		if workshop.survival!=null and workshop.survival.has_method("immigration_offer"):
			var offer:Dictionary=workshop.survival.immigration_offer(d)
			if offer.get("open",false) and int(offer.wave)>prior_day:
				city_journal.record(d,"%d travelers request settlement. Open Workers → Staffing by day %d to answer."%[offer.size,offer.deadline],"event")
		city_journal.observe_calendar(d,workshop.living_population(),hazard)
		city_journal.end_owner_catchup()
	elif ms-_journal_poll_ms<500:return
	_journal_poll_ms=ms
	if workshop.money!=null and workshop.survival!=null:
		city_journal.retire_tax_policy(d)
	city_journal.observe_projects(d,_settlement_needs_view(),workshop.construction)

func _city_reserve_alerts()->Array[Dictionary]:
	if not _economy_settled() or workshop.survival==null or workshop.camp==null:_journal_diet={};_journal_reserve_key=[];return []
	var key:Array=[_city_inventory_revision(),workshop.survival.get_instance_id(),workshop.survival.last_day]
	if key==_journal_reserve_key:return _journal_reserve_alerts
	_journal_reserve_key=key;_journal_reserve_alerts=[]
	_journal_diet=workshop.survival.diet_view(int(workshop.survival.last_day))
	var reserve:Dictionary=workshop.survival.ration_reserve_view()
	var accessible:=_city_accessible_rations()
	reserve.food+=int(accessible.get("hazelnut",0));reserve.water+=int(accessible.get("rainwater",0))
	var people:int=reserve.population
	if people<=0:return _journal_reserve_alerts
	# Warn early from actual available eligible stock, never overcount
	# reserved materials or promise future deliveries.
	for pair in [["Food","food"],["Water","water"]]:
		var amount:int=reserve[pair[1]]
		if amount>people*3:continue
		var severity:="Critical" if amount<people else "Low reserve"
		_journal_reserve_alerts.append({"group":pair[0],"severity":severity,"text":"%s: %d eligible rations available for %d living residents. %.1f days at current population, assuming no new supply."%[pair[0],amount,people,float(amount)/float(people)]})
	var winter:Dictionary=workshop.survival.winter_reserve_view(int(workshop.survival.last_day))
	if not winter.is_empty() and int(winter.deficit)>0:
		_journal_reserve_alerts.append({"group":"Energy","severity":"Low heat reserve","text":"%d-day camp forecast: %d heating days, low %.1f°C. %d dry firewood available; up to %d needed for current occupied homes and camp hearth coverage. %d residents outside projected coverage. Actual work locations and clothing may change demand."%[winter.horizon,winter.cold_days,winter.low,winter.available,winter.required,winter.uncovered]})
	if _journal_diet.get("narrow",false):
		_journal_reserve_alerts.append({"group":"Food","severity":"Narrow diet variety","text":"The last seven completed days used only one identified food group in actual ration receipts. Check fruit, vegetables, grain and protein supplies. This does not diagnose resident health."})
	return _journal_reserve_alerts

func _city_journal_view()->Dictionary:
	if city_journal==null:return {}
	var ready:=_economy_settled()
	var available:int=int(workshop.construction.workforce_snapshot().available) if ready and not city_journal.is_tax_pending() else 0
	var state:Dictionary={"day":_current_game_day(),"entries":city_journal.entries,"pending":city_journal.pending,"available_workers":available,"ready":ready,"reserve_alerts":_city_reserve_alerts()}
	if workshop!=null and workshop.survival!=null:
		state["diet"]=_journal_diet
		state["history_owner"]=str(workshop.survival.get_instance_id());state["history_day"]=int(workshop.survival.last_day)
	return state

func _city_life_history_view(filter:String,query:String,cursor:Dictionary,direction:String)->Dictionary:
	if workshop==null or not workshop.ready or workshop.survival==null:return {"ok":false,"pending":true}
	var day:int=workshop.survival.last_day
	if not workshop.synchronized(day):return {"ok":false,"pending":true}
	var page:Dictionary=workshop.survival.life_history_page(day,filter,query,cursor,direction,workshop.careers,workshop.safety)
	return {"ok":false,"pending":false} if page.is_empty() else page

func _city_journal_choice(choice:String)->void:
	if city_journal==null or city_journal.pending.is_empty() or not _economy_settled():return
	var d:=_current_game_day()
	var id:String=str(city_journal.pending.id)
	if city_journal.is_tax_pending():
		city_journal.retire_tax_policy(d)
		return
	if choice not in ["one","two","defer"]:return
	if choice=="defer":
		city_journal.resolve(d,choice,{});return
	var current:Dictionary=workshop.construction.get_instance(id)
	var progress:Dictionary=workshop.construction.progress(id)
	if current.is_empty() or current.get("status") not in ["planned","building","repairing"] or int(current.get("crew",0))!=0 or not progress.get("material_shortage",{}).is_empty():
		city_journal.record(d,"Crew request no longer valid; no assignment was made.","result");city_journal.pending={};return
	var result:=_workshop_command({"api":1,"action":"set_crew","instance_id":id,"workers":1 if choice=="one" else 2})
	city_journal.resolve(d,choice,result)

func _city_research_view(category:String="All",offset:int=0,limit:int=80,search:String="",branch:String="",status_filter:String="all")->Dictionary:
	if workshop==null or not workshop.ready:return {}
	var state:Dictionary=workshop.research_view(category,offset,limit,search,branch,status_filter)
	if not _economy_settled():
		state["calendar_busy"]=true
		for row in state.get("nodes",[]):row.ready=false
	return state

func _city_research_buy(id:String)->Dictionary:
	if not _economy_settled():return {"ok":false,"reason":"Wait for completed simulation work"}
	var result:=_workshop_command({"api":1,"action":"research_unlock","research_id":id})
	if result.get("ok",false) and city_journal!=null:city_journal.record(_current_game_day(),str(result.reason)+" • "+str(result.buildings)+" related buildings, "+str(result.get("methods",0))+" methods researched.","result")
	return result

func _city_workforce_view()->Dictionary:
	if workshop==null or workshop.survival==null or workshop.careers==null or not workshop.synchronized(workshop.construction.current_day()):return {}
	var careers:Dictionary=workshop.careers.view()
	var actual:Dictionary=careers.get("actual_shifts",{})
	var roles:Dictionary=careers.get("implemented_roles",{})
	var counts:Dictionary={}
	for role in roles.values():counts[str(role)]=0
	var available:Dictionary={}
	for person in workshop.survival.workforce_residents():available[str(person.entity_id)]=true
	var residents:Array=[]
	var active_money:bool=workshop.money!=null and workshop.money.purchase_state().get("active",false)
	for person in workshop.survival.living_residents():
		var id:String=str(person.entity_id);var shift:Dictionary=actual.get(id,{})
		var child:bool=int(person.age_years)<18
		var duty:String=str(roles.get(shift.get("role",""),"")) if not shift.is_empty() else ""
		var status:String=duty if not duty.is_empty() else "Child / student age" if child else "Withholding work" if not available.has(id) else "No recorded shift"
		var station:=""
		if not shift.is_empty():
			var station_id:String=str(shift.get("station",""))
			if station_id.begins_with("BUILDJOB-"):station_id=str(workshop.production.job(station_id).get("station_instance",""))
			var built:Dictionary=workshop.construction.get_instance(station_id)
			if not built.is_empty():
				station=str(workshop.construction.definition(str(built.definition_id)).get("name",""))
				if shift.get("role")=="craftsman" and Industry.is_specialized(str(built.definition_id)):status=Industry.profession(str(built.definition_id))
			if workshop.careers.has_method("workplace_specialty"):
				var specialty:Dictionary=workshop.careers.workplace_specialty(id,workshop.production)
				if not str(specialty.get("recipe_name","")).is_empty():station+=" · "+str(specialty.recipe_name)
		var row:Dictionary={"id":id,"name":str(person.display_name),"age":int(person.age_years),"role":status,"station":station,"preference":"" if child else str(workshop.careers.profile(id).get("preferred",""))}
		var crisis:Dictionary=workshop.survival.crisis_status(id)
		if int(crisis.get("illness_days",0))>0:row["health_note"]="Ill; %d game day(s) remaining"%int(crisis.illness_days)
		var injury:Dictionary=workshop.survival.occupational_status(id)
		if not injury.is_empty():row["health_note"]="Occupational recovery; %d game day(s) remaining"%maxi(0,int(injury.until)-int(workshop.survival.last_day))
		if crisis.get("tax_strike",false):row["labor_note"]="Voluntary income-tax strike"
		if active_money and not child:row["paid"]=int(workshop.money.profile(id).get("last_income",0))
		residents.append(row);counts[status]=int(counts.get(status,0))+1
	return {"day":int(careers.get("day",0)),"population":residents.size(),"available":available.size(),"worked":actual.size(),"counts":counts,"residents":residents,"crisis":workshop.survival.crisis_view()}

func _material_trade_view(instance_id:String)->Dictionary:
	if workshop==null or world==null or not workshop.ready or living==null or worker!=null or map_open:return {"ok":false,"reason":"Wait for a completed local city day."}
	var p:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	return workshop.material_trade_view(instance_id,p[0],p[1],_current_game_day())

func _material_trade_quote(instance_id:String,kind:String,resource:String,units:int)->Dictionary:
	if workshop==null or world==null or not workshop.ready or living==null or worker!=null or map_open:return {"ok":false,"reason":"Wait for a completed local city day."}
	var p:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	return workshop.material_trade_quote(instance_id,kind,resource,units,p[0],p[1],_current_game_day())

func _material_barter_quote(instance_id:String,give:String,give_units:int,take:String)->Dictionary:
	if workshop==null or world==null or not workshop.ready or living==null or worker!=null or map_open:return {"ok":false,"reason":"Wait for a completed local city day."}
	var p:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	return workshop.material_barter_quote(instance_id,give,give_units,take,p[0],p[1],_current_game_day())

func _public_notice_board_view(instance_id:String)->Dictionary:
	if workshop==null or world==null or not workshop.ready or living==null or worker!=null or map_open:return {"ok":false,"reason":"Wait for a completed local city day."}
	var context:=_workshop_context()
	if not context.has("lat") or not context.has("lon"):return {"ok":false,"reason":"Select a local board."}
	return workshop.notice_board_view(instance_id,float(context.lat),float(context.lon),_current_game_day(),city_journal)

func _city_staffing_view()->Dictionary:
	if workshop==null or workshop.survival==null or workshop.careers==null or workshop.education==null:return {}
	var day:int=workshop.construction.current_day()
	if not workshop.synchronized(day):return {}
	var state:=StaffingReport.build(day,workshop.construction,workshop.production,workshop.survival,workshop.careers,workshop.education,workshop.current_techs(),workshop.current_era())
	if not state.is_empty():
		state["demographics"]=workshop.survival.population_planning_report(day)
		if not state.demographics.is_empty():
			var cohorts:=DemographicCohorts.build(day,workshop.survival,int(state.demographics.population))
			if not cohorts.is_empty():state.demographics["cohorts"]=cohorts
		state["immigration"]=workshop.survival.immigration_offer(day)
	return state

func _answer_immigration(wave:int,accept:bool)->Dictionary:
	if not _economy_settled():return {"ok":false,"reason":"Wait for completed simulation work"}
	var result:=_workshop_command({"api":1,"action":"answer_immigration","wave":wave,"accept":accept})
	if result.get("ok",false):
		_needs_cache_key=[]
		_journal_reserve_key=[]
		_sync_city_population()
	return result

func _city_finance_view()->Dictionary:
	if workshop==null or workshop.money==null:return {}
	var state:Dictionary=workshop.money.view();state["ready"]=_economy_settled() and not workshop.extinct()
	if workshop.survival!=null:
		state["wellbeing"]=workshop.survival.mean_wellbeing()
		if workshop.snack_market!=null:state["retail_reserve"]=workshop.snack_market.reserve_view(workshop.survival)
	return state

func _city_tax_rate(_percent:int)->Dictionary:
	return {"ok":false,"reason":"Taxation is retired. Sell actual goods to earn OriginCoin."}

func _city_clothing_distribution(enabled:bool)->Dictionary:
	if not _economy_settled():return {"ok":false,"reason":"Wait for completed simulation work"}
	var result:Dictionary=_workshop_command({"api":1,"action":"set_thermal_clothing_distribution","enabled":enabled})
	if result.get("ok",false):_needs_cache_key=[]
	return result

func _city_vulnerable_ration_priority(enabled:bool)->Dictionary:
	if not _economy_settled():return {"ok":false,"reason":"Wait for completed simulation work"}
	var result:Dictionary=_workshop_command({"api":1,"action":"set_vulnerable_ration_priority","enabled":enabled})
	if result.get("ok",false):_needs_cache_key=[]
	return result

func _city_preventive_wash_priority(enabled:bool)->Dictionary:
	if not _economy_settled():return {"ok":false,"reason":"Wait for completed simulation work"}
	var result:Dictionary=_workshop_command({"api":1,"action":"set_preventive_wash_priority","enabled":enabled})
	if result.get("ok",false):_needs_cache_key=[]
	return result

func _city_retail_reserve(days:int)->Dictionary:
	if not _economy_settled():return {"ok":false,"reason":"Wait for completed simulation work"}
	return _workshop_command({"api":1,"action":"set_retail_ration_reserve","days":days})

func _city_storage_view(cursor:String,direction:String)->Dictionary:
	if workshop==null or world==null or not workshop.ready or workshop.camp==null:return {}
	var point:Array=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
	return workshop.storage_logistics_view(point[0],point[1],workshop.construction.current_day(),cursor,direction)

# The stock owner increments its economy revision on actual inventory
# changes and restoration. Include identity to invalidate across owners.
func _city_inventory_revision()->String:
	if workshop==null or not workshop.ready or workshop.production==null:return ""
	# Tank arrival changes physical custody without changing its reserved
	# ledger amount. Its completed calendar day also invalidates Town stock.
	var tank_day:int=int(workshop.raw_tanks.last_day) if workshop.raw_tanks!=null else -1
	return str(workshop.production.get_instance_id())+":"+str(workshop.production.economy_revision())+":"+str(tank_day)

func _city_inventory()->Dictionary:
	if workshop==null or not workshop.ready:return {}
	return workshop.production.inventory_snapshot()

func _city_accessible_rations()->Dictionary:
	if workshop==null or not workshop.ready:return {}
	return workshop.construction.accessible_starter_rations()

func _city_storage_stock()->Dictionary:
	if workshop==null or not workshop.ready:return {}
	var totals:Dictionary=workshop.construction.storage_owned_stock_snapshot()
	if workshop.raw_tanks!=null:
		var water:Dictionary=workshop.raw_tanks.stored_stock_snapshot()
		for resource in water:totals[resource]=int(totals.get(resource,0))+int(water[resource])
	return totals

func _city_reserved_inventory()->Dictionary:
	if workshop==null or not workshop.ready:return {}
	return workshop.production.reserved_stock_snapshot()

func _city_status()->Dictionary:
	var population:int=workshop.living_population() if workshop!=null and workshop.ready else 0
	# The exact camera surface temperature is already sampled for the HUD.
	var temperature:Variant=_city_temperature
	return {"population":population,"temperature":temperature,"origincoin":workshop.money.purchase_state() if workshop!=null and workshop.money!=null else {},"research_points":workshop.research.points() if workshop!=null and workshop.research!=null else 0,"calendar_catching_up":living!=null and living.city_calendar_credit+0.000001>=CivilCalendar.day_seconds(_current_game_day())}

func _layout_planning_panel()->void:
	if is_instance_valid(planning_panel) and is_instance_valid(ui_root):
		planning_panel.layout_for_viewport(ui_root.size)

func _hide_planning_panel()->void:
	if is_instance_valid(planning_panel) and planning_panel.visible:planning_panel.close_panel()

func _open_planning_panel()->void:
	if not is_instance_valid(planning_panel) or workshop==null or not workshop.ready or camp_picker!=null or map_open:return
	_stop_citizen_follow()
	if planning_panel.visible:
		planning_panel.close_panel();return
	if is_instance_valid(build_catalog) and build_catalog.visible:build_catalog._dismiss()
	if hud_layout!=null:hud_layout.close_details_if_open()
	for panel in [construction_panel,recipe_book,gather_panel,cultivation_panel,haul_panel]:
		if is_instance_valid(panel):panel.hide()
	if is_instance_valid(profile_panel):profile_panel.close_profile()
	ui_root.move_child(planning_panel,-1)
	_layout_planning_panel()
	planning_panel.open_for_world()
	_refresh_virtual_benchmark_visibility()

func _planning_point()->Array:
	if map_open or camp_picker!=null or not _economy_settled():return []
	var ctx:=_workshop_context()
	if not ctx.has("lat") or not ctx.has("lon"):return []
	return [float(ctx.lat),float(ctx.lon)]

func _open_planned_maintenance_site(id:String)->void:
	if not is_instance_valid(planning_panel) or not planning_panel.visible or not is_instance_valid(construction_panel) or workshop==null or not workshop.ready or map_open or not _economy_settled():return
	# Uses the same existing Projects selection and repair review as other
	# navigation entry points. No repair action, escrow or crew mutation.
	if construction_panel.focus_queue_item("project",id):
		planning_panel.close_panel();construction_panel.show()

func _planning_dispatch(raw:Dictionary,requested_day:int)->Dictionary:
	if requested_day!=_current_game_day() or not _economy_settled() or map_open or camp_picker!=null:
		return {"ok":false,"reason":"Calendar or site preparation changed. Review the district again."}
	if raw.get("action") not in ["paste_blueprint","install_sewer","disconnect_sewer"]:return {"ok":false,"reason":"Invalid planning action."}
	return _workshop_command(raw)

func _show_blueprint_quote(quote:Dictionary)->void:
	if site_footprint==null:return
	if not is_instance_valid(planning_panel) or not planning_panel.visible or map_open or worker!=null or quote.is_empty():
		site_footprint.clear();return
	if is_instance_valid(planning_coverage_mesh):planning_coverage_mesh.clear()
	var rows:Variant=quote.get("rows",[])
	if not rows is Array or not site_footprint.show_blueprint(world,rows,day):site_footprint.clear()

func _show_planning_coverage(data:Dictionary)->void:
	if not is_instance_valid(planning_coverage_mesh):return
	if not is_instance_valid(planning_panel) or not planning_panel.visible or map_open or worker!=null or data.is_empty():
		planning_coverage_mesh.clear();return
	if site_footprint!=null:site_footprint.clear()
	planning_coverage_mesh.show_coverage(world,data,day)


func _build_card_research_gate(building_id:String)->String:
	if map_open or workshop==null or not workshop.ready or workshop.camp==null or workshop.research==null:return ""
	return workshop.research.locked_playable_building_family(building_id)

func _build_card_research_title(family:String)->String:
	if workshop==null or workshop.research==null:return ""
	return str(workshop.research.nodes.get(family,{}).get("name",""))

func _open_build_card_research(building_id:String,family:String)->bool:
	if build_catalog==null or not build_catalog.visible or str(build_catalog.selection.get("id",""))!=building_id or family.is_empty() or _build_card_research_gate(building_id)!=family:return false
	return hud_layout.open_research_family(family)

# These coordinates are shared UI-root local units, in the same system
# as the real category and stock rails. Never consume the center of the map.
func _city_build_bounds()->Vector4:
	var rail:Control=hud_layout._city_stock_scroll
	var left:float=rail.position.x+rail.size.x if is_instance_valid(rail) else 8.0
	var journal:Control=hud_layout._journal_button
	if is_instance_valid(journal) and journal.visible:left=maxf(left,journal.position.x+journal.size.x)
	return Vector4(left,hud_layout.hud_bottom,build_catalog.size.x-8.0,hud_layout._action_top)

func _city_station_worker_names(job_id:String)->Array:
	if workshop==null or workshop.careers==null or workshop.survival==null or not workshop.synchronized(_current_game_day()):return []
	return workshop.careers.station_worker_names(job_id,workshop.survival,_current_game_day())

func _city_placement_bounds()->Rect2:
	var b:=_city_build_bounds()
	return Rect2(Vector2(b.x+8,b.y+8),Vector2(maxf(1.0,construction_panel.position.x-b.x-16),maxf(1.0,b.w-b.y-16)))

func _open_build_category(group:String)->void:
	_hide_planning_panel()
	_stop_citizen_follow()
	if workshop==null or not workshop.ready:return
	if group=="Assets":
		if recipe_book.visible:recipe_book.hide()
		else:
			if construction_panel.visible:construction_panel.hide()
			if cultivation_panel!=null:cultivation_panel.hide()
			if gather_panel!=null:gather_panel.hide()
			if profile_panel!=null:profile_panel.close_profile()
			profile_catalog.bind_gameplay_scope(world,living.ecology if living!=null else null,workshop.production)
			recipe_book.open_asset_browser()
		return
	if group not in HUDLayout.BUILD_GROUPS:return
	if not construction_panel.visible:_toggle_workshop()
	elif not build_catalog.visible:build_catalog.open()
	if build_catalog.visible:build_catalog.open_category(group)

func _toggle_workshop()->void:
	_hide_planning_panel()
	_stop_citizen_follow()
	if haul_panel!=null:haul_panel.hide()
	if workshop==null or not workshop.ready:return
	if cultivation_panel!=null:cultivation_panel.hide()
	if recipe_book!=null:recipe_book.hide()
	if gather_panel!=null:gather_panel.hide()
	if profile_panel!=null:profile_panel.close_profile()
	construction_panel.visible=not construction_panel.visible
	if construction_panel.visible:
		construction_panel.refresh()
		if is_instance_valid(build_catalog):build_catalog.open()

func _cultivation_species_mesh(asset:String="PLT-000027",stage:String="R1")->Mesh:
	if asset not in ["PLT-000027","PLT-000008","PLT-000005","PLT-000042","PLT-000061","PLT-000007"] or stage not in ["R1","seedling"]:return null
	var file:String=binds.get(asset,"")
	if file.is_empty():return null
	var mesh:=_cached_mesh(asset,file,asset+"_"+stage)
	if mesh==null and not pack_cache.has(file):_request_decoration_pack(file)
	return mesh

func _refresh_cultivation_local(day_now:int)->void:
	if cultivation_projection==null or workshop==null or not workshop.ready or workshop.cultivation==null:return
	if not workshop.cultivation.has_plots():
		if not cultivation_projection.visible_plots.is_empty():cultivation_projection.clear_view()
		return
	var now:=Time.get_ticks_msec()
	if now-cultivation_last_refresh<500:return
	cultivation_last_refresh=now
	var context:=_workshop_context()
	if not context.has("lat") or not context.has("lon"):return
	var data:Dictionary=workshop.cultivation_view(float(context.lat),float(context.lon),day_now)
	cultivation_projection.refresh(world,data.get("plots",[]),day_now,_cultivation_species_mesh)
	if cultivation_panel!=null and cultivation_panel.visible:cultivation_panel.refresh()

func _haul_view()->Dictionary:
	if workshop==null or not workshop.ready or living==null or living.focus_job!=null:return {"ok":false,"reason":"City is preparing."}
	var ctx:=_workshop_context()
	if ctx.is_empty():return {"ok":false,"reason":"Select a depot location."}
	return workshop.haul_view(float(ctx.lat),float(ctx.lon),_current_game_day())

func _haul_quote(raw:Dictionary)->Dictionary:
	var ctx:=_workshop_context()
	if ctx.is_empty() or map_open:return {"ok":false,"reason":"Select a depot location."}
	return workshop.haul_quote(raw,float(ctx.lat),float(ctx.lon),_current_game_day())

func _open_haul_panel()->void:
	_hide_planning_panel()
	if haul_panel==null or workshop==null or workshop.haul==null or map_open or camp_picker!=null:return
	if is_instance_valid(build_catalog) and build_catalog.visible:build_catalog._dismiss()
	construction_panel.hide();recipe_book.hide();gather_panel.hide();cultivation_panel.hide();profile_panel.close_profile()
	haul_panel.open_panel()

func _refresh_local_haul(day:int)->void:
	if haul_presenter==null or workshop==null or not workshop.ready:return
	var now:=Time.get_ticks_msec()
	var anchor:Array=[world.anchor_lat,world.anchor_lon,world.anchor_height]
	if now-haul_last_refresh<250 and anchor==haul_last_anchor:return
	haul_last_refresh=now;haul_last_anchor=anchor
	var ctx:=_workshop_context()
	if ctx.has("lat") and ctx.has("lon"):haul_presenter.refresh(world,workshop.haul,float(ctx.lat),float(ctx.lon))
	if haul_panel!=null and haul_panel.visible:haul_panel.refresh()

func _cultivation_view()->Dictionary:
	if workshop==null or not workshop.ready or living==null or living.focus_job!=null:return {}
	var ctx:=_workshop_context()
	if not ctx.has("lat") or not ctx.has("lon"):return {}
	return workshop.cultivation_view(float(ctx.lat),float(ctx.lon),_current_game_day())

func _toggle_cultivation()->void:
	_hide_planning_panel()
	_stop_citizen_follow()
	if haul_panel!=null:haul_panel.hide()
	if cultivation_panel==null or workshop==null or not workshop.ready or map_open:return
	if recipe_book!=null:recipe_book.hide()
	if gather_panel!=null:gather_panel.hide()
	if profile_panel!=null:profile_panel.close_profile()
	construction_panel.hide()
	cultivation_panel.area_control=_area_control if IndependentSession.Tiles.enabled(world) else Callable()
	cultivation_panel.visible=not cultivation_panel.visible
	if cultivation_panel!=null and cultivation_panel.visible:cultivation_panel.refresh()

func _queue_world_save()->void:
	if camp_picker!=null:return
	auto_graphics.reset_observation()
	if workshop==null or not workshop.ready:return
	var state:Dictionary=workshop.save_status
	if state.get("restore_generation")=="previous" or state.get("code") in ["loaded_previous","recovery_not_authorized"]:
		if state.get("can_save_recovered",false):repair_dialog.popup_centered()
		else:living.message="Previous generation loaded; choose a different saved world if current is not replaceable."
	else:workshop_save="save"

func _sync_city_population()->bool:
	if virtual_regions==null or workshop==null or workshop.camp==null or workshop.survival==null:return true
	var d:=_current_game_day()
	if not workshop.synchronized(d) or virtual_regions.day!=d:return false
	var point:Array=world.global_meters(workshop.camp.point[0],workshop.camp.point[1])
	var region=VirtualCoordinates.region(point[0],point[1],world.side_length_m)
	var current:int=virtual_regions.region_population(region)
	if current<0:return false
	var actual:int=workshop.living_population()
	if current==actual:return true
	if workshop.survival.has_method("monthly_birth_counts") and workshop.survival.has_method("monthly_death_counts"):
		var births:=0;var deaths:=0
		for count in workshop.survival.monthly_birth_counts().values():births+=int(count)
		for count in workshop.survival.monthly_death_counts().values():deaths+=int(count)
		var arrivals:int=workshop.survival.arrival_count() if workshop.survival.has_method("arrival_count") else 0
		if workshop.camp.residents.size()+births+arrivals-deaths!=actual:return false
		return virtual_regions.reconcile_active_citizens(region,workshop.camp.residents.size(),births,deaths,arrivals)
	return virtual_regions.record_active_mortality(region,actual)

func _process_workshop()->void:
	if workshop==null or not workshop.ready or living==null or living.ecology==null or living.focus_job!=null or living.world!=world:return
	var d:=_current_game_day()
	var had_clearance:bool=workshop.site_clearance!=null
	workshop.ensure_gathering(living.ecology)
	if (not had_clearance and workshop.site_clearance!=null) or workshop.poll_site_clearance():workshop_dirty=true
	var old:int=workshop.construction.current_day()
	var was_boundary:bool=workshop.synchronized(d)
	if not was_boundary:
		var result:Dictionary=workshop.advance(d,48)
		if not result.ok and workshop_status!=null:workshop_status.text="Workshop blocked: "+str(result.get("reason",""))
	for visual in workshop.take_clearance_visuals():
		living.accept_gather_visual(visual.source,visual.asset,"wood")
		workshop_dirty=true
	if workshop.construction.current_day()!=old or (not was_boundary and workshop.synchronized(d)):
		workshop_dirty=true;_virtual_marker_dirty=true
	_sync_city_population()
	if workshop.synchronized(d) and workshop.evaluate_residential(d):
		workshop_dirty=true;_virtual_marker_dirty=true
	if _virtual_marker_dirty:_refresh_virtual_markers(true)
	_refresh_cultivation_local(d)
	_refresh_local_haul(d)
	# A panel opened mid-budgeted ecology tick must retry once the live
	# authority settles, even if the camera and calendar day did not change.
	if not workshop_dirty and not workshop_view_wait and construction_panel.waiting_for_site_boundary() and living._at_boundary() and workshop.synchronized(d):construction_panel.refresh_pending_site()
	if workshop_dirty or workshop_view_wait:
		if workshop_dirty:_needs_revision+=1
		if workshop_dirty and recipe_book!=null and recipe_book.visible:recipe_book.refresh_live_readiness()
		var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
		var r:Dictionary=building_presenter.refresh(ll[0],ll[1])
		workshop_view_wait=int(r.get("unresolved",0))>0
		workshop_dirty=false
		if construction_panel.visible:construction_panel.refresh()
		if cultivation_panel!=null and cultivation_panel.visible:cultivation_panel.refresh()
	elif cultivation_panel!=null and cultivation_panel.visible and cultivation_panel.boundary_ready!=(living._at_boundary() and workshop.synchronized(d)):cultivation_panel.refresh()
	if not pending_gather.is_empty() and living._at_boundary() and workshop.synchronized(d):
		var request:=pending_gather;pending_gather={}
		var c:=_workshop_context()
		var is_loose:bool=str(request.kind).begins_with("loose:")
		var is_carcass:bool=request.kind=="carcass"
		var is_managed_feed:bool=request.kind=="managed_feed"
		var is_observation:bool=request.kind=="observe_wildlife"
		var is_priority:bool=request.kind=="managed_priority"
		var result:Dictionary
		if is_priority:result=_selected_livestock_priority_request(request.item.id,bool(request.item.enabled),d)
		elif is_observation:result=workshop.record_wildlife_observation(living.ecology,request.item.id,c.lat,c.lon)
		elif is_managed_feed:result=workshop.feed_managed_animal(living.ecology,request.item.id,c.lat,c.lon)
		elif is_carcass:result=workshop.collect_carcass(living.ecology,request.item.id,c.lat,c.lon)
		elif is_loose:result=workshop.gather_selected_loose(living.ecology,request.item,str(request.kind).substr(6),c.lat,c.lon)
		else:result=workshop.gather_plant(living.ecology,request.item,request.kind,c.lat,c.lon)
		if result.ok:
			if is_observation or is_priority:pass # Neither action changes biological or stock state immediately.
			elif is_carcass or is_managed_feed:living.last_published=-1
			elif not is_loose:living.accept_gather_visual(result.source_id,result.asset,result.kind)
			if is_priority:living.message=str(result.reason)
			elif is_observation:living.message="Wildlife sighting recorded in World guide"
			elif is_managed_feed:living.message="Offered one owned duckweed stock unit; the duck may eat locally during simulation"
			else:living.message="Recovered %d %s stock units"%[int(result.units),workshop.production.resource(result.resource_id).get("name",result.resource_id)]
			workshop_dirty=true
		else:living.message=("Care priority blocked: " if is_priority else "Observation blocked: " if is_observation else "Gathering blocked: ")+str(result.get("error",result.get("reason","Unknown blocker")))
		# A queued action can finish after a player taps elsewhere or closes
		# the card. Only update the precise original profile revision.
		if profile_panel.visible and int(request.get("profile_revision",-1))==profile_panel.profile_revision and str(profile_panel.current.get("instance_id",""))==str(request.item.id):
			if is_priority:
				profile_panel.update_action_observed(_selected_managed_livestock_observed(str(request.item.id)))
			elif is_observation:
				var observed:Dictionary=living.inspect_observed("animal",request.item.id)
				observed.merge(workshop.wildlife_observations.profile_details(living.ecology,str(profile_panel.current.get("observed",{}).get("Observed species key",""))),true)
				profile_panel.update_action_observed(observed)
			elif is_managed_feed:
				var offer:Dictionary=living.ecology.hand_feed_offer(living.ecology.entities.get(request.item.id,{}))
				profile_panel.update_action_observed({"Managed duck feed eligible":bool(offer.get("eligible",false)),"Managed feeding status":"One local serving awaiting consumption" if offer.get("pending",false) else ("Individual care available with owned duckweed biomass" if offer.get("eligible",false) else "Care unavailable for this target")})
			elif is_carcass:
				var current:Dictionary=living.ecology.carcass_offer(living.ecology.entities.get(request.item.id,{}))
				profile_panel.update_action_observed({"Carcass collectable stock (game units)":int(current.get("available",0))})
			else:profile_panel.update_action_observed(living.inspect_observed("natural",request.item.id))
			profile_panel.set_action_status(living.message,false,result.ok)
	if pending_loose!="" and living._at_boundary() and workshop.synchronized(d):
		var source:=pending_loose;pending_loose=""
		var context:=_workshop_context()
		var result:Dictionary=workshop.gather_loose(source,context.lat,context.lon,d)
		living.message="Collected %d units of %s"%[int(result.get("units",0)),str(result.get("resource_id",""))] if result.ok else "Gathering blocked: "+str(result.get("error",""))
		pending_discovery=true;workshop_dirty=true
	if pending_discovery and living._at_boundary() and workshop.synchronized(d) and workshop.loose!=null:
		pending_discovery=false
		var context:=_workshop_context()
		var found:Array=workshop.discover_nearby(context.lat,context.lon)
		profile_panel.close_profile();recipe_book.hide();construction_panel.hide()
		if cultivation_panel!=null:cultivation_panel.hide()
		gather_panel.show_sources(found,workshop.catalog)
	if workshop_save!="" and living._at_boundary() and workshop.synchronized(d):
		var path:="user://originfall_world_%s.json"%world.world_seed
		var op:=workshop_save;workshop_save=""
		if op in ["save","save_recovered"]:
			if virtual_regions!=null and (virtual_regions.day<d or not _sync_city_population()):
				workshop_save=op;return
			var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
			var view:Dictionary={"lat":ll[0],"lon":ll[1],"zoom":zoom}
			if _is_virtual_world():
				var global_point:Array=world.global_meters(ll[0],ll[1])
				view["virtual_position"]=VirtualCoordinates.from_meters(global_point[0],global_point[1],world.side_length_m)
				view["virtual_region_state"]=virtual_regions.snapshot()
				view["render_window_km"]=render_window_km
				if city_zoning!=null and not city_zoning.empty():view["city_zoning"]=city_zoning.snapshot(world)
				if city_journal!=null:
					view["city_journal"]=city_journal.snapshot()
					view["city_calendar_credit"]=living.city_calendar_credit
			var saved:bool=workshop.save(living.ecology,path,view) if op=="save" else workshop.save_recovered(living.ecology,path,view)
			living.message=str(workshop.save_status.get("message","World saved" if saved else "World save failed"))
			if saved:world_saved.emit(world.world_seed,d)
		else:
			var restored:Dictionary=workshop.restore_previous(path) if op=="restore_previous" else workshop.restore_file(path)
			if _startup_restore_requested and op=="restore":_startup_restore_handled=true
			if restored.is_empty():
				living.message=str(workshop.save_status.get("message","No compatible world save"))
				if op=="restore" and workshop.save_status.get("previous_available",false):recovery_dialog.popup_centered()
				elif _startup_restore_requested and op=="restore":_startup_error=living.message
			elif living.apply_independent_restore(restored):
				building_presenter.bind(world,workshop.construction)
				building_presenter.bind_farms(workshop.farms)
				building_presenter.bind_lighting(workshop.lighting)
				if virtual_markers!=null:virtual_markers.bind(world,workshop.construction);_virtual_marker_dirty=true
				profile_catalog.construction_catalog=workshop.construction
				profile_catalog.bind_gameplay_scope(world,living.ecology,workshop.production)
				construction_panel.bind(workshop.construction,workshop.production,_workshop_context,_workshop_command)
				construction_panel.bind_route_planner(_route_strip_quote)
				construction_panel.bind_density_redevelopment(_density_redevelopment_quote)
				construction_panel.bind_livestock_keeper_options(workshop.livestock_keeper_options)
				construction_panel.bind_livestock_supply_check(workshop.livestock_supply_check)
				construction_panel.bind_weather_refuge(_weather_refuge_view)
				construction_panel.bind_material_trade(_material_trade_view,_material_trade_quote,_material_barter_quote)
				recipe_book.bind_workshop(workshop.construction,workshop.production,_workshop_context)
				workshop_dirty=true
				var view:Dictionary=restored.get("view",{})
				if not view.is_empty():
					if _is_virtual_world():
						# IndependentSession validated this ledger and exact
						# coordinate tuple before restoring any live owner.
						if not virtual_regions.restore(view.virtual_region_state):
							push_error("Validated virtual region checkpoint unexpectedly rejected")
						set_render_window_km(int(view.render_window_km))
						if city_zoning!=null:
							city_zoning=Zoning.new()
							if view.has("city_zoning") and not city_zoning.restore(world,view.city_zoning,_current_game_day()):push_error("Validated zone annotations unexpectedly rejected")
						if city_journal!=null:
							city_journal=SettlementJournal.new()
							if view.has("city_journal"):city_journal.restore(view.city_journal,_current_game_day())
							living.restore_city_calendar_credit(float(view.get("city_calendar_credit",0.0)))
					zoom=minf(float(view.zoom),_maximum_zoom());_jump(float(view.lat),float(view.lon))
				living.message="World restored" if restored.get("restore_generation")=="current" else "Previous generation restored; damaged current remains preserved."

func _natural_candidate(id:String)->Dictionary:
	if not plant_chunks.has(id):return {}
	for row in chunk_natural.get(plant_chunks[id],[]):
		if row.id==id:return row.duplicate(true)
	return {}

func _selected_livestock_priority_request(id:String,enabled:bool,day:int)->Dictionary:
	if workshop==null or living==null or living.ecology==null or workshop.gathering==null or workshop.gathering.ecology!=living.ecology:return {"ok":false,"reason":"Managed animal care owner unavailable."}
	var life=living.ecology
	var animal:Dictionary=life.entities.get(id,{})
	var pen:String=life.husbandry.pen_for(str(animal.get("owner","")))
	return workshop.command({"api":1,"action":"set_livestock_care_target","instance_id":pen,"animal_id":id,"enabled":enabled},day)

func _gather_actions(profile:Dictionary)->Array:
	var result:Array=[]
	var id:String=profile.get("instance_id","")
	if workshop==null or workshop.gathering==null:return result
	var observed:Dictionary=profile.get("observed",{})
	if not id.is_empty() and observed.get("Care priority eligible",false):
		result.append({"kind":"managed_priority","label":"Toggle first ration priority"})
	if not id.is_empty() and observed.get("Managed duck feed eligible",false) and workshop.catalog.has_resource("duckweed_biomass"):
		result.append({"kind":"managed_feed","label":"Offer 1 owned duckweed stock unit (12 m)"})
		return result
	if not id.is_empty() and observed.get("Wildlife sighting eligible",false):
		result.append({"kind":"observe_wildlife","label":"Record wildlife sighting"})
		return result
	var carcass_rid:String=observed.get("Collection resource ID","")
	if not id.is_empty() and observed.get("Activity")=="dead" and int(observed.get("Carcass collectable stock (game units)",0))>0 and workshop.catalog.has_resource(carcass_rid):
		result.append({"kind":"carcass","label":"Collect "+str(workshop.production.resource(carcass_rid).get("name",carcass_rid))+" (game stock)"})
		return result
	if not id.begins_with("PLANT:"):return result
	var item:=_natural_candidate(id)
	if item.is_empty():return result
	var mapping:Dictionary=workshop.gathering.bindings.get(item.asset,{})
	for kind in mapping.get("lanes",{}):
		var rid:String=mapping.lanes[kind]
		var name:String=workshop.production.resource(rid).get("name",rid)
		result.append({"kind":kind,"label":("Fell for "+name) if kind=="wood" else ("Collect "+name)})
		if kind=="wood" and workshop.gathering.selective_felling_enabled():result.append({"kind":"wood_reserve","label":"Fell selectively (retain 2 nearby trees)"})
	if workshop.loose!=null:
		for rid in workshop.loose._plant_litter_resources(item.asset):
			var name:String=workshop.production.resource(rid).get("name",rid)
			result.append({"kind":"loose:"+rid,"label":"Collect "+name})
	return result

func _queue_selected_gather(kind:String)->void:
	if profile_panel==null or not profile_panel.visible or str(profile_panel.current.get("instance_id",""))!=selected_natural_id:return
	if not pending_gather.is_empty():
		if not profile_panel.action_pending:profile_panel.set_action_status("Another gathering request is finishing. Try again once it completes.")
		return
	var item:Dictionary={"id":selected_natural_id} if kind in ["carcass","managed_feed","observe_wildlife","managed_priority"] else _natural_candidate(selected_natural_id)
	if item.is_empty():
		profile_panel.set_action_status("This plant is no longer in the visible area. Select it again.");return
	if not _gather_actions(profile_panel.current).any(func(a):return a.kind==kind):
		profile_panel.set_action_status("This collection action is not available for the selected source.");return
	if kind=="managed_priority":item.enabled=not bool(profile_panel.current.get("observed",{}).get("Care priority active",false))
	pending_gather={"item":item,"kind":kind,"profile_revision":profile_panel.profile_revision}
	living.message="Care priority queued" if kind=="managed_priority" else "Observation request queued" if kind=="observe_wildlife" else "Gathering request queued"
	profile_panel.set_action_status(("Care priority" if kind=="managed_priority" else "Observation" if kind=="observe_wildlife" else "Gathering")+" queued. Waiting for the current simulation step…",true)

func _queue_nearest_tree()->void:
	if workshop==null or workshop.gathering==null or not pending_gather.is_empty():return
	var context:=_workshop_context();var best:=160.0;var selected:Dictionary={}
	for items in chunk_natural.values():
		for row in items:
			if not row.has("lat") or not row.has("lon") or not workshop.gathering.bindings.get(row.asset,{}).get("lanes",{}).has("wood"):continue
			if living.vegetation_visual(row.id,row.asset).get("state")!="mature":continue
			var dist:float=world.distance_m(context.lat,context.lon,row.lat,row.lon)
			if dist<best:best=dist;selected=row
	if selected.is_empty():living.message="No mapped reachable mature tree";return
	pending_gather={"item":selected.duplicate(true),"kind":"wood"};living.message="Tree harvest queued"

func construction_inspection_candidates()->Array:
	if building_presenter==null:return []
	return building_presenter.inspection_candidates()

func _start_new()->void:
	auto_graphics.reset_observation()
	if worker!=null or menu_managed:return
	generation_seed=int(Time.get_unix_time_from_system())*1000+int(randi()%1000)
	new_button.disabled=true;label.text="Generating new 10 trillion km² planet offline…"
	worker=Thread.new();worker.start(_generate.bind(generation_seed))
func _prepare_world_start(seed:int,restore:bool,catalog):
	_startup_set_worker_phase("Checking saved world…" if restore else "Generating terrain…")
	var result:Variant=_prepare_initial_world(seed,restore)
	if not result is Dictionary or not result.get("world") is World:return result
	_startup_set_worker_phase("Preparing settlement catalog…")
	var prepared=IndependentSession.new(_development_fixture_mode)
	if not prepared.configure(result.world,catalog):return null
	result["prepared_workshop"]=prepared
	return result

func _prepare_initial_world(seed:int,restore:bool=false):
	var use_virtual:=requested_virtual and not restore
	var virtual_side:int=VirtualCoordinates.PLAY_SIDE_M
	var climate_id:=requested_climate if use_virtual else "temperate"
	var fauna_revision:=7 if use_virtual else 0
	var flora_version:=World.FLORA_INDUSTRIAL_FIELDS if use_virtual else World.FLORA_SEED_STOCK
	if restore:
		# The checked payload identifies its world contract. A damaged current
		# generation may use previous metadata as a hint but never auto-loads it.
		var path:="user://originfall_world_%s.json"%seed
		for candidate in [path,path+".prev"]:
			var saved:Dictionary=IndependentSession._read_verified_payload(candidate)
			if saved.code=="payload" and saved.data.get("world_seed")==str(seed):
				var saved_atlas:Variant=saved.data.get("atlas")
				use_virtual=false
				for side in [VirtualCoordinates.PLAY_SIDE_M,VirtualCoordinates.SIDE_M,VirtualCoordinates.LEGACY_SIDE_M]:
					if saved_atlas==VirtualWorld.atlas_identity(seed,side):
						use_virtual=true;virtual_side=side;break
				if use_virtual:
					var saved_climate:Variant=saved.data.get("climate_scenario","temperate")
					if not ClimateScenarios.valid_climate(saved_climate) or (saved.data.has("climate_scenario") and saved_climate=="temperate") or (virtual_side==VirtualCoordinates.LEGACY_SIDE_M and saved_climate!="temperate"):return {"recovery_required":true}
					climate_id=saved_climate
					fauna_revision=FaunaRoster.revision_for_saved_digest(saved.data.get("ecology",{}).get("v1_fauna_roster_sha256"))
					flora_version=World.saved_flora_revision(saved.data,seed)
					if fauna_revision<0 or flora_version not in [World.FLORA_SEED_STOCK,World.FLORA_WILD_EXPANSION,World.FLORA_BOTANICAL_CLIPPING,World.FLORA_VEGETABLE_SEEDS,World.FLORA_SPECIALTY_FIELDS,World.FLORA_PERENNIAL_ORCHARDS,World.FLORA_WIDER_ORCHARDS,World.FLORA_INDUSTRIAL_FIELDS] or (virtual_side==VirtualCoordinates.LEGACY_SIDE_M and (fauna_revision!=0 or flora_version!=World.FLORA_SEED_STOCK)):return {"recovery_required":true}
				break
	if restore and _v1_package() and not use_virtual:return {"recovery_required":true}
	if use_virtual:
		var virtual:=VirtualWorld.new()
		return _prepared_world_result(virtual) if virtual.configure_virtual(seed,virtual_side,fauna_revision,flora_version,climate_id) else null
	# Determine exact stored flora revision before materializing *anything*.
	# Reference always uses its historic packaged geography. A new generated
	# world opts into the appended supplemental layer; legacy restore stays 0.
	var prepared:=World.new()
	var loaded:=false
	if seed==World.SEED:loaded=prepared.load_atlas()
	elif restore:
		# The actual physical atlas/environment is generated first but no
		# plant or owner is materialized until the exact saved revision is
		# selected against these verified hashes.
		var path:="user://originfall_world_%s.json"%seed
		loaded=prepared.new_world(seed,World.FLORA_LEGACY,_resolve_saved_flora.bind(path))
	else:loaded=prepared.new_world(seed,World.FLORA_CURRENT)
	return _prepared_world_result(prepared) if loaded else null

func _resolve_saved_flora(seed:int,atlas_hash:String,environment_hash:String,path:String)->int:
	return IndependentSession.startup_flora_revision(path,seed,atlas_hash,environment_hash)

func _generate(seed:int):
	var generated:=World.new()
	if generated.new_world(seed,World.FLORA_CURRENT):return _prepared_world_result(generated)
	return null
func _prepared_world_result(prepared:World)->Dictionary:
	# Detached Image is CPU data only: no SceneTree, texture upload or
	# scene/RenderingServer mutation while on the generation worker.
	_startup_set_worker_phase("Preparing world map…")
	var map_image:=prepared.environment_map_image()
	var digest:=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	if not map_image.is_empty():digest.update(map_image.get_data())
	return {"world":prepared,"map_image":map_image,"map_sha256":digest.finish().hex_encode()}

func _exit_tree()->void:
	if workshop!=null and workshop.has_method("close_site_clearance"):workshop.close_site_clearance()
	if worker!=null:worker.wait_to_finish()
	if chunk_worker!=null:chunk_worker.wait_to_finish()
	for path in pack_requests.values():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:ResourceLoader.load_threaded_get(path)
	pack_requests.clear()

func _notification(what:int)->void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_graphics_focused=false;auto_graphics.reset_observation()
		if _plot_pointer!=-2:_cancel_stale_plot_drag(_plot_pointer)
		_camera_gestures.reset(true)
		if is_instance_valid(map):map.cancel_contacts()
		if hud_layout!=null:hud_layout.interrupt_observation()
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		_graphics_focused=true;auto_graphics.reset_observation()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and menu_managed:
		if _world_settings_open:return
		if is_instance_valid(build_catalog) and build_catalog.visible:
			build_catalog._dismiss();return
		if hud_layout!=null and hud_layout.close_details_if_open():return
		if map_open:_toggle_map()
		elif profile_panel!=null and profile_panel.visible:profile_panel.close_profile()
		elif construction_panel!=null and construction_panel.visible:construction_panel.hide()
		elif recipe_book!=null and recipe_book.visible:
			if not recipe_book.handle_back():recipe_book.hide()
		elif gather_panel!=null and gather_panel.visible:gather_panel.hide()
		elif cultivation_panel!=null and cultivation_panel.visible:cultivation_panel.hide()
		elif is_instance_valid(planning_panel) and planning_panel.visible:planning_panel.close_panel()
		elif haul_panel!=null and haul_panel.visible:haul_panel.hide()
		elif is_instance_valid(leave_dialog) and worker==null:leave_dialog.popup_centered()
