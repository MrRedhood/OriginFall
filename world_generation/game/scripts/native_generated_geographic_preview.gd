extends "res://game/scripts/native_mapped_preview.gd"
## Explicit alternative to the approved fixed source. Separate per-seed
## checkpoint roots; ordinary planar native and independent planet unchanged.
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
var _source_cancel:Generated.Cancellation

func _ready()->void:
	super._ready()
	city_hud.title_label.text="SEEDED LOCAL"
	_seed.text=str(randi_range(1,2147483647))
	_seed.max_length=20
	_seed.placeholder_text="Signed sphere seed"
	_seed.tooltip_text="Exact nonzero signed decimal OriginFall seed. Native RNG is derived separately."
	_new_founders.text="Generate & start"
	_new_founders.tooltip_text="Generate an actual suitable dry 3×3 local source, then let native founders act autonomously."
	_approved_mode_ready=Session.local_terrain_available()
	_geo_label.text="SEEDED LOCAL EXPERIMENT • Actual generated sphere, nine dry native chunks (9.6 × 9.6 km). No whole-planet authority or slope/subcell water claim."
	_notice.text="Choose a signed seed, then Generate & start, or Load that seed's separate checkpoint. Native owns all stocks, citizens, calendar and tasks. Source may fail if no suitable bounded candidate."
	_seed.text_changed.connect(func(_text:String):_update_buttons())
	_message("Seeded local experiment • enter an exact nonzero signed sphere seed or keep the generated one; separate per-seed saves.")
	_update_buttons()

func _update_buttons(force:bool=true)->void:
	super._update_buttons(force)
	if not is_instance_valid(_seed) or not is_instance_valid(_new_founders):return
	var active:=not session.last_state.is_empty()
	_seed.editable=not active and not _leaving and _geo_worker==null
	_new_founders.disabled=active or _leaving or _geo_worker!=null or not _approved_mode_ready or not Generated.valid_seed(_seed.text)

func _verification_callable(source_seed:String)->Callable:
	_source_cancel=Generated.Cancellation.new()
	return Generated.generate.bind(source_seed,_source_cancel)

func _cancel_verification()->void:
	if _source_cancel!=null:_source_cancel.cancel()
	super._cancel_verification()

func _source_matches_directory(directory:String,verified:Dictionary)->bool:
	return Binding.verify_manifest(directory,Generated.generated_manifest(verified))

func _new_source_binding()->Binding:return Generated.new()

func start_world(seed:String,enable_autonomous_camp:bool=false)->Dictionary:
	if not Generated.valid_seed(seed) or not session.last_state.is_empty():
		return {"ok":false,"reason":"Choose an exact nonzero signed sphere seed in a new scene"}
	_seed.text=seed
	return _start_verification("start","",enable_autonomous_camp,seed)

func _active_seed()->String:
	return str(geographic_binding.metadata.planet_seed) if geographic_binding.is_bound() else _seed.text

func _expansion_seed()->String:return _active_seed()
func _expansion_directory()->String:return Expanded.directory_for(_active_seed(),true)

func _resolve_directory(directory:String)->String:
	return (_expansion_directory() if session.local_terrain_schema==2 else Generated.directory_for(_active_seed())) if directory.is_empty() else directory

func _reserved_directory(directory:String)->bool:
	var clean:=directory.simplify_path()
	for reserved in ["user://native_canonical",Binding.SAVE_ROOT,Expanded.FIXED_SAVE_ROOT]:
		var protected_root:=ProjectSettings.globalize_path(reserved).simplify_path()
		if clean==protected_root or clean.begins_with(protected_root+"/"):return true
	return false

func load_world(directory:String="")->Dictionary:
	var resolved:=Generated.directory_for(_active_seed()) if directory.is_empty() else directory
	if _geo_worker!=null or _leaving or resolved.is_empty() or _reserved_directory(resolved):return {"ok":false,"reason":"Separate seeded checkpoint unavailable or verification busy"}
	var seed:=Generated.load_manifest_seed(resolved)
	if seed.is_empty() or seed!=_active_seed():
		var failed:={"ok":false,"reason":"Seeded checkpoint missing, wrong mode, or seed does not match the chosen world"}
		_pause_native_time(false);_message(failed.reason);return failed
	return _start_verification("load",resolved,false,seed)

func save_world(directory:String="")->Dictionary:
	var resolved:=_resolve_directory(directory)
	if resolved.is_empty() or _reserved_directory(resolved) or (session.local_terrain_schema==2 and resolved.simplify_path()==Generated.directory_for(_active_seed()).simplify_path()):return {"ok":false,"reason":"Seeded checkpoint directory unavailable or reserved"}
	return super.save_world(resolved)

func _save_and_leave(directory:String="")->void:
	super._save_and_leave(_resolve_directory(directory))

func _exit_tree()->void:
	if _source_cancel!=null:_source_cancel.cancel()
	super._exit_tree()
