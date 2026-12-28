extends SceneTree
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
	Input.parse_input_event(e)
func drag(index:int,pos:Vector2,relative:Vector2)->void:
	var e:=InputEventScreenDrag.new();e.index=index;e.position=pos;e.relative=relative;e.device=0
	Input.parse_input_event(e)
func click(control:Control)->void:
	var pos:=control.get_global_rect().get_center()
	var a:=InputEventMouseButton.new();a.position=pos;a.global_position=pos;a.pressed=true;a.button_index=MOUSE_BUTTON_LEFT
	Input.parse_input_event(a)
	var b:=InputEventMouseButton.new();b.position=pos;b.global_position=pos;b.pressed=false;b.button_index=MOUSE_BUTTON_LEFT
	Input.parse_input_event(b)
	await process_frame
func wait_world(menu)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		var sc=menu.world
		if sc!=null and sc.workshop!=null and sc.workshop.ready and sc.living!=null and sc.living.ready_for_life and sc.living.focus_job==null and sc.workshop.synchronized(sc._current_game_day()) and sc.workshop.site_clearance!=null and sc.worker==null:return true
		await create_timer(.05).timeout
	return false
func wait_quote(sc)->bool:
	var end:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<end:
		var c:Dictionary=sc._workshop_context()
		var q:Dictionary=sc.site_footprint.current
		if not q.is_empty() and q.lat==c.lat and q.lon==c.lon and sc.site_footprint.marker.visible and sc.site_footprint.orientation_marker.visible:return true
		await create_timer(.05).timeout
	return false
func run()->void:
	Input.use_accumulated_input=false;root.size=Vector2i(960,600);await process_frame
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=menu.menu.find_child("WorldSeed",true,false);seed.text="20261227";seed.text_changed.emit(seed.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	ck(await wait_world(menu),"actual menu launches deterministic world and local owners")
	if menu.world==null or menu.world.workshop==null:quit(1);return
	var sc=menu.world;sc.living.game_speed=0.0
	sc._toggle_workshop();var panel=sc.construction_panel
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
	ck(await wait_quote(sc) and sc.site_footprint.current.orientation_deg==90,"rotated actual quote after touch")
	var arrow:PackedVector3Array=sc.site_footprint.orientation_marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	ck(arrow.size()==9 and sc.site_footprint.marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==48,"bounded cardinal direction and exact perimeter")
	# Use the actual scroll container and GUI button event, not a direct action call.
	panel._tab_scroll.ensure_control_visible(panel._preview_action);await process_frame;await process_frame
	await click(panel._preview_action)
	ck(panel._preview_cancelled and sc.site_footprint.current.is_empty() and not sc.site_footprint.orientation_marker.visible,"real visible cancel button clears both ghost markers")
	panel._tab_scroll.ensure_control_visible(panel._preview_action);await process_frame
	await click(panel._preview_action)
	ck(not panel._preview_cancelled and await wait_quote(sc),"real resume button obtains fresh site quote")
	ck(JSON.stringify(sc.workshop.production.snapshot()).sha256_text()==before_stock and JSON.stringify(sc.workshop.construction.snapshot()).sha256_text()==before_state,"cancel/resume no stock changes or phantom projects")
	panel.hide();ck(not sc.site_footprint.marker.visible and not sc.site_footprint.orientation_marker.visible,"actual panel close clears both render-only meshes")
	sc.world_return.emit();await process_frame;await process_frame
	ck(menu.world==null and menu.menu.visible,"normal scene teardown")
	menu.queue_free();await process_frame
	print("REAL_LIVE_PLACEMENT_TOUCH checks=",checks," failures=",failures)
	quit(1 if failures else 0)
