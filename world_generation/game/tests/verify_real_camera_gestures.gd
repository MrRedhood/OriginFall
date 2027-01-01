extends SceneTree
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func touch(index:int,position:Vector2,pressed:bool,cancelled:bool=false)->void:
	var e:=InputEventScreenTouch.new();e.index=index;e.position=position;e.pressed=pressed;e.canceled=cancelled;e.device=0
	Input.parse_input_event(e.xformed_by(root.get_final_transform()))
func drag(index:int,position:Vector2,relative:Vector2)->void:
	var e:=InputEventScreenDrag.new();e.index=index;e.position=position;e.relative=relative;e.device=0
	Input.parse_input_event(e.xformed_by(root.get_final_transform()))
func mouse(position:Vector2,pressed:bool,button:int=MOUSE_BUTTON_LEFT,device:int=0)->void:
	var e:=InputEventMouseButton.new();e.position=position;e.global_position=position;e.pressed=pressed;e.button_index=button;e.device=device
	Input.parse_input_event(e.xformed_by(root.get_final_transform()))
func motion(position:Vector2,relative:Vector2)->void:
	var e:=InputEventMouseMotion.new();e.position=position;e.global_position=position;e.relative=relative;e.button_mask=MOUSE_BUTTON_MASK_LEFT;e.device=0
	Input.parse_input_event(e.xformed_by(root.get_final_transform()))
func wait_world(menu)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		var sc=menu.world
		if sc!=null and sc.living!=null and sc.living.ready_for_life and sc.workshop.ready and sc.living.focus_job==null:return true
		await create_timer(.05).timeout
	return false
func _hover_world(pos:Vector2)->bool:
	# Real viewport dispatch is the source of truth for UI hit ownership.
	# The journal/dock can cover coordinates that still have a valid 3D ray.
	var e:=InputEventMouseMotion.new();e.position=pos;e.global_position=pos;e.device=0
	Input.parse_input_event(e.xformed_by(root.get_final_transform()))
	return root.gui_get_hovered_control()==null

func _real_visible_hit(sc)->Dictionary:
	# Let the first tap's debounce expire *before* acquiring a live target.
	# Never choose a moving animal/citizen or a 3D ray hidden by HUD controls.
	await create_timer(.11).timeout
	var deadline:=Time.get_ticks_msec()+25000
	while Time.get_ticks_msec()<deadline:
		for c in sc._inspect_candidates():
			if c.kind!="natural":continue
			var center:Vector3=c.transform*c.bounds.get_center()
			if sc.camera.is_position_behind(center):continue
			var screen:Vector2=sc.camera.unproject_position(center)
			if not root.get_visible_rect().grow(-12.0).has_point(screen):continue
			if not _hover_world(screen):continue
			var profile:Dictionary=sc.inspect_screen(screen)
			if profile.is_empty() or str(profile.get("instance_id",""))!=str(c.id):continue
			# Confirm the same stable object and unobstructed GUI hit after a
			# frame boundary; dispatch its real touch without another delay.
			await process_frame
			if not _hover_world(screen):continue
			var repeated:Dictionary=sc.inspect_screen(screen)
			if str(repeated.get("instance_id",""))==str(profile.instance_id):
				return {"pos":screen,"id":profile.instance_id}
		await create_timer(.1).timeout
	return {}
func _real_visible_citizen(sc)->Dictionary:
	await create_timer(.11).timeout
	var deadline:=Time.get_ticks_msec()+18000
	while Time.get_ticks_msec()<deadline:
		for c in sc.settler_view.inspection_candidates():
			if c.kind!="citizen":continue
			var center:Vector3=c.transform*c.bounds.get_center()
			if sc.camera.is_position_behind(center):continue
			var screen:Vector2=sc.camera.unproject_position(center)
			if not root.get_visible_rect().grow(-12.0).has_point(screen):continue
			if not _hover_world(screen):continue
			var profile:Dictionary=sc.inspect_screen(screen)
			if str(profile.get("instance_id",""))==str(c.id):return {"pos":screen,"id":c.id}
		await create_timer(.1).timeout
	return {}

