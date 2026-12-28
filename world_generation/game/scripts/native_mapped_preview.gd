extends "res://game/scripts/native_canonical_preview.gd"
## Explicit opt-in local spherical source experiment. Existing native scene
## supplies citizen/craft/settlement management; Rust remains sole state
## owner. Surface is still coarse native class geometry, not full terrain.
const Binding=preload("res://game/scripts/originai_local_geographic_binding.gd")
var geographic_binding:=Binding.new()
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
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
	_approved_mode_ready=Session.local_terrain_available() and Binding.approved().get("ok",false)
	_message("Mapped experiment • actual OriginFall seed 42891, nine sampled native chunks. Verify & start or load its separate checkpoint.")
	_update_buttons()

func _message(msg:String)->void:
	super._message("Mapped 9.6 km • "+msg)

func _update_buttons(force:bool=true)->void:
	super._update_buttons(force)
	if not is_instance_valid(_seed) or not is_instance_valid(_new_founders):return
	_seed.editable=false
	if not _approved_mode_ready or _geo_worker!=null:_new_founders.disabled=true
	if _geo_worker!=null:
		for b in [_advance,_time_toggle,_time_speed,_save,_suggest,_regional_map_button]:
			if is_instance_valid(b):b.disabled=true

func _cancel_verification()->void:
	if _geo_worker==null:return
	_cancel_geo=true
	_geo_loading.text="Cancelling after the current bounded geography validation. No native candidate will be installed."

func _verification_callable(_source_seed:String)->Callable:return Binding.validate_actual

func _source_matches_directory(directory:String,verified:Dictionary)->bool:
	return Binding.verify_manifest(directory,Binding.manifest_for(verified))

func _new_source_binding()->Binding:return Binding.new()

func _start_verification(kind:String,directory:String,auto_camp:bool,source_seed:String=Binding.PLANET_SEED)->Dictionary:
	if _geo_worker!=null or _leaving or not _approved_mode_ready:return {"ok":false,"reason":"Mapped verification unavailable/busy"}
	auto_graphics.reset_observation();_pause_native_time(false)
	if regional_map.visible:regional_map.close_map()
	if onboarding_guide.is_open():onboarding_guide.close_guide()
	city_hud.close_details();management_panel.close_drawer()
	geo_last_result={};_cancel_geo=false;_geo_job={"kind":kind,"directory":directory,"auto_camp":auto_camp,"source_seed":source_seed}
	_geo_worker=Thread.new()
	var status:=_geo_worker.start(Relief.enrich.bind(_verification_callable(source_seed)))
	if status!=OK:_geo_worker=null;return {"ok":false,"reason":"Cannot start geography verifier"}
	_geo_loading.text="Verifying actual OriginFall sphere seed %s and all 9,216 native cell centres. No native world is changed while checking."%source_seed
	_geo_overlay.show();_update_buttons()
	return {"ok":true,"pending_source":true}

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
		if not geo_last_result.ok:_message("Mapped candidate refused; previous world unchanged: "+str(geo_last_result.get("reason",geo_last_result)))
		_update_buttons();return
	super._process(delta)

func _install_geographic_candidate(verified:Dictionary)->Dictionary:
	# Candidate world stays private and unstepped until source and actual
	# runtime frame identity match. Previous paused session is untouched.
	var candidate:=Session.new()
	var result:Dictionary
	if _geo_job.kind=="load":
		if not _source_matches_directory(_geo_job.directory,verified):return {"ok":false,"reason":"Mapped manifest changed during validation"}
		result=candidate.load_local_checkpoint(str(_geo_job.directory).path_join("native"),verified.digest,verified.allowed)
	else:result=candidate.start_local(str(verified.receipt.native_seed_u64),verified.payload,verified.digest,verified.allowed,_geo_job.auto_camp)
	if not result.ok:return result
	var bound:=_new_source_binding()
	if not bound.bind_verified(verified,candidate.world_key,candidate.local_terrain_hash):return {"ok":false,"reason":"Actual geographic frame cannot bind native session"}
	# Only now replace the active session. Candidate native source and frame
	# have one runtime world key; validated actual atlas is no longer needed
	# after immutable frame binding, so the generation result can be freed.
	var relief:=Relief.new()
	if not relief.bind(verified,candidate.local_terrain_hash):return {"ok":false,"reason":"Verified geographic relief unavailable"}
	_mapped_relief=relief
	geographic_binding=bound;session=candidate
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

func save_world(directory:String=ProjectSettings.globalize_path(Binding.SAVE_ROOT))->Dictionary:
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

func _save_and_leave(directory:String=ProjectSettings.globalize_path(Binding.SAVE_ROOT))->void:
	super._save_and_leave(directory)

func _request_exit()->void:
	if _geo_worker!=null:_cancel_verification();return
	super._request_exit()

func _input(event:InputEvent)->void:
	if _geo_worker==null:super._input(event)

func _unhandled_input(event:InputEvent)->void:
	if _geo_worker==null:super._unhandled_input(event)

static func _bounded(cell:Vector2i)->Vector2i:
	return Vector2i(clampi(cell.x,-32,63),clampi(cell.y,-32,63))

func focus_native_cell(cell:Vector2i,follow:bool=false)->bool:
	if session.is_local_terrain() and cell!=_bounded(cell):return false
	return super.focus_native_cell(cell,follow)

func _rebase_for_cell(cell:Vector2i)->void:
	super._rebase_for_cell(_bounded(cell) if session.is_local_terrain() else cell)

func _focus_camera(target:Vector3)->void:
	if session.is_local_terrain():
		target.x=clampf(target.x,float(-32-render_origin_cell.x)*100.0,float(64-render_origin_cell.x)*100.0-0.01)
		target.z=clampf(target.z,float(-32-render_origin_cell.y)*100.0,float(64-render_origin_cell.y)*100.0-0.01)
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
			box.min_value=maxf(box.min_value,-32.0);box.max_value=minf(box.max_value,63.0)

func open_regional_map()->bool:
	if not geographic_binding.is_bound():return false
	regional_map.set_source_limit(geographic_binding.allowed)
	return super.open_regional_map()

func _update_geo_label()->void:
	if not is_instance_valid(_geo_label) or not geographic_binding.is_bound() or _camera==null:return
	var pos:=geographic_binding.project(camera_native_cell())
	if pos.ok:
		_geo_label.text="ACTUAL MAPPED SOURCE • sphere seed %s • 9.6 km square\nCamera native cell (%d,%d) → latitude %.8f°, longitude %.8f°\n200 m sampled visual relief. Woodland silhouettes are illustrative, not harvestable trees. Native slope cost and subcell water/travel are not modeled."%[str(geographic_binding.metadata.planet_seed),pos.native_cell.x,pos.native_cell.y,rad_to_deg(pos.latitude_radians),rad_to_deg(pos.longitude_radians)]

func _exit_tree()->void:
	if _geo_worker!=null:
		_geo_worker.wait_to_finish();_geo_worker=null
	super._exit_tree()
