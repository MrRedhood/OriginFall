extends SceneTree
## Real visible-world input and real stop button in the ordinary isolated
## developer stage. No test-only citizen creation, tracking calls, or stock.
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Camp=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func wait_until(pred:Callable,ms:int=30000)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while not pred.call() and Time.get_ticks_msec()<deadline:await create_timer(.05).timeout
	return pred.call()
func planning(probe)->Dictionary:
	var parsed:Variant=JSON.parse_string(probe._planning_sig) if not probe._planning_sig.is_empty() else {}
	return parsed if parsed is Dictionary else {}
func at(point:Array)->bool:
	if point.size()!=2:return false
	var pt:=Vector2(point[0],point[1])
	if not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(pt):return false
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	for i in 6:await process_frame
	return true
func state_is(probe,wanted:String)->bool:return str(probe._follow_last.get("state",""))==wanted
func no_error_or_state(probe,wanted:String)->bool:
	return await wait_until(func():return state_is(probe,wanted) or state_is(probe,"error")) and state_is(probe,wanted)
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var size:=Vector2i(640,320)
	if "--follow-wide" in OS.get_cmdline_user_args():size=Vector2i(960,600)
	root.size=size
	var probe=root.get_node_or_null("PreviewRuntimeProbe")
	ck(probe!=null and probe._follow_probe_enabled and probe._map_probe_enabled,"Actual developer follow observer enabled")
	if failures:quit(1);return
	var controller=Menu.instantiate();root.add_child(controller);current_scene=controller
	await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text="20261227"
	if controller.storage.save_exists(20261227):printerr("FAIL: follow proof requires fresh user data");quit(1);return
	controller.menu._start_new()
	ck(await controller.await_world_instance(),"Actual asynchronously selected world scene instantiated")
	if failures:quit(1);return
	var world=controller.world
	ck(await wait_until(func():return probe._reported and world!=null and world.camp_picker!=null,90000),"Actual seeded city ready")
	if failures:quit(1);return
	ck(await Camp.place(self,world),"Actual camp confirmation")
	ck(await wait_until(func():return probe._camp_reported,90000),"Actual 30 residents arrived")
	ck(await wait_until(func():return planning(probe).get("state","")=="ready"),"Real direct-build readiness")
	if failures:quit(1);return
	var plan:=planning(probe)
	if not plan.get("paused",false):ck(await at(plan.pause),"Physical pause")
	ck(await wait_until(func():return planning(probe).get("paused",false) and planning(probe).get("settled",false)),"Completed paused game day")
	plan=planning(probe)
	ck(plan.get("planning_removed",false) and await at(plan.button),"Physical Build dock; no Plan control")
	ck(await wait_until(func():return planning(probe).get("state")=="browsing"),"Actual live construction browser")
	if failures:quit(1);return
	ck(await at(planning(probe).card),"Physical unlocked card")
	ck(await wait_until(func():return planning(probe).get("state")=="opened"),"Actual direct-build preview")
	if failures:quit(1);return
	ck(await at(planning(probe).close),"Physical preview close")
	ck(await no_error_or_state(probe,"ready"),"Actual unobstructed visible citizen candidate: "+str(probe._follow_last))
	if failures:quit(1);return
	var ready:Dictionary=probe._follow_last.duplicate(true)
	ck(ready.resident_count==30 and ready.margin_px==1 and ready.zoom_before>12.0 and ready.paused and ready.settled,"Exact bounded physical pick evidence")
	var candidates:Array=world.settler_view.inspection_candidates()
	ck(candidates.any(func(hit):return str(hit.id)==ready.id and hit.kind=="citizen"),"Candidate is a real rendered resident")
	var stock:Dictionary=world.workshop.production.inventory_snapshot()
	var population:int=world.workshop.survival.living_count()
	var day:int=world._current_game_day()
	var sites:int=world.workshop.construction.instance_count(true)
	ck(await at(ready.point),"Input reaches actual world pixel, not a hidden control")
	ck(await no_error_or_state(probe,"following"),"Same-ID actual follow receipt: "+str(probe._follow_last))
	if failures:quit(1);return
	var following:Dictionary=probe._follow_last.duplicate(true)
	ck(following.id==ready.id and following.profile_id==ready.id and world.followed_citizen_id==ready.id,"Exact identity retained in actual profile and camera")
	ck(following.zoom<=12.0 and following.zoom>=5.0 and following.zoom<ready.zoom_before and following.target_error_m<=.1 and following.camera_offset_error_m<=.1 and following.camera_alignment>=.999,"Actual close camera and stationary target alignment")
	var button:Button=world.follow_button
	ck(button.is_visible_in_tree() and following.stop_px_height>=47 and following.stop_px_width>=160 and Geometry.window_from_local(button).y.length()*button.size.y>=47.5,"Visible Stop follow is at least 160×48 physical pixels for readable movement text")
	var actual_sample:Dictionary=world.settler_view.follow_sample(ready.id)
	ck(following.resident_label_visible and world.profile_panel.title_label.text==str(actual_sample.name) and button.text.contains(str(actual_sample.name)) and world.profile_panel.body.text.contains(str(actual_sample.activity)) and world.profile_panel.current.name!=world.profile_panel.title_label.text,"Actual resident name and movement are shown while canonical visual asset name remains intact")
	ck(await at(following.stop),"Touch actual visible Stop follow control")
	ck(await no_error_or_state(probe,"stopped") and world.followed_citizen_id.is_empty() and not world.follow_button.visible,"Actual manual stop clears camera tracking")
	if failures:quit(1);return
	var stopped:Dictionary=probe._follow_last.duplicate(true)
	ck(await at(stopped.profile_close),"Touch actual citizen profile close")
	ck(await no_error_or_state(probe,"closed") and not world.profile_panel.visible,"Profile closes without reactivating follow")
	ck(world.workshop.survival.living_count()==population and population==30 and world.workshop.production.inventory_snapshot()==stock and world._current_game_day()==day and world.workshop.construction.instance_count(true)==sites and world.workshop.production.audit().valid,"Paused camera follow never changes population, stock, time, or construction")
	# Follow may recenter the horizon. The actual subsequent map touch must
	# use a NEW settled observer receipt and retain the close viewpoint.
	var floor_seq:int=probe._follow_last.map_sequence_floor
	ck(await wait_until(func():
		var row:Variant=JSON.parse_string(probe._map_last_sig) if not probe._map_last_sig.is_empty() else {}
		return row is Dictionary and probe._map_sequence>floor_seq and row.get("coarse_loaded",0)==36 and not row.get("map_visible",true)), "Fresh settled map receipt follows the real camera")
	if failures:quit(1);return
	var map_before:Dictionary=JSON.parse_string(probe._map_last_sig)
	ck(await at(map_before.buttons["World map"]),"Touch actual map button after follow")
	ck(await wait_until(func():return world.map_open and world.map.expanded),"Actual full map opens after releasing resident")
	if failures:quit(1);return
	ck(await wait_until(func():
		var row:Variant=JSON.parse_string(probe._map_last_sig)
		return row is Dictionary and row.get("map_visible",false) and row.get("expanded",false)), "Actual opened map receipt")
	var opened:Dictionary=JSON.parse_string(probe._map_last_sig)
	ck(opened.origin_chunk==map_before.origin_chunk and opened.view_local==map_before.view_local,"Opening map preserves actual followed viewpoint")
	ck(await at(opened.buttons["Close"]),"Touch actual map close")
	ck(await wait_until(func():return not world.map_open and not world.get_viewport().disable_3d),"Map close restores 3D")
	ck(await wait_until(func():return probe._map_probe_done),"Fresh actual map-close receipt completes observer")
	var map_after:Dictionary=JSON.parse_string(probe._map_last_sig)
	ck(not map_after.map_visible and not map_after.hidden_3d and map_after.origin_chunk==map_before.origin_chunk and map_after.view_local==map_before.view_local,"Exact post-follow map close observation preserves view")
	ck(world.world.origin_chunk==Vector2i(map_before.origin_chunk[0],map_before.origin_chunk[1]) and is_equal_approx(world.target.x,map_before.view_local[0]) and is_equal_approx(world.target.z,map_before.view_local[1]),"Map close preserves actual follow-selected camera")
	print("CITIZEN_FOLLOW_PROBE_HOST_QA checks=",checks," failures=",failures," viewport=",size," resident=",ready.id," zoom=",following.zoom," touch_px=",following.stop_px_height)
	controller.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