func _verify_citizen_follow(sc)->void:
	# Return from the geodesic rebase to the actual settled camp.
	sc._jump(sc.workshop.camp.point[0],sc.workshop.camp.point[1])
	sc.zoom=15.0;sc._update_camera();sc.settler_refresh=0.0
	# Real wheel input reaches the new exact clamp without changing gameplay.
	for i in 30:
		mouse(Vector2(470,300),true,MOUSE_BUTTON_WHEEL_UP)
		await process_frame
		if sc.zoom<=5.001:break
	ck(is_equal_approx(sc.zoom,5.0),"real zoom reaches five metre close-up clamp")
	# Save validation accepts the new minimum and still rejects a
	# below-minimum value without modifying the authoritative live world.
	var deadline:=Time.get_ticks_msec()+10000
	while Time.get_ticks_msec()<deadline and (sc.living.focus_job!=null or not sc.living._at_boundary() or not sc.workshop.synchronized(sc._current_game_day())):
		await create_timer(.05).timeout
	var payload:Dictionary=sc.workshop.snapshot(sc.living.ecology)
	if not payload.is_empty():
		var point:Array=sc.world.geodesic(sc.world.anchor_lat,sc.world.anchor_lon,sc.target.x,-sc.target.z)
		payload["view"]={"lat":point[0],"lon":point[1],"zoom":5.0}
		if sc._is_virtual_world():
			var gp:Array=sc.world.global_meters(point[0],point[1])
			payload.view["virtual_position"]=sc.VirtualCoordinates.from_meters(gp[0],gp[1],sc.world.side_length_m)
			payload.view["virtual_region_state"]=sc.virtual_regions.snapshot();payload.view["render_window_km"]=sc.render_window_km
		# Match exact disk encoding before validation (JSON numbers/arrays).
		payload=JSON.parse_string(JSON.stringify(payload,"",true,true))
		ck(not sc.workshop._restore_validated(payload).is_empty(),"close zoom survives full save component validation")
		payload.view.zoom=4.99
		ck(sc.workshop._restore_validated(payload).is_empty(),"corrupt below-minimum zoom rejected")
	else:
		ck(false,"close zoom save snapshot ready")

	for i in 15:
		if sc.zoom>=15.0:break
		mouse(Vector2(470,300),true,MOUSE_BUTTON_WHEEL_DOWN)
		await process_frame
	var citizen:=await _real_visible_citizen(sc)
	ck(not citizen.is_empty(),"actual rendered citizen picked through unobstructed viewport")
	if citizen.is_empty():return
	touch(0,citizen.pos,true);touch(0,citizen.pos,false)
	ck(sc.followed_citizen_id==citizen.id and sc.zoom<=12.0 and sc.follow_button.visible,"real citizen tap starts follow and close-up")
	ck(sc.profile_panel.visible and str(sc.profile_panel.current.instance_id)==str(citizen.id),"exact resident profile stays accessible")
	sc.profile_panel.close_profile()
	var sample:Dictionary=sc.settler_view.follow_sample(citizen.id)
	ck(not sample.is_empty() and sc.target.distance_to(sample.position)<.05,"camera tracks exact resident through profile close")
	# Exercise an actual walk presentation from a bounded search route,
	# not an invented new resident or economy mutation.
	var people:Array=sc.workshop.living_residents()
	var destination:Array=sc.world.geodesic(sc.workshop.camp.point[0],sc.workshop.camp.point[1],5.0,0.0)
	var orders:Dictionary={citizen.id:{"point":destination,"day":sc.workshop.construction.current_day()+1,"task":"wood"}}
	sc.settler_view.sync_search_walks(sc.world,people,orders)
	var previous:Vector3=sc.target
	sc.settler_view._paused=false
	for i in 60:
		sc.settler_view._advance_search_walks(.05)
		sc._update_citizen_follow()
	sc.settler_view._paused=true
	sample=sc.settler_view.follow_sample(citizen.id)
	ck(sc.target.distance_to(sample.position)<.05 and sc.target.distance_to(previous)>.1,"camera follows moving wilderness worker")
	ck(sc.followed_citizen_id==citizen.id,"walk retains persistent resident ID")
	ck(sc.follow_button.text.contains("wilderness search"),"mobile follow control reports actual route activity")
	# Actual button resolves follow without needing a world tap.
	var stop_pos:Vector2=sc.follow_button.get_global_rect().get_center()
	touch(0,stop_pos,true);touch(0,stop_pos,false)
	await process_frame
	ck(sc.followed_citizen_id.is_empty() and not sc.follow_button.visible,"Stop follow ends tracking")
	ck(sc._start_citizen_follow(str(citizen.id)),"same resident can be followed again")
	var start:=Vector2(450,320)
	touch(0,start,true);drag(0,start+Vector2(70,20),Vector2(70,20));touch(0,start+Vector2(70,20),false)
	ck(sc.followed_citizen_id.is_empty(),"manual pan releases follow")
	ck(not sc._start_citizen_follow("missing-resident"),"unknown resident cannot start follow")

