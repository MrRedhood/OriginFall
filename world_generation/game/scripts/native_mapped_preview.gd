extends "res://game/scripts/native_canonical_preview.gd"
## Explicit opt-in local spherical source experiment. Existing native scene
## supplies citizen/craft/settlement management; Rust remains sole state
## owner. Surface is still coarse native class geometry, not full terrain.
const Binding=preload("res://game/scripts/originai_local_geographic_binding.gd")
var geographic_binding:=Binding.new()
const Expanded=preload("res://game/scripts/originai_expanded_geographic_binding.gd")
const ExpandedCancel=preload("res://game/scripts/originai_generated_geographic_binding.gd")
var _wide_cancel:ExpandedCancel.Cancellation
var _wide_available:=false
var _expand_button:Button
var _load_wide_button:Button
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
const SourceSnapshot=preload("res://game/scripts/native_source_planet_snapshot.gd")
const SourceOverview=preload("res://game/scripts/native_source_planet_overview.gd")
var source_atlas:SourceSnapshot
var source_atlas_overview:SourceOverview
var _source_atlas_button:Button
var source_atlas_issue:=""
var _atlas_covered_hud:Control
var _atlas_hud_was_visible:=false
var _mapped_relief:RefCounted
func _presentation_relief()->RefCounted:return _mapped_relief
var _geo_worker:Thread
var _geo_job:Dictionary={}
var _cancel_geo:=false
var _geo_overlay:PanelContainer
var _geo_loading:Label
var _geo_label:Label
var geo_last_result:Dictionary={}
var _approved_mode_ready:=false

func _ready()->void:
	super._ready()
	city_hud.title_label.text="MAPPED LOCAL"
	_seed.text=Binding.NATIVE_SEED;_seed.editable=false
	_seed.tooltip_text="Fixed native seed 20261227; actual sphere seed 42891."
	_new_founders.text="Verify & start mapped"
	_new_founders.tooltip_text="Validate the exact approved nine-chunk spherical source before starting five native founders."
	_geo_label=Label.new();_geo_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	management_panel.page(2).add_child(_geo_label)
	_source_atlas_button=_button(management_panel.page(2),"Source planet atlas",func():open_source_planet_atlas())
	_source_atlas_button.tooltip_text="Browse the actual generated sphere and named geography. No native movement, stocks or discovery outside the active chart."
	_expand_button=_button(management_panel.page(2),"Expand to 16 km",func():expand_world())
	management_panel.page(2).move_child(_expand_button,0)
	management_panel.page(2).move_child(_source_atlas_button,0)
	_expand_button.tooltip_text="One explicit extension of this actual sphere chart. Existing citizens, time, resources and tasks remain native-owned. Separate expanded saves."
	_load_wide_button=city_hud.button(city_hud.file_group,"Load 16 km",func():load_expanded_world(),"load")
	_load_wide_button.tooltip_text="Load a separately verified expanded-region checkpoint for this source/seed."
	_geo_label.text="MAPPED EXPERIMENT • 9.6 × 9.6 km actual sampled region. Native 100 m discrete cell centres, not a full spherical renderer."
	_notice.text="Verified local spherical classes only. Sampled visual relief only: slope and subcell crossing are not modeled. Native time, capacities, ownership and citizens remain authoritative."
	# Modal verification overlay: prevents changes to an existing paused
	# world while a candidate is built and checked on a worker.
	var canvas:=CanvasLayer.new();canvas.layer=20;add_child(canvas)
	_geo_overlay=PanelContainer.new();_geo_overlay.name="MappedSourceVerification"
	canvas.add_child(_geo_overlay);_geo_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_geo_overlay.theme=UITheme.create(false,1.0)
	var center:=CenterContainer.new();_geo_overlay.add_child(center)
	var col:=VBoxContainer.new();center.add_child(col);col.custom_minimum_size.x=340
	_geo_loading=Label.new();_geo_loading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_geo_loading.custom_minimum_size.x=340;col.add_child(_geo_loading)
	_button(col,"Cancel verification",_cancel_verification)
	_geo_overlay.hide()
	var atlas_layer:=CanvasLayer.new();atlas_layer.layer=19;add_child(atlas_layer)
	source_atlas_overview=SourceOverview.new();source_atlas_overview.configure(atlas_layer)
	source_atlas_overview.closed.connect(_source_atlas_closed)
	_approved_mode_ready=Session.local_terrain_available() and Binding.approved().get("ok",false)
	_wide_available=Session.local_expansion_available()
	_expand_button.visible=_wide_available;_load_wide_button.visible=_wide_available
	_message("Mapped experiment • actual OriginFall seed 42891, nine sampled native chunks. Verify & start or load its separate checkpoint.")
	_update_buttons()

