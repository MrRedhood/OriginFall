extends SceneTree
const MenuController=preload("res://game/ui/world_menu_controller.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(reason)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	ck(ClassDB.class_exists("OriginAICanonicalWorld"),"Required actual native extension")
	if failures:quit(1);return
	var controller:=MenuController.instantiate()
	root.add_child(controller)
	await process_frame
	ck(controller.menu!=null and controller.world==null,"Actual main menu first")
	controller.menu.show_play()
	await process_frame
	var button:=controller.menu.find_child("NativeSettlementButton",true,false) as Button
	ck(button!=null and not button.disabled and button.is_visible_in_tree(),"Native settlement launch visible and enabled")
	if button==null or button.disabled:quit(1);return
	button.pressed.emit()
	var loaded:bool=await controller.await_world_instance()
	ck(loaded and controller.world.name=="NativeCanonicalPreview" and not controller.menu.visible and not controller.is_loading_world(),"Real native scene launched from actual menu")
	if controller.world==null:quit(1);return
	var warm:Dictionary=controller.render_resource_warm_snapshot()
	ck(warm.usec.size()==controller.MAIN_THREAD_RENDER_RESOURCES.size() and warm.retained==0 and not warm.pending and warm.usec.has("res://native_terrain_surface.gdshader"),"Exact native renderer warm completes and releases temporary owner")
	var scene:Node=controller.world
	ck(controller._startup_clock_release==null and not scene.has_method("set_startup_calendar_held"),"Native canonical route retains its own separate calendar authority; independent startup hold is never imposed")
	var started:Dictionary=scene.start_world("20261227")
	ck(started.ok and int(scene.session.last_state.humans)==5 and int(scene.session.last_state.day)==0,"Canonical starting world actual five humans, not synthetic")
	ck(scene.rows.size()==5,"All native founder records exposed")
	var names:Array=[]
	for v in scene.rows.values():names.append(v.display_name)
	for n in ["Om","Mira","Ananya","Kavya","Ishita"]:ck(n in names,"Canonical native name "+n)
	ck(scene.terrain_nodes.size()==4,"Actual native chunk visuals")
	scene._request_exit()
	ck(scene._leave_dialog.visible,"Menu return asks before leaving")
	scene._leave_dialog.confirmed.emit()
	await process_frame
	await process_frame
	ck(controller.world==null and controller.menu.visible,"Safe menu return; no duplicate live worlds")
	ck(not is_instance_valid(scene),"Native world node released")
	ck(is_instance_valid(controller.audio_director) and controller.audio_director.audio_snapshot().music_playing,"Actual return-to-menu soundtrack active before app teardown")
	ck(await controller.audio_director.drain_shutdown(),"Actual native menu teardown drains detached audio-server decoder before controller disposal")
	ck(controller.audio_director.shutdown_drained() and not controller.audio_director.audio_snapshot().music_loaded and controller.audio_director.audio_snapshot().simultaneous==0,"No retained playable audio stream at native controller teardown")
	controller.free()
	print("NATIVE MENU GAMEPLAY checks=",checks," failures=",failures)
	quit(1 if failures else 0)
