extends SceneTree
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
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
		if c is Button and (c.text==caption or c.get_meta("world_action","")==caption):return c
	return null
func physical_click(c:Control)->void:
	var pt:=Geometry.point(c,c.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	await frames()
func popup_click(c:Control)->void:
	# Root-canvas modal shares the actual stretched viewport hit path.
	await physical_click(c)
func wait_until(condition:Callable,ms:int=15000)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<deadline:
		if bool(condition.call()):return true
		await create_timer(.04).timeout
	return false
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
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
	var buttons=["Planet map","Build & craft","World guide","Gather nearby","Cultivate","Status","Menu","Advance","World"]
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
		ck(not scene.label.visible and not scene.life_label.visible and not scene.workshop_status.visible,"Verbose diagnostics moved into Status, not exposed over game")
		var hud_rects:Array[Rect2]=[]
		for label in [scene.hud_layout._brand,scene.hud_layout._compact_clock,scene.hud_layout._context,scene.hud_layout._event]:
			if not label.visible:continue
			var r:Rect2=label.get_global_rect()
			ck(in_bounds(r,bounds),"compact actual label remains bounded")
			for b in rects:ck(not r.intersects(b),"compact label not over action button "+str(screen))
			for old in hud_rects:ck(not r.intersects(old),"compact labels separate")
			hud_rects.append(r)
		ck(in_bounds(scene.hud_layout._stock_row.get_global_rect(),bounds),"six inventory chips inside viewport")
		for id in scene.hud_layout.STOCK_KEYS:
			ck(scene.hud_layout._stock_names[id].text==scene.hud_layout.STOCK_KEYS[id] and scene.hud_layout._stock_cells[id].text==str(scene.workshop.production.available(id)),"Exact displayed stock "+id)
		var clock:HBoxContainer=scene.clock_picker.get_parent()
		ck(in_bounds(clock.get_global_rect(),bounds),"clock anchored within viewport")
		for b in [scene.clock_picker,scene.hud_layout._pause_button]:
			ck(b.visible and b.size.y>=48,"Real speed/pause control reachable")
			for r in rects:ck(not r.intersects(b.get_global_rect()),"Time controls never overlap direct buttons")
		var advance:Button=world_button(scene.ui_root,"Advance")
		await click(advance)
		ck(scene.hud_layout._calendar.visible,"Actual grouped calendar modal reachable")
		ck(scene.hud_layout._calendar_buttons.size()==3,"All existing advance controls retained")
		for b in scene.hud_layout._calendar_buttons:ck(b.is_visible_in_tree() and b.size.y>=48,"Actual calendar action reachable "+b.text)
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		ck(not scene.hud_layout._calendar.visible,"Android Back closes calendar modal")
		var world_actions:Button=world_button(scene.ui_root,"World")
		await click(world_actions)
		ck(scene.hud_layout._world_dialog.visible,"Actual grouped World actions reachable")
		for b in scene.hud_layout._world_buttons:
			if b.text=="New planet":ck(not b.visible,"Menu-managed New planet remains hidden")
			else:ck(b.is_visible_in_tree() and b.size.y>=48,"Existing real action reachable "+b.text)
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		ck(not scene.hud_layout._world_dialog.visible,"Android Back closes World modal first")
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
	# Verify actual physical stretched input at the target Android screenshots,
	# not merely logical coordinate geometry. No direct pressed emissions.
	root.content_scale_size=Vector2i(960,600)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_factor=float(ProjectSettings.get_setting("display/window/stretch/scale"))
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(10)
		var controls:Array=[scene.workshop_button,scene.clock_picker,scene.hud_layout._pause_button,scene.hud_layout._map_button,scene.hud_layout._status_button,scene.hud_layout._advance_button,scene.hud_layout._world_button,scene.menu_button,world_button(scene.ui_root,"Gather nearby"),world_button(scene.ui_root,"World guide"),world_button(scene.ui_root,"Cultivate")]
		for button in controls:
			var physical:=Geometry.screen_from_local(button)
			var pt:=Geometry.point(button,button.size*.5)
			ck(Rect2(Vector2.ZERO,Vector2(screen)).has_point(pt),"Actual physical target inside "+str(screen))
			ck(button.size.y*physical.y.length()>=47.5 and button.size.x*physical.x.length()>=47.5,"At least 48px physical touch target "+str(screen)+" "+button.name)
		var stock_rect:Rect2=scene.hud_layout._stock_row.get_global_rect()
		for label in [scene.hud_layout._brand,scene.hud_layout._compact_clock,scene.hud_layout._context,scene.hud_layout._event]:
			if label.visible:ck(not stock_rect.intersects(label.get_global_rect()),"Live stock chips never cover contextual labels")
		for control in controls:ck(not stock_rect.intersects(control.get_global_rect()),"Live stock chips never cover physical touch targets")
		if screen.x>=1400:
			ck(is_equal_approx(stock_rect.position.y,scene.hud_layout._map_button.position.y),"Ultrawide stock is inline in one compact header row")
			for name_label in scene.hud_layout._stock_names.values():
				var font:Font=name_label.get_theme_font("font")
				ck(font.get_string_size(name_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,name_label.get_theme_font_size("font_size")).x<=name_label.size.x+1.0,"Full actual stock name fits ultrawide chip "+name_label.text)
		else:ck(stock_rect.position.y>scene.hud_layout._map_button.position.y,"Small-screen stock stays readable in its own row")
		await physical_click(scene.workshop_button)
		ck(scene.construction_panel.visible,"Actual stretched Build hit")
		await physical_click(scene.workshop_button)
		ck(not scene.construction_panel.visible,"Actual stretched Build closes")
		await physical_click(scene.hud_layout._map_button)
		ck(scene.map_open and scene.atlas_panel.visible,"Actual stretched Map hit")
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		await physical_click(world_button(scene.ui_root,"World guide"))
		ck(scene.recipe_book.visible,"Actual stretched Guide hit")
		scene.recipe_book.hide();await frames()
		await physical_click(world_button(scene.ui_root,"Cultivate"))
		ck(scene.cultivation_panel.visible,"Actual stretched Cultivate hit")
		scene.cultivation_panel.hide();await frames()
		await physical_click(scene.hud_layout._pause_button)
		ck(scene.living.game_speed>0,"Actual stretched Resume changes real owner clock")
		await physical_click(scene.hud_layout._pause_button)
		ck(scene.living.game_speed==0,"Actual stretched Pause changes real owner clock")
		await physical_click(scene.hud_layout._status_button)
		ck(scene.hud_layout._details.visible,"Actual stretched Status hit")
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		await physical_click(scene.menu_button)
		ck(scene.leave_dialog.visible,"Actual stretched Menu opens existing leave confirmation")
		scene.leave_dialog.hide();await frames()
		print("WORLD_HUD_TARGET ",screen," ",JSON.stringify(Geometry.diagnostic(scene.ui_root)))
	# Explicit real GUI actions through grouped windows. Isolated QA user://
	# paths only; no remote user saves are accessed.
	var settled:bool=await wait_until(func():return scene.living.focus_job==null and scene.living._at_boundary() and scene.workshop.synchronized(scene._current_game_day()))
	ck(settled,"Actual paused owner boundary")
	await physical_click(world_button(scene.ui_root,"Gather nearby"))
	ck(await wait_until(func():return scene.gather_panel.visible),"Actual Gather opens real nearby source panel")
	scene.gather_panel.hide();await frames()
	var saved:Dictionary={"signal":false}
	scene.world_saved.connect(func(_seed,_day):saved.signal=true)
	await physical_click(scene.hud_layout._world_button)
	ck(scene.hud_layout._world_dialog.visible,"Physical World drawer")
	ck(scene.hud_layout._world_buttons[0].is_visible_in_tree(),"Visible real Save action")
	await popup_click(scene.hud_layout._world_buttons[0])
	ck(await wait_until(func():return saved.signal),"Actual touch Save action produces world-saved receipt")
	var prior_id:int=scene.living.ecology.get_instance_id()
	var prior_day:int=scene._current_game_day()
	var prior_stock:int=scene.workshop.production.available("maple_log")
	await physical_click(scene.hud_layout._world_button)
	ck(scene.hud_layout._world_dialog.visible and scene.hud_layout._world_buttons[1].is_visible_in_tree(),"Visible real Load action")
	await popup_click(scene.hud_layout._world_buttons[1])
	ck(await wait_until(func():return scene.living.ecology.get_instance_id()!=prior_id and scene.living.ready_for_life and scene.living.focus_job==null),"Actual Load restores owner from saved world")
	ck(scene._current_game_day()==prior_day and scene.workshop.production.available("maple_log")==prior_stock,"Real save/restore preserves day and stock")
	ck(await wait_until(func():return scene.chunks.size()==25 and scene.workshop.gathering!=null,30000),"Actual local source stream ready after restore")
	await physical_click(scene.hud_layout._world_button)
	ck(scene.hud_layout._world_dialog.visible and scene.hud_layout._world_buttons[2].is_visible_in_tree(),"Visible real Cut action")
	await popup_click(scene.hud_layout._world_buttons[2])
	ck(await wait_until(func():return scene.workshop.production.available("maple_log")==prior_stock+240),"Actual grouped Cut tree action commits 240 logs")
	await create_timer(.35).timeout
	ck(scene.hud_layout._stock_cells["maple_log"].text==str(prior_stock+240),"Exact live inventory chip updates from committed owner")
	var before_day:int=scene._current_game_day()
	await physical_click(scene.hud_layout._advance_button)
	ck(scene.hud_layout._calendar.visible and scene.hud_layout._calendar_buttons[0].is_visible_in_tree(),"Visible real +30 days action")
	await popup_click(scene.hud_layout._calendar_buttons[0])
	ck(scene.living.calendar_target==before_day+30 or scene._current_game_day()>=before_day+30,"Actual grouped +30 days requests real simulated calendar duration")
	print("WORLD HUD LAYOUT checks=",checks," failures=",failures," sizes=",JSON.stringify(report))
	scene.queue_free();await frames();quit(1 if failures else 0)