func _message(msg:String)->void:
	super._message(("Mapped 16 km • " if session.local_terrain_schema==2 else "Mapped 9.6 km • ")+msg)

func _update_buttons(force:bool=true)->void:
	super._update_buttons(force)
	if not is_instance_valid(_seed) or not is_instance_valid(_new_founders):return
	_seed.editable=false
	if not _approved_mode_ready or _geo_worker!=null:_new_founders.disabled=true
	if is_instance_valid(_expand_button):
		_expand_button.disabled=not _wide_available or not geographic_binding.is_bound() or session.local_terrain_schema!=1 or _geo_worker!=null or _leaving or pending_step
	if is_instance_valid(_load_wide_button):
		_load_wide_button.disabled=not _wide_available or _geo_worker!=null or _leaving
	if is_instance_valid(_source_atlas_button):
		_source_atlas_button.disabled=source_atlas==null or not source_atlas.is_bound_for(session.local_terrain_hash) or _geo_worker!=null or _leaving
	if _geo_worker!=null:
		for b in [_advance,_time_toggle,_time_speed,_save,_suggest,_regional_map_button]:
			if is_instance_valid(b):b.disabled=true

func _cancel_verification()->void:
	if _geo_worker==null:return
	_cancel_geo=true
	if _wide_cancel!=null:_wide_cancel.cancel()
	_geo_loading.text="Cancelling after the current bounded geography validation. No native candidate will be installed."

func _verification_callable(_source_seed:String)->Callable:return Binding.validate_actual

func _source_matches_directory(directory:String,verified:Dictionary)->bool:
	return Binding.verify_manifest(directory,Binding.manifest_for(verified))

func _new_source_binding()->Binding:return Binding.new()

func _start_verification(kind:String,directory:String,auto_camp:bool,source_seed:String=Binding.PLANET_SEED)->Dictionary:
	if _geo_worker!=null or _leaving or not _approved_mode_ready:return {"ok":false,"reason":"Mapped verification unavailable/busy"}
	if is_instance_valid(source_atlas_overview) and source_atlas_overview.visible:source_atlas_overview.close_atlas()
	auto_graphics.reset_observation();_pause_native_time(false)
	if regional_map.visible:regional_map.close_map()
	if onboarding_guide.is_open():onboarding_guide.close_guide()
	city_hud.close_details();management_panel.close_drawer()
	geo_last_result={};_cancel_geo=false;_geo_job={"kind":kind,"directory":directory,"auto_camp":auto_camp,"source_seed":source_seed}
	_geo_worker=Thread.new()
	var check:=_verification_callable(source_seed)
	var wide:=kind in ["expand","load_expanded"]
	if wide:
		_wide_cancel=ExpandedCancel.Cancellation.new()
		check=Expanded.expand.bind(check,session.local_terrain_hash if kind=="expand" else "",_wide_cancel)
	var status:=_geo_worker.start(Relief.enrich.bind(SourceSnapshot.enrich.bind(check)))
	if status!=OK:_geo_worker=null;return {"ok":false,"reason":"Cannot start geography verifier"}
	_geo_loading.text="Verifying actual sphere seed %s and %s native cell centres. No native world is changed while checking."%[source_seed,"25,600" if wide else "9,216"]
	_geo_overlay.show();_update_buttons()
	return {"ok":true,"pending_source":true}

