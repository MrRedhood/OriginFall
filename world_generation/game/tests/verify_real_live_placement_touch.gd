extends SceneTree
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
## Actual independent-world menu, touch camera, review panel and ghost marker.
const Controller=preload("res://game/ui/world_menu_controller.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func touch(index:int,pos:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new();e.index=index;e.position=pos;e.pressed=down;e.device=0
	Input.parse_input_event(e.xformed_by(root.get_final_transform()))
func drag(index:int,pos:Vector2,relative:Vector2)->void:
	var e:=InputEventScreenDrag.new();e.index=index;e.position=pos;e.relative=relative;e.device=0
	Input.parse_input_event(e.xformed_by(root.get_final_transform()))
func _inside_scroll(control:Button,scroll:ScrollContainer)->bool:
	if not control.is_visible_in_tree() or control.disabled or not scroll.is_visible_in_tree():return false
	var button_rect:=control.get_global_rect()
	var clip:=scroll.get_global_rect().intersection(root.get_visible_rect())
	# The full hit target should be in the clipping viewport, not just have
	# nonzero geometry somewhere in an offscreen portion of the VBox.
	var bar:=scroll.get_v_scroll_bar()
	if bar.visible:clip.size.x=maxf(0.0,clip.size.x-bar.size.x)
	return button_rect.size.x>0.0 and button_rect.size.y>0.0 and clip.grow(1.0).encloses(button_rect)

func _move_cursor(pos:Vector2)->void:
	var motion:=InputEventMouseMotion.new();motion.position=pos;motion.global_position=pos
	Input.parse_input_event(motion.xformed_by(root.get_final_transform()))

func click(control:Button,scroll:ScrollContainer)->bool:
	# Real scroll layout, including RichTextLabel fit_content and clearance
	# controls, can complete over several frames. At low FPS the old fixed
	# two-frame delay captured an offscreen or stale button center.
	var end:=Time.get_ticks_msec()+8000
	var stable_since:=0
	var stable_frames:=0
	var previous:=Rect2()
	var previous_scroll:=-1
	while Time.get_ticks_msec()<end:
		if not _inside_scroll(control,scroll):
			scroll.ensure_control_visible(control)
			stable_frames=0;stable_since=0
			await process_frame
			continue
		var rect:=control.get_global_rect()
		var offset:=scroll.scroll_vertical
		if rect!=previous or offset!=previous_scroll:
			stable_frames=0;stable_since=Time.get_ticks_msec()
		previous=rect;previous_scroll=offset
		_move_cursor(rect.get_center())
		await process_frame
		if not _inside_scroll(control,scroll) or control.get_global_rect()!=rect or scroll.scroll_vertical!=offset:
			stable_frames=0;stable_since=0;continue
		if root.gui_get_hovered_control()!=control:
			stable_frames=0;stable_since=0;continue
		if stable_since==0:stable_since=Time.get_ticks_msec()
		stable_frames+=1
		if stable_frames<3 or Time.get_ticks_msec()-stable_since<100:continue
		# Observe, but do not emit, the real button signal. Send exactly one
		# press/release pair after the viewport confirms the actual hit target.
		var stable_ms:=Time.get_ticks_msec()-stable_since
		var before_text:=control.text
		var presses:Array[int]=[0]
		var observed:=func():presses[0]+=1
		control.pressed.connect(observed)
		var pos:=rect.get_center()
		var a:=InputEventMouseButton.new();a.position=pos;a.global_position=pos;a.pressed=true;a.button_index=MOUSE_BUTTON_LEFT
		Input.parse_input_event(a.xformed_by(root.get_final_transform()))
		var b:=InputEventMouseButton.new();b.position=pos;b.global_position=pos;b.pressed=false;b.button_index=MOUSE_BUTTON_LEFT
		Input.parse_input_event(b.xformed_by(root.get_final_transform()))
		await process_frame
		control.pressed.disconnect(observed)
		if presses[0]!=1:
			print("TOUCH_CLICK_MISSED button=",before_text," rect=",rect," scroll=",offset," presses=",presses[0])
		else:
			print("TOUCH_GUI_HIT button=",before_text," stable_frames=",stable_frames," stable_ms=",stable_ms," max_fps=",Engine.max_fps)
		return presses[0]==1
	print("TOUCH_TARGET_UNSTABLE button=",control.text," rect=",control.get_global_rect()," clip=",scroll.get_global_rect()," offset=",scroll.scroll_vertical," hovered=",root.gui_get_hovered_control())
	return false
func wait_world(menu)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		var sc=menu.world
		if sc!=null and sc.workshop!=null and sc.workshop.ready and sc.living!=null and sc.living.ready_for_life and sc.living.focus_job==null and sc.workshop.synchronized(sc._current_game_day()) and sc.workshop.site_clearance!=null and sc.worker==null:return true
		await create_timer(.05).timeout
	return false
func wait_quote(sc,expected_rotation:int=0)->bool:
	var end:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<end:
		# Compute the expected site independently from the camera and the
		# requested rotation. The actor stays at the unsnapped position.
		var c:Dictionary=sc._workshop_context()
		var authority=sc.construction_panel._authority
		if authority.tile_placement_enabled() and c.has("lat") and c.has("lon"):
			var tile:Dictionary=authority.snap_tile_site("BLD-000001",c.lat,c.lon,expected_rotation,0,0)
			if not tile.is_empty():c=tile
		var q:Dictionary=sc.site_footprint.current
		if q.get("orientation_deg",-1)==expected_rotation and q.lat==c.lat and q.lon==c.lon and sc.site_footprint.marker.visible and sc.site_footprint.orientation_marker.visible:return true
		await create_timer(.05).timeout
	return false
func run()->void:
	Input.use_accumulated_input=false;root.size=Vector2i(960,600)
	# Optional real low-frame-rate regression run; does not mock events or state.
	var slow_fps:=int(OS.get_environment("ORIGINFALL_QA_TOUCH_MAX_FPS"))
	await process_frame
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=menu.menu.find_child("WorldSeed",true,false);seed.text="20261227";seed.text_changed.emit(seed.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	await menu.await_world_instance()
	if not await CampStart.place(self,menu.world):
		push_error("Start New must accept the campfire before gameplay");quit(1);return
	ck(await wait_world(menu),"actual menu launches deterministic world and local owners")
	if menu.world==null or menu.world.workshop==null:quit(1);return
	var sc=menu.world;sc.living.game_speed=0.0
	# World launch applies the player's quality preferences first. Override
	# the test-only frame cap after launch so the click phase actually runs
	# with the requested slow frames.
	if slow_fps>=5 and slow_fps<=60:Engine.max_fps=slow_fps
	sc._toggle_workshop()
	sc.build_catalog._manage(0);var panel=sc.construction_panel
	ck(panel.visible and panel.select_building_definition("BLD-000001") and await wait_quote(sc),"actual Build tab and both authoritative ghost markers visible")
	var initial:Dictionary=sc.site_footprint.current.duplicate(true)
	var before_stock:String=JSON.stringify(sc.workshop.production.snapshot()).sha256_text()
	var before_state:String=JSON.stringify(sc.workshop.construction.snapshot()).sha256_text()
	var before_pos:Vector3=sc.target
	# GUI owns the workshop; a touch on the visible map beside it goes through
	# actual viewport input and the shared camera gesture system.
	var start:=Vector2(250,450)
	touch(0,start,true);ck(sc._camera_gestures.accepted.has(0),"actual map finger accepted while Build panel open")
	drag(0,start+Vector2(65,14),Vector2(65,14));touch(0,start+Vector2(65,14),false)
	ck(sc.target.distance_to(before_pos)>1.0,"actual screen drag changes selected map centre")
	ck(await wait_quote(sc),"live quote follows touch without manual panel refresh")
	var moved:Dictionary=sc.site_footprint.current
	ck(not initial.is_empty() and (moved.lat!=initial.lat or moved.lon!=initial.lon) and not panel._condition.button_pressed,"new exact coordinates and prior caution cleared")
	ck(JSON.stringify(sc.workshop.production.snapshot()).sha256_text()==before_stock and JSON.stringify(sc.workshop.construction.snapshot()).sha256_text()==before_state,"touch review changes no building or stock owner")
	panel._orientation_picker.select(1);panel._orientation_picker.item_selected.emit(1)
	ck(await wait_quote(sc,90) and sc.site_footprint.current.orientation_deg==90,"rotated actual quote after touch")
	var arrow:PackedVector3Array=sc.site_footprint.orientation_marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	ck(arrow.size()==9 and sc.site_footprint.marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==48,"bounded cardinal direction and exact perimeter")
	# Use the actual scroll container and GUI button event, not a direct action call.
	ck(await click(panel._preview_action,panel._tab_scroll),"actual visible Cancel preview control receives exactly one GUI press")
	ck(panel._preview_cancelled and sc.site_footprint.current.is_empty() and not sc.site_footprint.orientation_marker.visible,"real visible cancel button clears both ghost markers")
	ck(await click(panel._preview_action,panel._tab_scroll),"actual visible Resume preview control receives exactly one GUI press")
	ck(not panel._preview_cancelled and await wait_quote(sc,90),"real resume button obtains fresh site quote")
	ck(JSON.stringify(sc.workshop.production.snapshot()).sha256_text()==before_stock and JSON.stringify(sc.workshop.construction.snapshot()).sha256_text()==before_state,"cancel/resume no stock changes or phantom projects")
	if slow_fps>=5 and slow_fps<=60:ck(Engine.max_fps==slow_fps,"requested test frame cap remains active throughout actual GUI clicks")
	panel.hide();ck(not sc.site_footprint.marker.visible and not sc.site_footprint.orientation_marker.visible,"actual panel close clears both render-only meshes")
	sc.world_return.emit();await process_frame;await process_frame
	ck(menu.world==null and menu.menu.visible,"normal scene teardown")
	menu.queue_free();await process_frame
	print("REAL_LIVE_PLACEMENT_TOUCH checks=",checks," failures=",failures)
	quit(1 if failures else 0)
