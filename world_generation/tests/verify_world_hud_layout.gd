extends SceneTree
var checks:=0
var failures:=0
var report:Array=[]
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=5)->void:
	for i in n:await process_frame
func in_bounds(r:Rect2,b:Rect2)->bool:
	return r.position.x>=b.position.x-1 and r.position.y>=b.position.y-1 and r.end.x<=b.end.x+1 and r.end.y<=b.end.y+1
func touch(pos:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new();e.index=0;e.position=pos;e.pressed=pressed;e.device=0;Input.parse_input_event(e)
func mouse(pos:Vector2,pressed:bool)->void:
	var e:=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.pressed=pressed;e.button_index=MOUSE_BUTTON_LEFT;Input.parse_input_event(e)
func click(button:Control)->void:
	var p:=button.get_global_rect().get_center()
	touch(p,true);touch(p,false)
	# Actual test uses same trusted Godot emulated mouse path as desktop
	# headless fixtures where native touch->mouse varies by display backend.
	mouse(p,true);mouse(p,false)
	await frames()
func world_button(root_ui:Control,caption:String)->Button:
	for c in root_ui.get_children():
		if c is Button and c.text==caption:return c
	return null
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(960,600)
	await frames()
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(20261227,false)
	root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+90000
	while (scene.workshop==null or not scene.workshop.ready or scene.living==null or not scene.living.ready_for_life) and Time.get_ticks_msec()<deadline:
		await create_timer(.05).timeout
	ck(scene.workshop!=null and scene.workshop.ready,"actual world owner ready")
	if scene.workshop==null:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	await frames()
	var buttons=["Planet map","+91 days","Cut tree","Save world","Load world","+30 days","+1 year","Build & craft","World guide","Gather nearby","Status","Menu"]
	for screen in [Vector2i(960,600),Vector2i(1280,720),Vector2i(800,500),Vector2i(720,480)]:
		root.size=screen
		await frames()
		# Extremely long actual-shaped strings, including full signed 64-bit seed.
		scene.label.text="ORIGINFALL  •  10,000,000,000,000 km²  •  seed -9223372036854775808\nVery long volcanic coastal region and ancient mineral lake geographical profile | winter | -35.7°C | seasonally waterlogged saline soil | chunks 25/25"
		scene.living.message="Long status: recovering previous verified generation while checking material reservations and environmental conditions"
		scene.workshop_status.text="Manual workshop • Day 9999999 • 99999 buildings and very long operational status"
		await frames()
		var bounds:=Rect2(Vector2.ZERO,scene.ui_root.size)
		ck(scene.ui_root.size.is_equal_approx(Vector2(screen)),"actual logical size not merely physical window "+str(screen))
		var rects:Array[Rect2]=[]
		for text in buttons:
			var b:=world_button(scene.ui_root,text)
			ck(b!=null and b.visible and in_bounds(b.get_global_rect(),bounds),"visible "+text+" control inside "+str(screen))
			if b==null:continue
			ck(b.size.y>=42,"touch target height "+text)
			var rect:=b.get_global_rect()
			for previous in rects:ck(not rect.intersects(previous),"buttons never overlap "+text+" "+str(screen))
			rects.append(rect)
		var hud_rects:Array[Rect2]=[scene.label.get_global_rect(),scene.life_label.get_global_rect(),scene.workshop_status.get_global_rect()]
		for label in [scene.label,scene.life_label,scene.workshop_status]:
			ck(label.get_visible_line_count()<=2,"actual label line budget")
		for r in hud_rects:
			ck(in_bounds(r,bounds),"long status bounded "+str(screen)+" "+str(r))
			for b in rects:ck(not r.intersects(b),"status not over action button "+str(screen)+" "+str(r)+" vs "+str(b))
		ck(not hud_rects[0].intersects(hud_rects[1]) and not hud_rects[1].intersects(hud_rects[2]),"status blocks separate")
		var clock:HBoxContainer=scene.clock_picker.get_parent()
		ck(in_bounds(clock.get_global_rect(),bounds),"clock anchored within viewport")
		# Real GUI input to construction toggle; card must receive subsequent
		# input in front of lower sibling HUD where compact layout overlaps.
		var b:Button=scene.workshop_button
		var prior:bool=scene.construction_panel.visible
		var pos:Vector2=b.get_global_rect().get_center()
		touch(pos,true);ck(not scene._camera_gestures.accepted.has(0),"HUD does not become camera gesture")
		touch(pos,false)
		if scene.construction_panel.visible==prior:mouse(pos,true);mouse(pos,false)
		await frames()
		ck(scene.construction_panel.visible!=prior,"actual input opens construction at "+str(screen))
		if not scene.construction_panel.visible:scene._toggle_workshop()
		await frames()
		var card:Rect2=scene.construction_panel.get_global_rect()
		ck(in_bounds(card,bounds),"actual construction card fits "+str(screen)+" "+str(card))
		ck(scene.construction_panel.get_index()>scene.label.get_index() and scene.construction_panel.get_index()>scene.workshop_status.get_index(),"card on front of HUD siblings")
		ck(not card.has_point(b.get_global_rect().get_center()),"toggle remains accessible when construction open")
		var target0:Vector3=scene.target
		var inside:=card.get_center()
		touch(inside,true);ck(not scene._camera_gestures.accepted.has(0),"actual card consumes GUI input")
		touch(inside,false);ck(scene.target==target0,"card touch preserves camera")
		scene._toggle_workshop()
		await frames()
		scene.label.text="ORIGINFALL • 10,000,000,000,000 km² • seed -9223372036854775808"
		var status:Button=world_button(scene.ui_root,"Status")
		var sp:=status.get_global_rect().get_center()
		touch(sp,true);touch(sp,false)
		if not scene.hud_layout._details.visible:mouse(sp,true);mouse(sp,false)
		await frames()
		ck(scene.hud_layout._details.visible,"full status dialog accessible with touch/mouse input")
		ck(scene.hud_layout._detail_text.text.contains("-9223372036854775808"),"full seed retained in readable status dialog")
		ck(scene.hud_layout._detail_text.size.x>200 and scene.hud_layout._detail_text.size.y>100,"actual full status body receives readable layout")
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		ck(not scene.hud_layout._details.visible and not scene.leave_dialog.visible,"Android Back closes status first")
		await frames()
		# Real map/atlas layout from its existing toggle action, plus actual card.
		scene._toggle_map()
		await frames()
		ck(scene.map_open and scene.map.visible and scene.atlas_panel.visible,"real map and atlas open")
		ck(in_bounds(scene.map.get_global_rect(),bounds) and in_bounds(scene.atlas_panel.get_global_rect(),bounds),"map and card in bounds")
		ck(not scene.map.get_global_rect().intersects(scene.atlas_panel.get_global_rect()),"map and atlas card not overlapping")
		scene._toggle_map()
		await frames()
		scene._toggle_recipe_book()
		await frames()
		ck(scene.recipe_book.visible and in_bounds(scene.recipe_book.get_global_rect(),bounds),"actual guide card fits")
		scene.recipe_book.hide()
		scene.gather_panel.show_sources([],scene.profile_catalog)
		await frames()
		ck(in_bounds(scene.gather_panel.get_global_rect(),bounds),"actual gather card fits")
		scene.gather_panel.hide()
		scene.profile_panel.open_profile({"asset_id":"BLD-000001","name":"Long actual-shaped title for the nearby building selected on a narrow landscape viewport","description":"Actual exterior inspection content"})
		await frames()
		ck(in_bounds(scene.profile_panel.get_global_rect(),bounds),"actual profile card fits")
		scene.profile_panel.close_profile()
		await frames()
		report.append({"size":[screen.x,screen.y],"hud_bottom":scene.hud_layout.hud_bottom,"construction":[card.position.x,card.position.y,card.size.x,card.size.y],"clock":[clock.position.x,clock.position.y,clock.size.x,clock.size.y]})
	print("WORLD HUD LAYOUT checks=",checks," failures=",failures," sizes=",JSON.stringify(report))
	scene.queue_free();await frames();quit(1 if failures else 0)