func _expansion_seed()->String:return Binding.PLANET_SEED
func _expansion_directory()->String:return Expanded.directory_for(_expansion_seed(),false)

func expand_world()->Dictionary:
	if not _wide_available or not geographic_binding.is_bound() or session.local_terrain_schema!=1 or pending_step or int(session.last_state.get("pending_days",-1))!=0:
		return {"ok":false,"reason":"Expansion unavailable; wait for a completed native day in the original mapped region"}
	return _start_verification("expand","",false,_expansion_seed())

func load_expanded_world(directory:String="")->Dictionary:
	var resolved:=_expansion_directory() if directory.is_empty() else directory
	if not _wide_available or not resolved.is_absolute_path() or not FileAccess.file_exists(resolved.path_join(Binding.META_FILE)):
		return {"ok":false,"reason":"Expanded checkpoint unavailable"}
	return _start_verification("load_expanded",resolved,false,_expansion_seed())

func start_world(seed:String,enable_autonomous_camp:bool=false)->Dictionary:
	if seed!=Binding.NATIVE_SEED or not session.last_state.is_empty():return {"ok":false,"reason":"This prototype has a fixed approved source and a new-world-only constructor"}
	return _start_verification("start","",enable_autonomous_camp)

func load_world(directory:String=ProjectSettings.globalize_path(Binding.SAVE_ROOT))->Dictionary:
	if directory.simplify_path()==ProjectSettings.globalize_path("user://native_canonical").simplify_path():return {"ok":false,"reason":"Mapped and ordinary native checkpoints are separate"}
	var expected:=Binding.approved()
	if not expected.ok or not Binding.verify_manifest(directory,Binding.manifest_for(expected)):
		var failed:={"ok":false,"reason":"Mapped checkpoint has missing or mismatched source identity"}
		_pause_native_time(false);_message(failed.reason);return failed
	return _start_verification("load",directory,false)

func _process(delta:float)->void:
	if _geo_worker!=null:
		if _geo_worker.is_alive():return
		var verified:Variant=_geo_worker.wait_to_finish();_geo_worker=null;_geo_overlay.hide()
		if _cancel_geo:
			_geo_job.clear();_message("Mapped verification cancelled; no candidate installed")
			_update_buttons();return
		if not verified is Dictionary or not verified.get("ok",false):
			geo_last_result={"ok":false,"reason":str(verified.get("reason","Actual source verification failed")) if verified is Dictionary else "Actual source verification failed"}
		else:geo_last_result=_install_geographic_candidate(verified)
		_geo_job.clear();auto_graphics.reset_observation()
		if not geo_last_result.ok:_message("Mapped candidate refused: "+str(geo_last_result.get("reason",geo_last_result)))
		_update_buttons();return
	if is_instance_valid(source_atlas_overview) and source_atlas_overview.visible:return
	super._process(delta)

