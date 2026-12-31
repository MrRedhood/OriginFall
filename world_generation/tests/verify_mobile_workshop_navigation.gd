extends SceneTree
## Actual scene, simulation-owned definitions and responsive UI. No fake data.
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=5)->void:
	for i in n:await process_frame
func bounds(c:Control)->bool:
	var r:=c.get_global_rect()
	return r.position.x>=-1 and r.position.y>=-1 and r.end.x<=root.size.x+1 and r.end.y<=root.size.y+1
func click(button:Control)->void:
	var p:=button.get_global_rect().get_center()
	var press:=InputEventMouseButton.new();press.position=p;press.global_position=p;press.pressed=true;press.button_index=MOUSE_BUTTON_LEFT;Input.parse_input_event(press)
	var release:=InputEventMouseButton.new();release.position=p;release.global_position=p;release.pressed=false;release.button_index=MOUSE_BUTTON_LEFT;Input.parse_input_event(release)
	await frames()
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	root.size=Vector2i(960,600)
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(0,false)
	root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+90000
	while (scene.workshop==null or not scene.workshop.ready or scene.living==null or not scene.living.ready_for_life) and Time.get_ticks_msec()<deadline:
		await create_timer(.05).timeout
	ck(scene.workshop!=null and scene.workshop.ready,"world ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	await frames()
	await click(scene.workshop_button)
	var panel:Control=scene.construction_panel
	ck(panel.visible,"Build & craft opens actual workshop")
	scene.hud_layout._refresh_stocks()
	for id in scene.hud_layout.STOCK_KEYS:
		var expected:String=str(scene.workshop.production.available(id))
		ck(scene.hud_layout._stock_names[id].text==scene.hud_layout.STOCK_KEYS[id] and scene.hud_layout._stock_cells[id].text==expected,"displayed exact stock name and balance: "+id)
	ck(panel._tab_pages.size()==4 and panel._tab_buttons.size()==4,"four meaningful existing work lanes")
	var original_count:int=scene.workshop.construction.instance_count()
	var stock_before:Dictionary=scene.workshop.production.workshop_stock_view("",30)
	var source_defs:Array=scene.workshop.construction.definitions()
	ck(panel._defs.size()==source_defs.size() and source_defs.size()>=90,"exact authoritative building registry represented")
	var found_roles:Dictionary={}
	for row in source_defs:found_roles[row.role]=int(found_roles.get(row.role,0))+1
	for i in range(1,panel._role_picker.item_count):
		panel._role_picker.select(i);panel._role_picker.item_selected.emit(i)
		var role:String=str(panel._role_picker.get_item_metadata(i))
		ck(panel._defs.size()==found_roles.get(role,0),"role filters canonical definitions: "+role)
		for d in panel._defs:ck(str(d.role)==role,"every matching role is canonical")
	panel._role_picker.select(0);panel._role_picker.item_selected.emit(0)
	panel._building_search.text="Lean-to";panel._building_search.text_changed.emit("Lean-to")
	ck(panel._defs.size()==1 and panel._defs[0].id=="BLD-000001","search name")
	panel._building_search.text="Modern";panel._building_search.text_changed.emit("Modern")
	for d in panel._defs:ck(str(d.era)=="Modern" or str(d.name).to_lower().contains("modern"),"era search actual metadata")
	panel._building_search.text="BLD-000001";panel._building_search.text_changed.emit("BLD-000001")
	ck(panel._defs.size()==1 and panel._defs[0].id=="BLD-000001","search stable ID")
	panel._building_search.text="absolutely-no-such-blueprint";panel._building_search.text_changed.emit(panel._building_search.text)
	ck(panel._defs.is_empty() and panel._def_picker.disabled and panel._place.disabled,"empty result is not a placeable blueprint")
	ck(panel.select_building_definition("BLD-000001") and panel._defs.size()==source_defs.size(),"exact ID selection clears incompatible filter")
	ck(panel._site_label.text.contains("Materials"),"actual quote still shows resource costs")
	panel._orientation_picker.select(1);panel._orientation_picker.item_selected.emit(1)
	ck(panel._orientation_deg==90,"actual cardinal rotation retained")
	var rotate:Button
	for child in panel._orientation_picker.get_parent().get_children():
		if child is Button and child.text=="Rotate":rotate=child
	ck(rotate!=null and rotate.size.y>=42,"dedicated rotation control")
	if rotate!=null:
		rotate.pressed.emit()
		ck(panel._orientation_deg==180,"rotate advances another legal cardinal step")
	for size_value in [Vector2i(960,600),Vector2i(1280,720),Vector2i(800,500),Vector2i(720,480)]:
		root.size=size_value
		await frames()
		ck(scene.hud_layout._action_top>scene.hud_layout.hud_bottom,"thumb dock below primary world controls")
		ck(bounds(panel),"workshop inside viewport")
		ck(bounds(scene.hud_layout._stock_row),"stock counters inside viewport")
		ck(not scene.hud_layout._stock_row.get_global_rect().intersects(panel.get_global_rect()),"stock counters visible with workshop open")
		var dock:Rect2=scene.hud_layout._dock.get_global_rect()
		ck(not dock.intersects(panel.get_global_rect()),"side workshop never obscures thumb dock")
		for i in 4:
			ck(bounds(panel._tab_buttons[i]) and panel._tab_buttons[i].size.y>=42,"tab remains touch-sized")
			await click(panel._tab_buttons[i])
			ck(panel._active_tab==i,"actual mouse input switches tab "+str(i))
			for j in 4:ck(panel._tab_pages[j].visible==(i==j),"only selected page visible")
			if i>0:ck(scene.site_footprint.current.is_empty(),"no misleading ghost on a non-placement lane")
		await click(panel._tab_buttons[0])
	ck(scene.workshop.construction.instance_count()==original_count,"navigation/filters do not place structures")
	ck(scene.workshop.production.workshop_stock_view("",30)==stock_before,"navigation/filters do not change inventory")
	# Explicit close, then toggle via the accessible dock.
	scene.workshop_button.pressed.emit()
	await frames()
	ck(not panel.visible and scene.site_footprint.current.is_empty(),"close clears footprint")
	# Use the actual finite nearby-tree gather action in the reference world.
	var gather_end:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<gather_end and (scene.chunks.size()<25 or scene.workshop.gathering==null):
		await create_timer(.1).timeout
	var before:int=scene.workshop.production.available("maple_log")
	scene._queue_nearest_tree()
	var receipt_end:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<receipt_end and not scene.pending_gather.is_empty():await create_timer(.05).timeout
	await create_timer(.5).timeout
	var after:int=scene.workshop.production.available("maple_log")
	ck(after-before==240,"actual finite tree harvest yields exactly 240 maple logs")
	ck(scene.hud_layout._stock_names["maple_log"].text=="Maple logs" and scene.hud_layout._stock_cells["maple_log"].text==str(after),"live HUD updates automatically from committed stock")
	print("MOBILE WORKSHOP NAVIGATION checks=",checks," failures=",failures," definitions=",source_defs.size()," roles=",JSON.stringify(found_roles))
	scene.queue_free();await frames();quit(1 if failures else 0)
