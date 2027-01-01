extends Node
## Real application entry. No world/menu simulation script is preloaded here.
## A first frame is submitted before requesting even the menu scene.
const Loading=preload("res://game/ui/loading_progress.gd")
const MENU_PATH="res://game/ui/world_menu_controller.tscn"
var loading
var _requested:=false
var _started_at:=0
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
	loading.show_phase("Opening main menu…","Loading menu resources.")
	var result:=ResourceLoader.load_threaded_request(MENU_PATH,"PackedScene")
	if result!=OK:
		loading.show_failure("The main menu could not be requested.",false);return
	_requested=true;set_process(true)
	loading.start_art()
func _process(_delta:float)->void:
	if not _requested:return
	var progress:Array=[]
	var state:=ResourceLoader.load_threaded_get_status(MENU_PATH,progress)
	if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var value:float=float(progress[0]) if progress.size()==1 and float(progress[0])>0.0 else -1.0
		loading.show_phase("Opening main menu…","Menu resources",value)
	elif state==ResourceLoader.THREAD_LOAD_LOADED:
		_requested=false;set_process(false)
		var scene:=ResourceLoader.load_threaded_get(MENU_PATH) as PackedScene
		if scene==null or get_tree().change_scene_to_packed(scene)!=OK:
			loading.show_failure("The main menu scene could not be opened.",false)
		else:print("ORIGINFALL_BOOTSTRAP_MENU resources_ms=",Time.get_ticks_msec()-_started_at)
	else:
		_requested=false;set_process(false)
		loading.show_failure("Main menu resources are unavailable. Try again.",false)

func _exit_tree()->void:
	if _requested:
		# Clean up an explicit graceful exit; the worker does not mutate
		# player data, and normal successful menu handoff has joined it.
		var state:=ResourceLoader.load_threaded_get_status(MENU_PATH)
		if state in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(MENU_PATH)
		_requested=false
