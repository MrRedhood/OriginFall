extends Node
## Explicit bridge. The menu has no eager dependency on the world scene.
const MenuScene = preload("res://game/ui/main_menu.tscn")
const Storage = preload("res://game/ui/menu_storage.gd")
const Loading = preload("res://game/ui/loading_progress.gd")
const AudioDirector=preload("res://game/scripts/city_audio_director.gd")
const WORLD_PATH="res://planet_preview.tscn"
# Godot 4.8 creates anonymous RefCounted renderer resources when these
# authored shader/texture dependencies are first loaded on a loader thread.
# Warm only the bounded exact presentation resources on the main thread.
# GDScript compilation, scene data and all remaining assets stay threaded.
const MAIN_THREAD_RENDER_RESOURCES: Array[String] = [
	"res://terrain_surface.gdshader", "res://game/scripts/virtual_horizon.gdshader",
	"res://vegetation_wind.gdshader", "res://weather_particles.gdshader",
	"res://game/scripts/planet_overview_map.gdshader", "res://water_surface.gdshader",
	"res://native_terrain_surface.gdshader", "res://game/scripts/pedestrian_path_surface.gdshader",
	"res://game/assets/terrain_detail.png",
]
var _injected_scene:PackedScene
# Explicit tooling/fixture access is lazy (never called by player startup).
@export var world_scene:PackedScene:
	get:return _injected_scene if _injected_scene!=null else load(WORLD_PATH) as PackedScene
	set(value):_injected_scene=value
var menu:Control
var _menu_canvas:CanvasLayer
var _settings_world:WeakRef
var world:Node
var storage:=Storage.new()
var _world_seed:int
var _loading
var _pending:Dictionary={}
var _resource_pending:=false
var _warming_render_resources:=false
var _warm_resource_cursor:=0
var _warm_render_resources:Array[Resource]=[]
var _warm_render_usec:Dictionary={}
var _scene_to_enter:PackedScene
var _loading_world:=false
var _loading_failed:=false
var _started_ms:=0
var _next_world_poll_ms:=0
var _world_input_flags:Vector2i=Vector2i.ZERO
var _startup_clock_release:WeakRef
var _exiting:=false
var audio_director

func _ready()->void:
	_show_menu()
	set_process(false)
	# Menu construction and initial layout come first; soundtrack starts on
	# the next frame, without adding decoder work to first menu paint.
	get_tree().process_frame.connect(_start_audio,CONNECT_ONE_SHOT)
	print("ORIGINFALL_MENU_READY ticks_ms=",Time.get_ticks_msec())

func _start_audio()->void:
	if _exiting or is_instance_valid(audio_director) or not is_inside_tree():return
	audio_director=AudioDirector.new();audio_director.name="OriginFallAudio"
	audio_director.set_preferences(menu.settings);add_child(audio_director)
	menu.preferences_saved.connect(audio_director.set_preferences)
	if is_instance_valid(world):audio_director.set_world(world)

func _show_menu()->void:
	menu=MenuScene.instantiate()
	menu.storage=storage
	# Above the world's HUD, and below the existing loading layer (100).
	_menu_canvas=CanvasLayer.new();_menu_canvas.name="OriginFallMenuLayer";_menu_canvas.layer=90;add_child(_menu_canvas)
	_menu_canvas.add_child(menu)
	menu.start_requested.connect(_start_world)
	menu.exit_requested.connect(_exit_requested)
	menu.native_requested.connect(_start_native_world)
	menu.native_mapped_requested.connect(_start_mapped_native_world)
	menu.native_seeded_requested.connect(_start_seeded_native_world)
	menu.world_settings_closed.connect(_close_world_settings,CONNECT_DEFERRED)
	menu.preferences_saved.connect(_apply_live_world_preferences)

func _start_world(seed:int,restore:bool)->void:
	if _exiting or world!=null or not _pending.is_empty():return
	var request={"path":WORLD_PATH,"seed":seed,"restore":restore,"native":false,"difficulty":menu.requested_difficulty(),"climate":menu.requested_climate(),"graphics":storage.graphics_preferences(menu.settings).duplicate(true)}
	if not restore and menu.has_method("requested_start_site"):request["start_site"]=menu.requested_start_site(seed)
	# Existing injected test/alternate scenes retain deterministic immediate
	# configure-before-ready behavior. No actual game path sets this override.
	if _injected_scene!=null:
		_pending=request
		_enter_world(_injected_scene)
		return
	_request_world(request)

