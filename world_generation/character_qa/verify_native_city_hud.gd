extends SceneTree
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=5)->void:
	for i in n:await process_frame
func wait_day(scene:Node,target:int)->void:
	for i in range(300):
		if int(scene.session.last_state.get("day",-1))>=target and not scene.pending_step:return
		await process_frame
func click(scene:Node,c:Control)->void:
	var p:=Geometry.point(c,c.size*.5)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
		root.push_input(e,false)
	await frames()
func physical_touch(point:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new();e.position=point;e.index=0;e.pressed=pressed
	root.push_input(e,false)
func in_bounds(control:Control)->bool:
	var t:=Geometry.window_from_local(control)
	var rect:=Rect2(t*Vector2.ZERO,t.basis_xform(control.size))
	return Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(rect)
func by_caption(node:Node,caption:String)->Button:
	if node is Button and node.text==caption:return node
	for child in node.get_children():
		var b:=by_caption(child,caption)
		if b!=null:return b
	return null
func clean_directory(path:String)->void:
	var d:=DirAccess.open(path)
	if d!=null:
		for f in d.get_files():d.remove(f)
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(640,320)
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await frames(15)
	var hud:Control=scene.city_hud
	ck(hud.setup_group.visible and not hud.view_group.visible and scene._new_founders.is_visible_in_tree(),"Startup setup visible; unusable world controls hidden")
	ck(in_bounds(scene._new_founders) and in_bounds(scene._seed) and scene._seed.size.y>=48,"Physical small-screen startup controls")
	await click(scene,scene._new_founders)
	ck(scene.session.last_state.get("humans")==5 and scene.session.last_state.get("day")==0,"Actual physical New founders starts canonical five")
	ck(not hud.setup_group.visible and hud.view_group.visible and scene._new_founders.disabled,"Once active, hide locked seed/new and expose view tools")
	ck(hud.day_label.text.contains("Day 0") and hud.day_label.text.contains("5 humans") and hud.stock_label.text=="No selected camp","Real day/population, never fabricate camp")
	ck(hud._icons.size()>=8,"Original vector glyphs loaded once")
	for icon in hud._icons.values():
		var img:Image=icon.get_image();var opaque:=0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x,y).a>0.1:opaque+=1
		ck(opaque>0,"Actual glyph texture nonempty")
	var same_hash:String=scene.session.last_state.hash
	# Raw screen taps in the HUD must not be admitted as a camera gesture.
	var details_point:=Geometry.point(hud.details_button,hud.details_button.size*.5)
	physical_touch(details_point,true)
	ck(not scene._gestures.accepted.has(0),"Physical HUD touch does not hijack camera")
	physical_touch(details_point,false);await frames()
	if hud.details_dialog.visible:hud.close_details()
	await frames()
	scene.management_panel.close_drawer();await frames()
	var world_point:=Vector2(320,200)
	var camera_before:Vector3=scene._camera_focus
	physical_touch(world_point,true)
	var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=world_point+Vector2(40,12);drag.relative=Vector2(40,12)
	root.push_input(drag,false);physical_touch(drag.position,false);await frames()
	ck(scene._camera_focus!=camera_before and scene.session.last_state.hash==same_hash,"Exposed physical world pan still works")
	scene.focus_native_cell(Vector2i.ZERO);scene.management_panel.open_drawer();await frames()

	for screen in [Vector2i(640,320),Vector2i(720,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=screen;await frames(10)
		var actual_height:=hud.size.y*Geometry.window_from_local(hud).y.length()
		# Preserve the previous 185-logical-unit budget expressed in physical
		# pixels at the old 1.0 stretch factor, independent of canvas density.
		var previous_scale:=minf(float(screen.x)/960.0,float(screen.y)/600.0)
		ck(in_bounds(hud) and actual_height<=185.0*previous_scale+1.0,"Bounded native bands in physical screen "+str(screen))
		ck(not hud.get_global_rect().intersects(scene.management_panel.panel.get_global_rect()),"No drawer overlap "+str(screen))
		ck(actual_height<=float(screen.y)*0.34,"At least two-thirds height free after HUD "+str(screen))
		var touch_controls:Array[Control]=[scene._time_toggle,scene._advance,scene._time_speed,scene._inspect,scene._hud_map,scene._save,by_caption(scene,"Load"),by_caption(scene,"Overview"),by_caption(scene,"Menu"),hud.details_button]
		for c in touch_controls:
			var physical:=Geometry.window_from_local(c)
			ck(c.is_visible_in_tree() and in_bounds(c) and c.size.y*physical.y.length()>=47.5 and c.size.x*physical.x.length()>=47.5,"Visible physical touch target "+str(c.name)+" "+str(screen))
		print("NATIVE_HUD_PHYSICAL ",screen," height_px=",actual_height," logical=",hud.size)
		for i in touch_controls.size():
			for j in range(i+1,touch_controls.size()):
				ck(not touch_controls[i].get_global_rect().intersects(touch_controls[j].get_global_rect()),"Controls never overlap")
		await click(scene,hud.details_button)
		ck(hud.details_dialog.visible and hud.time_label.text.contains("Completed day 0") and hud.status_label.text==scene.last_status,"Actual Details reveals full old status information")
		ck(hud._stock_detail.text.contains("No selected native camp"),"No fake resource data inside details")
		ck(hud.details_close_button.is_visible_in_tree() and hud.details_close_button.size.y>=48,"Custom Details close is touch sized")
		if screen==Vector2i(640,320):
			var local:Vector2=hud.details_close_button.get_global_rect().get_center()
			var physical:Vector2=root.get_final_transform()*(Vector2(hud.details_dialog.position)+local)
			for pressed in [true,false]:
				var e:=InputEventMouseButton.new();e.position=physical;e.global_position=physical;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
				root.push_input(e,false)
				await frames(1)
			await frames()
			ck(not hud.details_dialog.visible,"Actual embedded popup Close details input")
			await click(scene,hud.details_button)
			ck(hud.details_dialog.visible,"Details reopens after close")

		scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		ck(not hud.details_dialog.visible and not scene._leave_dialog.visible,"Back closes details first")
		ck(scene.session.last_state.hash==same_hash,"Read-only UI leaves authoritative world unchanged")
	root.size=Vector2i(640,320);await frames(10)
	# Direct map/inspection buttons execute existing navigation only.
	await click(scene,scene._hud_map)
	ck(scene.regional_map.visible,"Actual fast-access Map opens native regional map")
	scene.regional_map.close_map();await frames()
	await click(scene,scene._inspect)
	ck(scene.inspect_close and is_equal_approx(scene._camera.size,8.0),"Actual Inspect opens existing close camera")
	await click(scene,by_caption(scene,"Overview"))
	ck(not scene.inspect_close and is_equal_approx(scene._camera.size,220.0),"Actual Overview returns to town camera")
	ck(scene.session.last_state.hash==same_hash,"Navigation cannot change native world")
	# Native day progression causes camp; no synthetic population or stock.
	for target in range(1,12):
		await click(scene,scene._advance);await wait_day(scene,target);await frames()
		ck(scene.session.last_state.day==target,"Actual +1 day physical input "+str(target))
		if not scene.selected_site_id.is_empty():break
	ck(not scene.selected_site_id.is_empty(),"Default seed actual voluntary camp appears")
	var selected:Dictionary=scene.settlements.get(scene.selected_site_id,{})
	if not selected.is_empty():
		ck(hud.stock_label.text.begins_with(str(selected.name)),"Actual camp identity on ribbon")
		for item in selected.resources.rows:
			if item.bank!="raw":continue
			var name:String=hud.SHORT_STOCK_NAMES[int(item.index)]
			ck(hud.stock_label.text.contains("%s %d"%[name,int(item.native_amount)]),"Exact native raw stock on ribbon "+name)
		var result:Dictionary=scene.advance_day(1)
		ck(result.ok and scene.pending_step,"Real partial native day")
		scene._pause_native_time(false) # explicit pause retains unfinished native work
		ck(hud.stock_label.text.contains("older view") and not hud.day_label.text.contains("view waiting") and hud.day_label.text.contains("pending"),"Pending day labels previous stock receipt, does not imply current amount")
		var pending_hash:String=scene.session.last_state.hash
		await click(scene,hud.details_button);ck(hud._stock_detail.text.contains("Older completed-day receipt"),"Details explicit stale stock provenance")
		scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		ck(scene.session.last_state.hash==pending_hash,"Details on partial day no state changes")
		await click(scene,scene._advance)
		await wait_day(scene,int(result.day)+1)
		ck(not scene.pending_step and not hud.stock_label.text.contains("older view"),"Finish day refreshes native receipt")
	# Existing actual save and restore buttons remain physically usable.
	var path:=ProjectSettings.globalize_path("user://native_canonical")
	clean_directory(path)
	var saved_hash:String=scene.session.last_state.hash
	await click(scene,scene._save)
	ck(scene.last_status.begins_with("Saved completed day"),"Actual Save reports checkpoint")
	var saved_day:int=scene.session.last_state.day
	await click(scene,scene._advance);await wait_day(scene,saved_day+1);await frames()
	ck(scene.session.last_state.day==saved_day+1,"Actual post-save native day")
	await click(scene,by_caption(scene,"Load"));await frames(10)
	ck(scene.session.last_state.hash==saved_hash and scene.session.last_state.day==saved_day,"Actual Load exact checkpoint")
	await click(scene,by_caption(scene,"Menu"))
	ck(scene._leave_dialog.visible and not scene.time_controller.is_advancing(),"Actual Menu opens existing save-or-leave confirmation")
	scene._leave_dialog.hide();clean_directory(path)
	print("NATIVE_CITY_HUD checks=",checks," failures=",failures," final_day=",scene.session.last_state.day)
	scene.queue_free();await frames();quit(1 if failures else 0)
