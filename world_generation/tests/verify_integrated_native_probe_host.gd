extends SceneTree
func _initialize()->void:call_deferred("run")
func settle()->void:await create_timer(.4).timeout
func wait_visual(world:Node)->bool:
	var until:=Time.get_ticks_msec()+15000
	while world.visual_nodes.is_empty() and Time.get_ticks_msec()<until:await process_frame
	await settle()
	return not world.visual_nodes.is_empty()
func run()->void:
	var controller=load("res://game/ui/world_menu_controller.tscn").instantiate()
	root.add_child(controller);current_scene=controller
	await settle()
	if not ClassDB.class_exists("OriginAIWorkforce") or not ClassDB.class_exists("OriginAICanonicalWorld"):quit(1);return
	controller.menu.find_child("PlayButton",true,false).pressed.emit()
	await settle()
	var b:Button=controller.menu.find_child("NativeSettlementButton",true,false)
	if b==null or b.disabled:quit(1);return
	b.pressed.emit()
	await controller.await_world_instance()
	await settle()
	var world:Node=controller.world
	if world==null:quit(1);return
	if not world.start_world("20261227").ok or not await wait_visual(world):quit(1);return
	var a:Dictionary=world.session.last_state.duplicate(true)
	if a.day!=0 or a.humans!=5:quit(1);return
	if not world.advance_day().ok:quit(1);return
	while world.pending_step:await process_frame
	if not await wait_visual(world):quit(1);return
	var first:Dictionary=world.session.last_state.duplicate(true)
	if first.day!=1 or first.hash==a.hash:quit(1);return
	if not world.save_world().ok:quit(1);return
	await settle()
	if not world.advance_day().ok:quit(1);return
	while world.pending_step:await process_frame
	if not await wait_visual(world):quit(1);return
	if not world.load_world().ok or not await wait_visual(world):quit(1);return
	if world.session.last_state.hash!=first.hash:quit(1);return
	print("HOST_INTEGRATED_PROBE_VERIFIED")
	current_scene=null;controller.queue_free();await process_frame;quit(0)