func _start_native_world()->void:
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1" or not ClassDB.class_exists("OriginAICanonicalWorld"):return
	_request_native("res://native_canonical_preview.tscn")

func _start_mapped_native_world()->void:
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1" or not preload("res://game/scripts/originai_canonical_session.gd").local_terrain_available():return
	_request_native("res://native_mapped_preview.tscn")

func _start_seeded_native_world()->void:
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1" or not preload("res://game/scripts/originai_canonical_session.gd").local_terrain_available():return
	_request_native("res://native_generated_geographic_preview.tscn")

func _request_native(path:String)->void:
	if _exiting or world!=null or not _pending.is_empty():return
	_request_world({"path":path,"native":true,"restore":false,"graphics":storage.graphics_preferences(menu.settings).duplicate(true)})

func _request_world(request:Dictionary)->void:
	_pending=request
	_started_ms=Time.get_ticks_msec()
	if not is_instance_valid(_loading):
		_loading=Loading.new();add_child(_loading)
		_loading.retry_requested.connect(_retry_world)
		_loading.back_requested.connect(_cancel_failed)
	_loading.show_phase("Restoring saved world…" if request.restore else "Preparing your world…","Loading the selected game scene.")
	menu.hide()
	_loading_failed=false
	set_process(true)
	# Give the overlay a frame before requesting expensive script dependencies.
	if not get_tree().process_frame.is_connected(_begin_resource_request):
		get_tree().process_frame.connect(_begin_resource_request,CONNECT_ONE_SHOT)

func _begin_resource_request()->void:
	if not is_inside_tree() or _pending.is_empty() or _loading_failed:return
	_warm_resource_cursor=0
	_warm_render_resources.clear();_warm_render_usec.clear()
	_warming_render_resources=true
	_loading.start_art()
	_loading.show_phase("Restoring saved world…" if _pending.restore else "Preparing your world…","Preparing terrain materials.")

func _warm_next_render_resource()->void:
	# At most one resource per process frame; no fake percent or long
	# main-thread script warm. Keep references only until the selected scene
	# has been safely loaded/instantiated and owns its own dependencies.
	if _warm_resource_cursor<MAIN_THREAD_RENDER_RESOURCES.size():
		var path:String=MAIN_THREAD_RENDER_RESOURCES[_warm_resource_cursor]
		_warm_resource_cursor+=1
		# A future standalone compact stage may omit the optional native shader;
		# it is not a dependency of independent gameplay in that tier.
		if path=="res://native_terrain_surface.gdshader" and not _pending.native and not ResourceLoader.exists(path):return
		var began:=Time.get_ticks_usec()
		var resource:Resource=ResourceLoader.load(path,"Shader" if path.ends_with(".gdshader") else "Texture2D")
		if resource==null:
			_fail_loading("The selected terrain materials could not be prepared.");return
		_warm_render_resources.append(resource)
		_warm_render_usec[path]=Time.get_ticks_usec()-began
		return
	_warming_render_resources=false
	var code:=ResourceLoader.load_threaded_request(str(_pending.path),"PackedScene")
	if code!=OK:
		_fail_loading("The selected world resources could not be requested.");return
	_resource_pending=true

func render_resource_warm_snapshot()->Dictionary:
	return {"usec":_warm_render_usec.duplicate(),"retained":_warm_render_resources.size(),"pending":_warming_render_resources}