func _install_geographic_candidate(verified:Dictionary)->Dictionary:
	# Candidate world stays private and unstepped until source and actual
	# runtime frame identity match. Previous paused session is untouched.
	if _geo_job.kind=="expand":return _install_expansion(verified)
	var wide:bool=_geo_job.kind=="load_expanded"
	var candidate:=Session.new()
	var result:Dictionary
	if _geo_job.kind in ["load","load_expanded"]:
		if not (Binding.verify_manifest(_geo_job.directory,Expanded.expanded_manifest(verified)) if wide else _source_matches_directory(_geo_job.directory,verified)):return {"ok":false,"reason":"Mapped manifest changed during validation"}
		result=candidate.load_local_checkpoint(str(_geo_job.directory).path_join("native"),verified.digest,verified.allowed,2 if wide else 1)
	else:result=candidate.start_local(str(verified.receipt.native_seed_u64),verified.payload,verified.digest,verified.allowed,_geo_job.auto_camp)
	if not result.ok:return result
	var bound:Binding=Expanded.new() if wide else _new_source_binding()
	if not bound.bind_verified(verified,candidate.world_key,candidate.local_terrain_hash):return {"ok":false,"reason":"Actual geographic frame cannot bind native session"}
	# Only now replace the active session. Candidate native source and frame
	# have one runtime world key; validated actual atlas is no longer needed
	# after immutable frame binding, so the generation result can be freed.
	var relief:=Relief.new()
	if not relief.bind(verified,candidate.local_terrain_hash):return {"ok":false,"reason":"Verified geographic relief unavailable"}
	var atlas:=_verified_source_atlas(verified,candidate.local_terrain_hash)
	_mapped_relief=relief
	geographic_binding=bound;session=candidate
	_install_source_atlas(atlas,verified)
	time_controller.bind(session);_time_view_dirty=false;_time_view_elapsed=0.0
	_free_visuals();rows.clear();raw_rows.clear();selected_id=""
	_reset_stream();_initial_focus_pending=true
	for marker in site_markers.values():
		if is_instance_valid(marker):marker.get_parent().remove_child(marker);marker.queue_free()
	site_markers.clear();settlements.clear();selected_site_id="";_tracked_task=""
	_resident_list.clear();_detail.text="";_site_list.clear();_site_detail.text="";_site_summary.text="Awaiting completed mapped native day"
	pending_step=int(session.last_state.pending_days)>0
	if not pending_step:
		if not _refresh_complete():_message("Mapped native state installed; local presentation unavailable")
	else:_message("Verified mapped checkpoint restored with pending native work (paused)")
	_update_geo_label()
	_message("Mapped local region verified • exact spherical source + native authority • paused")
	return result

func _install_expansion(verified:Dictionary)->Dictionary:
	# Preflight all presentation data before the one atomic native extension.
	var bound:=Expanded.new()
	var relief:=Relief.new()
	if not bound.bind_verified(verified,session.world_key,verified.digest) or not relief.bind(verified,verified.digest):
		return {"ok":false,"reason":"Expanded actual frame or relief invalid"}
	var atlas:=_verified_source_atlas(verified,verified.digest)
	var previous:=session.local_terrain_hash
	var cell:=camera_native_cell()
	var result:=session.extend_local(verified.payload,previous,verified.digest,verified.allowed)
	if not result.ok:return result
	geographic_binding=bound;_mapped_relief=relief
	_install_source_atlas(atlas,verified)
	_free_visuals();rows.clear();raw_rows.clear();_reset_stream()
	if session.chunk_allowed(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0)):focus_native_cell(cell,false)
	if not _refresh_complete():_message("Expanded native source installed; presentation refresh unavailable")
	_update_geo_label()
	_message("Verified 16 km local chart expanded; original source and native state preserved. Save now into its separate expanded checkpoint.")
	return result

func _verified_source_atlas(verified:Dictionary,digest:String)->SourceSnapshot:
	var snapshot:=SourceSnapshot.new()
	return snapshot if snapshot.bind_verified(verified,digest) else null

func _install_source_atlas(atlas:SourceSnapshot,verified:Dictionary)->void:
	if is_instance_valid(source_atlas_overview):source_atlas_overview.clear_snapshot()
	source_atlas=atlas
	source_atlas_issue="" if atlas!=null else str(verified.get("source_atlas_error","Compact verified source atlas unavailable"))
	if is_instance_valid(_source_atlas_button):
		_source_atlas_button.tooltip_text="Browse the actual generated sphere and named geography. No native movement, stocks or discovery outside the active chart." if atlas!=null else source_atlas_issue

func _other_modal_open()->bool:
	# Optional Camp Stock desk belongs to the base scene. No hard dependency
	# on its later version and no underlying UI actions through a modal.
	for property in get_property_list():
		if property.name=="native_camp_stock_desk":
			var desk:Variant=get("native_camp_stock_desk")
			return is_instance_valid(desk) and desk.visible
	return false

