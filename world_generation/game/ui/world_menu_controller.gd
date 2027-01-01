extends Node
## Explicit bridge. The main scene, world preview and simulation remain separate.
const MenuScene = preload("res://game/ui/main_menu.tscn")
const Storage = preload("res://game/ui/menu_storage.gd")
@export var world_scene: PackedScene
var menu: Control
var world: Node
var storage := Storage.new()
var _world_seed: int

func _ready() -> void:
	_show_menu()

func _show_menu() -> void:
	menu = MenuScene.instantiate()
	menu.storage = storage
	add_child(menu)
	menu.start_requested.connect(_start_world)
	menu.exit_requested.connect(_exit_requested)
	menu.native_requested.connect(_start_native_world)
	menu.native_mapped_requested.connect(_start_mapped_native_world)
	menu.native_seeded_requested.connect(_start_seeded_native_world)

func _start_world(seed: int, restore: bool) -> void:
	if world != null or world_scene == null:
		return
	var requested := world_scene.instantiate()
	if not requested.has_method("set_requested_world") or not requested.has_signal("world_return"):
		requested.free()
		push_error("World scene lacks menu bridge")
		return
	# The parent game owns save validation and generation. No large JSON reads here.
	requested.call("set_requested_world", seed, restore)
	if requested.has_method("set_virtual_world_requested"):requested.call("set_virtual_world_requested")
	if not restore and requested.has_method("set_requested_difficulty"):requested.call("set_requested_difficulty",menu.requested_difficulty())
	if not restore and requested.has_method("set_requested_climate"):requested.call("set_requested_climate",menu.requested_climate())
	if not restore and requested.has_method("request_camp_placement"):
		requested.call("request_camp_placement")
	# Forward the committed choice, not an unconfirmed in-progress Settings page.
	var graphics: Dictionary = storage.graphics_preferences(menu.settings)
	storage.apply_graphics(menu.settings, get_viewport())
	if requested.has_method("set_graphics_preferences"):
		requested.call("set_graphics_preferences", graphics.duplicate(true))
	requested.connect("world_return", _return_to_menu)
	_world_seed = seed
	if requested.has_signal("world_saved"):
		requested.connect("world_saved", _record_saved_world)
	menu.hide()
	world = requested
	add_child(world)

func _start_native_world()->void:
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":return
	if world!=null or not ClassDB.class_exists("OriginAICanonicalWorld"):return
	var scene:=load("res://native_canonical_preview.tscn") as PackedScene
	if scene==null:
		push_error("Native settlement scene unavailable");return
	var requested:=scene.instantiate()
	if not requested.has_signal("exit_requested"):
		requested.free();push_error("Native settlement has no return bridge");return
	requested.connect("exit_requested",_return_to_menu)
	# The native scene owns its own checkpoint and clock; no planetary-session
	# metadata or independent workshop is opened in this path.
	storage.apply_graphics(menu.settings,get_viewport())
	if requested.has_method("set_graphics_preferences"):
		requested.call("set_graphics_preferences",storage.graphics_preferences(menu.settings).duplicate(true))
	menu.hide()
	world=requested
	add_child(world)

func _start_mapped_native_world()->void:
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":return
	if world!=null or not preload("res://game/scripts/originai_canonical_session.gd").local_terrain_available():return
	var scene:=load("res://native_mapped_preview.tscn") as PackedScene
	if scene==null:return
	var requested:=scene.instantiate()
	requested.connect("exit_requested",_return_to_menu)
	storage.apply_graphics(menu.settings,get_viewport())
	requested.call("set_graphics_preferences",storage.graphics_preferences(menu.settings).duplicate(true))
	menu.hide();world=requested;add_child(world)

func _start_seeded_native_world()->void:
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":return
	if world!=null or not preload("res://game/scripts/originai_canonical_session.gd").local_terrain_available():return
	var scene:=load("res://native_generated_geographic_preview.tscn") as PackedScene
	if scene==null:return
	var requested:=scene.instantiate()
	requested.connect("exit_requested",_return_to_menu)
	storage.apply_graphics(menu.settings,get_viewport())
	requested.call("set_graphics_preferences",storage.graphics_preferences(menu.settings).duplicate(true))
	menu.hide();world=requested;add_child(world)

func _record_saved_world(seed: int, game_day: int) -> void:
	if seed == _world_seed and not storage.save_metadata(seed, game_day):
		push_warning("World files saved; menu metadata could not be recorded")

func _return_to_menu() -> void:
	# The world emits this only after stopping or handing off its workers safely.
	if world == null:
		return
	var returning := world
	world = null
	returning.queue_free()
	storage.apply_graphics(menu.settings,get_viewport())
	menu.show()
	menu.show_home()

func _exit_requested() -> void:
	if world == null:
		get_tree().quit()