func _process(_delta:float)->void:
	# Release on the next process frame, after the first interactive frame
	# has been published without any invisible day or inventory changes.
	# A return/failure can invalidate this exact owner while it is queued.
	if _startup_clock_release!=null:
		var ready_world=_startup_clock_release.get_ref()
		_startup_clock_release=null
		if is_instance_valid(ready_world) and ready_world==world:ready_world.call("set_startup_calendar_held",false)
		set_process(false)
		return
	if _loading_failed:return
	if _warming_render_resources:
		_warm_next_render_resource();return
	if _resource_pending:
		var steps:Array=[]
		var state:=ResourceLoader.load_threaded_get_status(str(_pending.path),steps)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_loading.show_phase("Restoring saved world…" if _pending.restore else "Preparing your world…","Game scene resources",float(steps[0]) if steps.size()==1 and float(steps[0])>0.0 else -1.0)
		elif state==ResourceLoader.THREAD_LOAD_LOADED:
			_resource_pending=false
			_scene_to_enter=ResourceLoader.load_threaded_get(str(_pending.path)) as PackedScene
			if _scene_to_enter==null:_fail_loading("The selected world scene is invalid.");return
			_loading.show_phase("Opening game scene…","Preparing terrain and the settlement interface.")
		else:_fail_loading("The selected world resources could not be loaded.")
		return
	# One additional process frame presents the correct phase before the
	# main-thread-only Node instantiation and RenderingServer setup.
	if _scene_to_enter!=null:
		var scene:=_scene_to_enter;_scene_to_enter=null;_enter_world(scene);return
	if _loading_world and is_instance_valid(world):
		var now:=Time.get_ticks_msec()
		if now<_next_world_poll_ms:return
		_next_world_poll_ms=now+100
		var status:Dictionary=world.call("startup_loading_snapshot")
		if status.get("failed",false):_fail_loading(str(status.get("detail","World could not be prepared.")))
		elif status.get("ready",false):
			world.set_process_input(bool(_world_input_flags.x));world.set_process_unhandled_input(bool(_world_input_flags.y))
			_loading_world=false;_pending={};_loading.hide_progress()
			if world.has_method("set_startup_calendar_held"):_startup_clock_release=weakref(world)
			else:set_process(false)
			print("ORIGINFALL_WORLD_LOAD_READY elapsed_ms=",Time.get_ticks_msec()-_started_ms)
		else:_loading.show_phase(str(status.get("title","Preparing world…")),str(status.get("detail","")),float(status.get("fraction",-1.0)))

func _enter_world(scene:PackedScene)->void:
	var request:=_pending
	var requested:=scene.instantiate()
	if requested==null:
		_fail_loading("World scene could not be instantiated.");return
	var return_signal:="exit_requested" if request.native else "world_return"
	if not requested.has_signal(return_signal) or (request.native and not requested is Node3D) or (not request.native and not requested.has_method("set_requested_world")):
		requested.free();_fail_loading("World scene lacks its return bridge.");return
	if not request.native:
		requested.call("set_requested_world",int(request.seed),bool(request.restore))
		if requested.has_method("set_virtual_world_requested"):requested.call("set_virtual_world_requested")
		if not request.restore and requested.has_method("set_requested_difficulty"):requested.call("set_requested_difficulty",request.difficulty)
		if not request.restore and requested.has_method("set_requested_climate"):requested.call("set_requested_climate",request.climate)
		if not request.restore and not request.get("start_site",{}).is_empty() and requested.has_method("set_requested_start_site"):requested.call("set_requested_start_site",request.start_site)
		if not request.restore and requested.has_method("request_camp_placement"):requested.call("request_camp_placement")
		_world_seed=int(request.seed)
		if requested.has_signal("world_saved"):requested.connect("world_saved",_record_saved_world)
	storage.apply_graphics(menu.settings,get_viewport())
	if requested.has_method("set_graphics_preferences"):requested.call("set_graphics_preferences",request.graphics)
	requested.connect(return_signal,_return_to_menu)
	if requested.has_signal("world_settings_requested"):requested.connect("world_settings_requested",_open_world_settings)
	if is_instance_valid(_loading) and requested.has_method("startup_loading_snapshot") and requested.has_method("set_startup_calendar_held"):
		# Before _ready creates the real living-world node. Native and
		# injected scenes without this interface retain their own lifecycles.
		requested.call("set_startup_calendar_held",true)
	menu.hide();world=requested;add_child(world)
	_warm_render_resources.clear()
	if is_instance_valid(audio_director):audio_director.set_world(world)
	_next_world_poll_ms=0
	_loading_world=is_instance_valid(_loading) and world.has_method("startup_loading_snapshot")
	if _loading_world:
		# Raw world input precedes GUI input. Keep the loading curtain from
		# arming a camera finger/gesture while streaming that exact first
		# local view. World _process and child render workers remain active.
		_world_input_flags=Vector2i(int(world.is_processing_input()),int(world.is_processing_unhandled_input()))
		world.set_process_input(false);world.set_process_unhandled_input(false)
	if not _loading_world:
		_pending={}
		if is_instance_valid(_loading):_loading.hide_progress()
		set_process(false)