func open_source_planet_atlas()->bool:
	if _geo_worker!=null or _leaving or not geographic_binding.is_bound() or source_atlas==null or not source_atlas.is_bound_for(session.local_terrain_hash) or _other_modal_open() or (is_instance_valid(_leave_dialog) and _leave_dialog.visible):return false
	if source_atlas_overview.visible:return true
	if regional_map.visible:regional_map.close_map()
	if onboarding_guide.is_open():onboarding_guide.close_guide()
	city_hud.close_details();management_panel.close_drawer()
	_pause_native_time(false);_gestures.reset(true);auto_graphics.reset_observation()
	# Newer native weather presentation can explicitly suspend query/particles
	# while the actual source atlas hides the local 3D scene.
	if has_method("_service_native_weather"):call("_service_native_weather",false)
	_atlas_covered_hud=city_hud.get_parent() as Control
	if is_instance_valid(_atlas_covered_hud):
		_atlas_hud_was_visible=_atlas_covered_hud.visible
		_atlas_covered_hud.hide()
	_show_local_render(false)
	if not source_atlas_overview.open_atlas(source_atlas,session.local_terrain_hash,"16" if session.local_terrain_schema==2 else "9.6"):
		_restore_atlas_hud();_show_local_render(true);return false
	return true

func _restore_atlas_hud()->void:
	if is_instance_valid(_atlas_covered_hud):_atlas_covered_hud.visible=_atlas_hud_was_visible
	_atlas_covered_hud=null

func _source_atlas_closed()->void:
	_restore_atlas_hud()
	_show_local_render(true)
	auto_graphics.reset_observation();_update_buttons()
	_message("Returned to the same native chart • time paused")

func save_world(directory:String="")->Dictionary:
	if directory.is_empty():directory=_expansion_directory() if session.local_terrain_schema==2 else ProjectSettings.globalize_path(Binding.SAVE_ROOT)
	if session.local_terrain_schema==2 and directory.simplify_path()==ProjectSettings.globalize_path(Binding.SAVE_ROOT).simplify_path():return {"ok":false,"reason":"Expanded source cannot replace original checkpoint"}
	last_checkpoint_receipt.clear()
	_pause_native_time(false)
	if _geo_worker!=null or _leaving or not geographic_binding.is_bound() or directory.simplify_path()==ProjectSettings.globalize_path("user://native_canonical").simplify_path():
		return {"ok":false,"reason":"Mapped checkpoint/source not ready or directory reserved"}
	if not geographic_binding.ensure_directory(directory):return {"ok":false,"reason":"Cannot create or validate immutable mapped source record"}
	var r:=session.save_local_checkpoint(directory.path_join("native"),str(geographic_binding.metadata.source_digest))
	if r.get("ok",false) and (r.get("hash")!=session.last_state.get("hash") or r.get("day")!=session.last_state.get("day") or r.get("pending_days")!=session.last_state.get("pending_days")):
		r={"ok":false,"reason":"Native mapped checkpoint receipt mismatch"}
	if r.ok:last_checkpoint_receipt={"generation":str(r.generation),"day":int(r.day),"pending_days":int(r.pending_days),"hash":str(r.hash),"source_digest":str(geographic_binding.metadata.source_digest)}
	_message("Mapped source and native checkpoint saved (paused)" if r.ok else "Mapped save failed: "+str(r))
	return r

func _save_and_leave(directory:String="")->void:
	super._save_and_leave(directory)

func _request_exit()->void:
	if is_instance_valid(source_atlas_overview) and source_atlas_overview.visible:source_atlas_overview.close_atlas();return
	if _geo_worker!=null:_cancel_verification();return
	super._request_exit()

func _input(event:InputEvent)->void:
	if is_instance_valid(source_atlas_overview) and source_atlas_overview.visible:return
	if _geo_worker==null:super._input(event)

func _unhandled_input(event:InputEvent)->void:
	if is_instance_valid(source_atlas_overview) and source_atlas_overview.visible:get_viewport().set_input_as_handled();return
	if _geo_worker==null:super._unhandled_input(event)

