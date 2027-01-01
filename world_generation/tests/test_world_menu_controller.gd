extends SceneTree
const Controller = preload("res://game/ui/world_menu_controller.tscn")
const Stub = preload("res://tests/stub_world.tscn")
const Storage = preload("res://game/ui/menu_storage.gd")
var issues: Array[String] = []
func check(condition: bool, message: String) -> void:
	if not condition: issues.append(message)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var base := "user://bridge_test_" + str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var s := Storage.new(base)
	check(s.write_settings({"schema":2,"master_volume":0.4,"menu_scale":1.25,"graphics":{"schema":1,"profile":"high","fps_cap":90}}),"write committed graphics")
	var c := Controller.instantiate()
	c.world_scene = Stub
	c.storage = s
	root.add_child(c)
	await process_frame
	check(c.world == null and c.menu.visible, "menu first, not world")
	c.menu.start_requested.emit(-55, false)
	check(c.world != null and not c.menu.visible and c.world.requested_seed == -55 and not c.world.restore_requested and c.world.entered_configured, "configure new world before _ready")
	check(c.world.entered_graphics_configured and c.world.graphics_preferences=={"schema":1,"profile":"high","fps_cap":90},"launch forwards exact committed graphics before world ready")
	check(Engine.max_fps==90 and is_equal_approx(root.scaling_3d_scale,1.0),"launch applies actual engine/viewport graphics")
	var first: Node = c.world
	c.menu.start_requested.emit(112, false)
	check(c.world == first, "duplicate launch rejected")
	var f := FileAccess.open(s.save_path(-55), FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	c.world.world_saved.emit(112, 42)
	check(not FileAccess.file_exists(s.meta_path(112)), "foreign seed save notice ignored")
	c.world.world_saved.emit(-55, 43)
	check(s.list_worlds().worlds[0].day == 43, "actual save notice metadata")
	c.world.world_return.emit()
	await process_frame
	check(c.world == null and c.menu.visible and not is_instance_valid(first), "safe return removes previous world")
	c.menu.start_requested.emit(-55,true)
	check(c.world.entered_configured and c.world.restore_requested and c.world.requested_seed == -55, "restore configure before _ready")
	check(c.world.entered_graphics_configured and c.world.graphics_preferences.profile=="high" and c.world.graphics_preferences.fps_cap==90,"restore launch retains exact graphics")
	c.world.world_return.emit()
	await process_frame
	check(is_instance_valid(c.audio_director),"Menu audio owner active before fixture disposal")
	if is_instance_valid(c.audio_director):
		check(await c.audio_director.drain_shutdown(),"Actual menu audio decoder drained")
		check(c.audio_director.shutdown_drained() and not c.audio_director.audio_snapshot().music_loaded and c.audio_director.audio_snapshot().simultaneous==0,"No retained playback at menu fixture disposal")
	c.queue_free()
	await process_frame;await process_frame
	if issues.is_empty():
		print("PASS menu bridge: configured before ready, duplicate launch guarded, save metadata on actual save signal, exact restore seed, committed graphics before ready, actual cap/viewport, safe return")
		quit(0)
	else:
		for issue in issues: push_error(issue)
		quit(1)
