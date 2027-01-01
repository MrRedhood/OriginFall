extends Node
## Real application entry. No world/menu simulation script is preloaded here.
## A first frame is submitted before requesting even the menu scene.
const Loading=preload("res://game/ui/loading_progress.gd")
const MENU_PATH="res://game/ui/world_menu_controller.tscn"
const MENU_VIEW_PATH="res://game/ui/main_menu.tscn"
const MENU_ICON_PATH="res://game/ui/preview_icon.svg"
var loading
var _requested:=false
var _started_at:=0
var _active_path:=""
var _menu_icon:Texture2D
var _menu_view:PackedScene
var _icon_warm_usec:=0
func _ready()->void:
	_started_at=Time.get_ticks_msec()
	loading=Loading.new();add_child(loading)
	loading.retry_requested.connect(_request)
	loading.show_phase("Opening OriginFall…","Preparing the main menu.")
	set_process(false)
	# The clear boot surface can actually be rendered before dependency work.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():return
	_request()
func _request()->void:
	if _requested:return
	# First visible curtain has already received two frames. The menu's
	# exact emblem is a render resource, not a large script dependency.
	# Godot 4.8 otherwise leaves an anonymous RefCounted on cold threaded
	# load. Warm only this tiny resource; keep actual scene/script IO async.
	var began:=Time.get_ticks_usec()
	_menu_icon=ResourceLoader.load(MENU_ICON_PATH,"Texture2D") as Texture2D
	_icon_warm_usec=Time.get_ticks_usec()-began
	if _menu_icon==null:
		_fail("The main menu icon could not be prepared.");return
	loading.show_phase("Opening main menu…","Loading menu resources.")
	# Collect the actual nested menu scene before requesting its controller.
	# Cold nested scene loading on a single worker leaked a second renderer
	# reference even with its emblem cached. The actual two threaded stages
	# avoid that leak without parsing the heavy menu synchronously.
	if not _begin_load(MENU_VIEW_PATH):return
	loading.start_art()

func _begin_load(path:String)->bool:
	var result:=ResourceLoader.load_threaded_request(path,"PackedScene")
	if result!=OK:
		_fail("The main menu could not be requested.");return false
	_active_path=path;_requested=true;set_process(true)
	return true

func _process(_delta:float)->void:
	if not _requested:return
	var progress:Array=[]
	var state:=ResourceLoader.load_threaded_get_status(_active_path,progress)
	if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var value:float=float(progress[0]) if progress.size()==1 and float(progress[0])>0.0 else -1.0
		loading.show_phase("Opening main menu…","Menu resources" if _active_path==MENU_VIEW_PATH else "Menu controller resources",value)
	elif state==ResourceLoader.THREAD_LOAD_LOADED:
		var path:=_active_path
		var scene:=ResourceLoader.load_threaded_get(path) as PackedScene
		_requested=false;_active_path=""
		if scene==null:
			_fail("The main menu scene could not be opened.");return
		if path==MENU_VIEW_PATH:
			_menu_view=scene
			loading.show_phase("Opening main menu…","Preparing the selected menu controls.")
			_begin_load(MENU_PATH)
			return
		set_process(false)
		if get_tree().change_scene_to_packed(scene)!=OK:
			_fail("The main menu scene could not be opened.")
		else:
			print("ORIGINFALL_BOOTSTRAP_MENU resources_ms=",Time.get_ticks_msec()-_started_at," icon_warm_usec=",_icon_warm_usec)
			_menu_icon=null;_menu_view=null
	else:
		_fail("Main menu resources are unavailable. Try again.")

func _fail(reason:String)->void:
	_requested=false;_active_path="";_menu_icon=null;_menu_view=null
	set_process(false)
	loading.show_failure(reason,false)

func _exit_tree()->void:
	if _requested:
		# Clean up an explicit graceful exit; the worker does not mutate
		# player data, and normal successful menu handoff has joined it.
		var state:=ResourceLoader.load_threaded_get_status(_active_path)
		if state in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(_active_path)
		_requested=false;_active_path=""
	_menu_icon=null;_menu_view=null