func _notification(what:int)->void:
	# Godot dispatches notifications to every script in the inheritance chain.
	# Base Back reaches the overridden _request_exit exactly once; explicitly
	# calling super or closing here can open the underlying leave dialog.
	if is_instance_valid(source_atlas_overview) and source_atlas_overview.visible and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:source_atlas_overview.cancel_gestures()

func _bound_min()->int:return -64 if session.local_terrain_schema==2 else -32
func _bound_max()->int:return 95 if session.local_terrain_schema==2 else 63
func _bounded(cell:Vector2i)->Vector2i:
	return Vector2i(clampi(cell.x,_bound_min(),_bound_max()),clampi(cell.y,_bound_min(),_bound_max()))

func focus_native_cell(cell:Vector2i,follow:bool=false)->bool:
	if session.is_local_terrain() and (cell!=_bounded(cell) or not session.chunk_allowed(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0))):return false
	return super.focus_native_cell(cell,follow)

func _rebase_for_cell(cell:Vector2i)->void:
	super._rebase_for_cell(_bounded(cell) if session.is_local_terrain() else cell)

func _focus_camera(target:Vector3)->void:
	if session.is_local_terrain():
		target.x=clampf(target.x,float(_bound_min()-render_origin_cell.x)*100.0,float(_bound_max()+1-render_origin_cell.x)*100.0-0.01)
		target.z=clampf(target.z,float(_bound_min()-render_origin_cell.y)*100.0,float(_bound_max()+1-render_origin_cell.y)*100.0-0.01)
		target.y=presentation_ground_height(target.x,target.z)
	super._focus_camera(target)
	_update_geo_label()

func _plan_terrain()->bool:
	if not super._plan_terrain():return false
	if session.is_local_terrain():
		var wanted:Array[Vector2i]=[];var pending:Array[Vector2i]=[]
		for c in terrain_stream.wanted:
			if session.chunk_allowed(c.x,c.y):wanted.append(c)
		for c in terrain_stream.pending:
			if session.chunk_allowed(c.x,c.y):pending.append(c)
		terrain_stream.wanted=wanted;terrain_stream.pending=pending
		return not wanted.is_empty()
	return true

func _refresh_details(update_target:bool=true)->void:
	super._refresh_details(update_target)
	if session.is_local_terrain() and is_instance_valid(_target_x) and is_instance_valid(_target_y):
		for box in [_target_x,_target_y]:
			box.min_value=float(_bound_min());box.max_value=float(_bound_max())

func open_regional_map()->bool:
	if not geographic_binding.is_bound():return false
	regional_map.set_source_limit(geographic_binding.allowed)
	return super.open_regional_map()

func _update_geo_label()->void:
	if not is_instance_valid(_geo_label) or not geographic_binding.is_bound() or _camera==null:return
	var pos:=geographic_binding.project(camera_native_cell())
	if pos.ok:
		_geo_label.text="ACTUAL MAPPED SOURCE • sphere seed %s • %s km square\nCamera native cell (%d,%d) → latitude %.8f°, longitude %.8f°\n200 m sampled visual relief. Woodland silhouettes are illustrative, not harvestable trees. Native slope cost and subcell water/travel are not modeled."%[str(geographic_binding.metadata.planet_seed),"16" if session.local_terrain_schema==2 else "9.6",pos.native_cell.x,pos.native_cell.y,rad_to_deg(pos.latitude_radians),rad_to_deg(pos.longitude_radians)]
	else:_geo_label.text="Mapped chart • current camera is over an unsupplied or unsupported source class; no native terrain, traversal or stock is inferred."
	if not source_atlas_issue.is_empty():_geo_label.text+="\nSource overview unavailable: "+source_atlas_issue

func _exit_tree()->void:
	if is_instance_valid(source_atlas_overview):source_atlas_overview.close_atlas(false)
	_restore_atlas_hud()
	if _wide_cancel!=null:_wide_cancel.cancel()
	if _geo_worker!=null:
		_geo_worker.wait_to_finish();_geo_worker=null
	super._exit_tree()