func _fail_loading(reason:String)->void:
	_resource_pending=false;_warming_render_resources=false;_warm_render_resources.clear();_startup_clock_release=null;_scene_to_enter=null;_loading_world=false;_loading_failed=true
	set_process(false)
	if is_instance_valid(_loading):_loading.show_failure(reason)
	else:push_error(reason)

func _retry_world()->void:
	if not _loading_failed or _pending.is_empty():return
	var request:=_pending.duplicate(true)
	_discard_failed_world()
	_request_world(request)

func _cancel_failed()->void:
	if not _loading_failed:return
	_discard_failed_world()
	if is_instance_valid(_loading):_loading.hide_progress()
	menu.show()

func _discard_failed_world()->void:
	# Only a finished failed world reaches this path. _exit_tree joins any
	# residual render workers; no saved file is modified or silently repaired.
	if is_instance_valid(world):
		if is_instance_valid(audio_director):audio_director.set_world(null)
		world.queue_free();world=null
	_pending={};_loading_failed=false;_startup_clock_release=null

# Host/UI callers can await a selected scene without forcing synchronous
# resource loading. Failure/timeout remains observable to the caller.
func is_loading_world()->bool:return is_instance_valid(_loading) and _loading.is_showing()

func await_world_instance(timeout_ms:int=120000)->bool:
	var deadline:=Time.get_ticks_msec()+timeout_ms
	while world==null and not _loading_failed and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	return world!=null

func _open_world_settings()->void:
	if _settings_world!=null or not is_instance_valid(world) or not _pending.is_empty() or is_loading_world() or not world.has_method("begin_world_settings"):return
	if not bool(world.call("begin_world_settings")):return
	_settings_world=weakref(world)
	menu.show_world_settings()

func _close_world_settings()->void:
	if _settings_world==null:return
	var owner=_settings_world.get_ref()
	_settings_world=null
	menu.hide_world_settings()
	if is_instance_valid(owner) and owner==world and owner.has_method("end_world_settings"):owner.call("end_world_settings")

func _apply_live_world_preferences(settings:Dictionary)->void:
	if _settings_world==null:return
	var owner=_settings_world.get_ref()
	if is_instance_valid(owner) and owner==world and owner.has_method("set_graphics_preferences"):owner.call("set_graphics_preferences",storage.graphics_preferences(settings))

func _record_saved_world(seed:int,game_day:int)->void:
	if seed==_world_seed and not storage.save_metadata(seed,game_day):
		push_warning("World files saved; menu metadata could not be recorded")

func _return_to_menu()->void:
	if world==null:return
	_close_world_settings()
	var returning:=world;world=null
	if is_instance_valid(audio_director):audio_director.set_world(null)
	returning.queue_free()
	_pending={};_warming_render_resources=false;_warm_render_resources.clear();_startup_clock_release=null;_loading_world=false;_loading_failed=false
	if is_instance_valid(_loading):_loading.hide_progress()
	set_process(false)
	storage.apply_graphics(menu.settings,get_viewport())
	menu.show_home();menu.show()

func _exit_requested()->void:
	if _exiting or world!=null or not _pending.is_empty():return
	_exiting=true
	# Stop audio before engine shutdown so an active Vorbis decoder is not
	# stranded in the audio server. This is bounded and driver-aware.
	if is_instance_valid(audio_director):await audio_director.drain_shutdown()
	if is_inside_tree():get_tree().quit()

func _exit_tree()->void:
	var tree:=get_tree()
	if tree!=null:
		if tree.process_frame.is_connected(_start_audio):tree.process_frame.disconnect(_start_audio)
		if tree.process_frame.is_connected(_begin_resource_request):tree.process_frame.disconnect(_begin_resource_request)
	# Scene resources are detached data until the selected PackedScene
	# is instantiated. Finish the outstanding request on graceful exit,
	# rather than tearing down the engine beneath its compiler worker.
	if _resource_pending and not _pending.is_empty():
		var path:=str(_pending.path)
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(path)
		_resource_pending=false
	_warming_render_resources=false
	_warm_render_resources.clear()
	_startup_clock_release=null
