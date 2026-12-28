extends SceneTree
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var output:=""
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	if not ok:failures+=1;push_error(label)
func frames(n:int=5)->void:
	for i in n:await process_frame
func click(c:Control)->void:
	var pt:=Geometry.point(c,c.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	await frames()
func capture(label:String)->void:
	await frames(4)
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	ck(im!=null and not im.is_empty(),"Actual graphical viewport "+label)
	if im!=null and not im.is_empty():ck(im.save_png(output.path_join(label+".png"))==OK,"Capture "+label)
func run()->void:
	output=OS.get_environment("ORIGINFALL_HUD_RENDER")
	if output.is_empty():quit(1);return
	DirAccess.make_dir_recursive_absolute(output)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(1600,720) if OS.get_environment("ORIGINFALL_HUD_WIDE_ONLY")=="1" else Vector2i(640,320)
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(20261227,false)
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		if scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.chunks.size()==25 and scene.chunk_worker==null:break
		await create_timer(.05).timeout
	ck(scene.workshop!=null and scene.workshop.ready and scene.chunks.size()==25,"Actual reference planet and workshop ready")
	if failures:scene.queue_free();quit(1);return
	scene.living.game_speed=0.0
	await create_timer(.4).timeout
	var dimensions_to_render:Array[Vector2i]=[Vector2i(1600,720)] if OS.get_environment("ORIGINFALL_HUD_WIDE_ONLY")=="1" else [Vector2i(640,320),Vector2i(1600,720)]
	for dimensions in dimensions_to_render:
		root.size=dimensions
		await frames(15)
		var suffix:="%dx%d"%[dimensions.x,dimensions.y]
		await capture("world_"+suffix)
		ck(scene.hud_layout._pause_button.is_visible_in_tree(),"Actual one-tap automatic clock control")
		await click(scene.workshop_button)
		ck(scene.construction_panel.visible,"Actual physical Build button")
		await capture("build_"+suffix)
		await click(scene.workshop_button)
		await click(scene.hud_layout._advance_button)
		ck(scene.hud_layout._calendar.visible,"Actual physical Advance button")
		await capture("calendar_"+suffix)
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		await click(scene.hud_layout._world_button)
		ck(scene.hud_layout._world_dialog.visible,"Actual physical World actions button")
		await capture("world_actions_"+suffix)
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		await click(scene.hud_layout._status_button)
		ck(scene.hud_layout._details.visible,"Actual physical Status button")
		await capture("status_"+suffix)
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		print("WORLD_HUD_PHYSICAL ",suffix," ",JSON.stringify(Geometry.diagnostic(scene.ui_root)))
	print("WORLD_HUD_RENDER failures=",failures," renderer=",RenderingServer.get_video_adapter_api_version())
	scene.queue_free();await frames();quit(1 if failures else 0)