func _run()->void:
	Input.use_accumulated_input=false
	root.size=Vector2i(960,600);await process_frame
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=menu.menu.find_child("WorldSeed",true,false);seed.text="20261227";seed.text_changed.emit(seed.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	await menu.await_world_instance()
	if not await CampStart.place(self,menu.world):
		push_error("Start New must accept the campfire before gameplay");quit(1);return
	ck(await wait_world(menu),"actual reference world launches")
	if menu.world==null:quit(1);return
	var sc=menu.world;sc.living.game_speed=0.0
	# The opening close-up is already near the pinch limit. Zoom out with
	# real wheel events before testing landscape picks and large pans.
	for i in 24:
		if sc.zoom>=250:break
		mouse(Vector2(480,310),true,MOUSE_BUTTON_WHEEL_DOWN)
		await process_frame
	ck(sc.zoom>=250,"Player can zoom out from camp to landscape scale")
	ck(root.size==Vector2i(960,600) and Input.emulate_mouse_from_touch,"960x600 headless window with real GUI mouse emulation enabled")
	# A real finance button has a 3D ray behind it but must not be
	# considered an unobstructed world pick.
	var finance:Button=sc.hud_layout._finance_button
	ck(is_instance_valid(finance) and finance.is_visible_in_tree() and not _hover_world(finance.get_global_rect().get_center()),"HUD-covered ray rejected before selection")
	var start:=Vector2(300,350);var target0:Vector3=sc.target
	var picks:int=sc.last_pick_ms
	var p0:Dictionary=sc.workshop.production.snapshot()
	# A real fresh touch accepted via viewport event dispatch, not direct method call.
	touch(0,start,true);ck(sc._camera_gestures.accepted.has(0),"one world finger accepted")
	touch(0,start+Vector2(2,1),false);ck(sc.last_pick_ms>picks,"single short tap invokes profile picker")
	await process_frame;await process_frame
	if sc.profile_panel.visible:sc.profile_panel.close_profile()
	var visible:=await _real_visible_hit(sc)
	ck(not visible.is_empty(),"actual imported world mesh can be picked")
	if not visible.is_empty():
		touch(0,visible.pos,true);touch(0,visible.pos,false)
		ck(sc.profile_panel.visible and sc.selected_natural_id==visible.id,"single finger opens actual selected asset profile")
		print("ACTUAL_TOUCH_SELECTION ",visible.id," position=",visible.pos," actual=",sc.selected_natural_id," visible=",sc.profile_panel.visible)
		if sc.profile_panel.visible:sc.profile_panel.close_profile()
	picks=sc.last_pick_ms;target0=sc.target
	# One finger drag: sub-slop has no movement, then pan and return to start must never tap.
	touch(0,start,true);drag(0,start+Vector2(4,2),Vector2(4,2));ck(sc.target==target0,"tap jitter does not pan")
	drag(0,start+Vector2(70,20),Vector2(66,18));ck(sc.target.distance_to(target0)>10 and sc._camera_input_dirty,"drag pans and queues one camera refresh")
	var camera_before:Vector3=sc.camera.position
	drag(0,start+Vector2(100,20),Vector2(30,0));ck(sc.camera.position==camera_before,"multiple packets do not repeatedly rebuild camera")
	await process_frame;await process_frame;ck(not sc._camera_input_dirty and sc.camera.position!=camera_before,"real process flushes coalesced camera refresh")
	drag(0,start,Vector2(-100,-20));touch(0,start,false);ck(sc.last_pick_ms==picks,"drag returning to press location cannot tap")
	await process_frame;await process_frame
	# Two-finger pinch/change centroid, release order differs. No later leftover finger tap.
	var left:=Vector2(260,410);var right:=Vector2(460,410)
	var zoom0:float=sc.zoom;target0=sc.target;picks=sc.last_pick_ms
	touch(1,left,true);touch(2,right,true);ck(sc._camera_gestures.accepted.size()==2,"two distinct world fingers tracked")
	drag(1,left-Vector2(45,0),Vector2(-45,0));drag(2,right+Vector2(45,0),Vector2(45,0))
	ck(sc.zoom<zoom0*.85 and sc.zoom>35,"real two-finger outward pinch zooms in")
	var pinched:float=sc.zoom
	var center_target:Vector3=sc.target
	drag(1,left-Vector2(45,0)+Vector2(30,40),Vector2(30,40));drag(2,right+Vector2(45,0)+Vector2(30,40),Vector2(30,40))
	ck(sc.target.distance_to(center_target)>5 and absf(sc.zoom-pinched)<.001,"parallel two-finger move pans centroid without net zoom")
	touch(2,right+Vector2(75,40),false);var remaining_target:Vector3=sc.target
	drag(1,left-Vector2(15,-40)+Vector2(15,0),Vector2(15,0));ck(sc.target.distance_to(remaining_target)<30,"remaining finger resumes without baseline jump")
	touch(1,left+Vector2(0,40),false);ck(sc.last_pick_ms==picks,"pinch and leftover release never select asset")
	await process_frame;await process_frame
	# Mere second contact (even without movement) also cancels tap.
	touch(0,start,true);touch(3,start+Vector2(130,0),true);touch(3,start+Vector2(130,0),false);touch(0,start,false);ck(sc.last_pick_ms==picks,"second stationary finger suppresses tap")
	# Canceled contact is never a tap, even with stationary coordinates.
	touch(0,start,true);touch(0,start,false,true);ck(sc.last_pick_ms==picks,"canceled touch cannot select")
	await process_frame;await process_frame
	# Real GUI takes precedence, including ordinary button hit. Explicit
	# emulated mouse events belong to GUI and not scene (Godot's native emulation).
	var button_pos:Vector2=sc.workshop_button.get_global_rect().get_center()
	var gui_target:Vector3=sc.target
	
	touch(0,button_pos,true);ck(not sc._camera_gestures.accepted.has(0),"actual UI button touch not accepted by world")
	touch(0,button_pos,false)
	await process_frame;await process_frame
	ck(sc.construction_panel.visible and sc.target==gui_target and sc.last_pick_ms==picks,"real touch opens Build UI without world pan/pick")
	# UI consumes release/crossing, tracked world touch cannot get stuck.
	touch(0,start,true);touch(0,button_pos,false);await process_frame
	ck(sc._camera_gestures.accepted.is_empty() and sc.last_pick_ms==picks,"release over GUI disarms world without click")
	if sc.construction_panel.visible:sc.construction_panel.hide()
	# A second finger beginning over a real UI button blocks a latent world tap
	# but must not be admitted to the world pinch/pan gesture.
	picks=sc.last_pick_ms;target0=sc.target
	touch(0,start,true);touch(1,button_pos,true)
	ck(sc._camera_gestures.raw.size()==2 and sc._camera_gestures.accepted.size()==1,"UI-owned second touch excluded from world gesture")
	drag(0,start+Vector2(50,0),Vector2(50,0));ck(sc.target==target0,"world pan suppressed while second finger belongs to UI")
	touch(1,button_pos,false);touch(0,start+Vector2(50,0),false);ck(sc.last_pick_ms==picks,"UI second finger suppresses latent tap")
	await process_frame;await process_frame
	if sc.construction_panel.visible:sc.construction_panel.hide()
	# A third world finger disarms pinch until exactly two valid contacts remain.
	var three_target:Vector3=sc.target;var three_zoom:float=sc.zoom
	touch(0,left,true);touch(1,right,true);touch(2,start,true)
	drag(0,left+Vector2(50,0),Vector2(50,0));ck(sc.target==three_target and sc.zoom==three_zoom,"three world fingers do not create unstable pinch")
	var raw_mag:=InputEventMagnifyGesture.new();raw_mag.factor=2.0;raw_mag.position=start;raw_mag.device=0;Input.parse_input_event(raw_mag.xformed_by(root.get_final_transform()));ck(sc.zoom==three_zoom,"native magnify cannot double-apply raw touch gesture")
	touch(2,start,false);touch(1,right,false);touch(0,left+Vector2(50,0),false);ck(sc.last_pick_ms==picks,"three-finger sequence never selects")
	# Desktop events continue to work; emulated touch mouse cannot generate second pick.
	await create_timer(.11).timeout
	picks=sc.last_pick_ms
	mouse(start,true,MOUSE_BUTTON_LEFT,InputEvent.DEVICE_ID_EMULATION);mouse(start,false,MOUSE_BUTTON_LEFT,InputEvent.DEVICE_ID_EMULATION);ck(sc.last_pick_ms==picks,"emulated mouse duplicate ignored")
	await process_frame;await process_frame
	start=Vector2(470,300)
	mouse(start,true);mouse(start,false);ck(sc.last_pick_ms>picks,"desktop mouse click preserved")
	if sc.profile_panel.visible:sc.profile_panel.close_profile()
	picks=sc.last_pick_ms;target0=sc.target
	mouse(start,true);motion(start+Vector2(50,20),Vector2(50,20));mouse(start+Vector2(50,20),false);ck(sc.target.distance_to(target0)>5 and sc.last_pick_ms==picks,"desktop drag pans without selection")
	zoom0=sc.zoom;mouse(start,true,MOUSE_BUTTON_WHEEL_UP);ck(sc.zoom<zoom0,"desktop scroll wheel zoom preserved")
	var z:float=sc.zoom;var mag:=InputEventMagnifyGesture.new();mag.position=start;mag.factor=.5;mag.device=0;Input.parse_input_event(mag.xformed_by(root.get_final_transform()));ck(sc.zoom>z,"native magnify without raw contacts works")
	await process_frame;await process_frame
	# External focus-loss notification resets an in-progress gesture.
	touch(0,start,true);sc.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);touch(0,start,false);await process_frame
	ck(sc._camera_gestures.accepted.is_empty() and sc.last_pick_ms==picks,"focus loss cancels touch gesture")
	# Render-local rebase uses existing geodesic path. Live touch keeps accepted baseline.
	sc.target.x=9999.0;var old_anchor:=[sc.world.anchor_lat,sc.world.anchor_lon]
	touch(0,start,true);drag(0,start-Vector2(100,0),Vector2(-100,0));var expected:Array=sc.world.geodesic(old_anchor[0],old_anchor[1],sc.target.x,-sc.target.z)
	await process_frame;await process_frame
	var actual:Array=sc.world.geodesic(sc.world.anchor_lat,sc.world.anchor_lon,sc.target.x,-sc.target.z)
	ck(sc.world.anchor_lon!=old_anchor[1] and sc.world.distance_m(actual[0],actual[1],expected[0],expected[1])<.01 and absf(sc.target.x)<128,"actual scene geodesic rebase preserves global camera location")
	ck(sc._camera_gestures.accepted.has(0),"rebase preserves ongoing pointer membership")
	touch(0,start-Vector2(100,0),false);ck(sc.last_pick_ms==picks,"rebase drag cannot select")
	await _verify_citizen_follow(sc)
	ck(sc.workshop.production.snapshot()==p0 and sc.workshop.construction.list_instances().is_empty(),"camera gestures never change stocks or construction")
	sc.world_return.emit();await process_frame;await process_frame;ck(menu.world==null and menu.menu.visible,"normal menu teardown")
	menu.queue_free();await process_frame
	print("REAL_CAMERA_GESTURES checks=",checks," failures=",failures)
	quit(1 if failures else 0)
