extends "res://game/tests/verify_construction.gd"
## Actual construction authority and physical compact controls; browse/move
## never grants stock or a placed project.
const Session=preload("res://game/scripts/independent_session.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const HOUSE:="BLD-000046"
const ICE:="BLD-000029"
func frames()->void:
	for i in 8:await process_frame
func tap(control:Control)->void:
	var pos:=Geo.point(control,control.size*.5)
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.position=pos;e.index=0;e.pressed=down
		root.push_input(e,false)
		await process_frame
	await frames()
func screen_rect(control:Control)->Rect2:
	return Rect2(Geo.point(control,Vector2.ZERO),Geo.point(control,control.size)-Geo.point(control,Vector2.ZERO))
func run()->void:
	var w:=Virtual.new();check(w.configure_virtual(20261230),"Actual seeded virtual world")
	var s:=Session.new(true);check(s.configure(w),"Actual current construction and stock authority")
	if not s.ready:quit(1);return
	var parent:=Control.new();root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelScript.new();parent.add_child(panel)
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":["research.family_1_food"],"era":"Bronze Age","research_enabled":true,"research_gates":{},"camp":true}
	check(panel.bind(s.construction,s.production,func():return ctx),"Real context-backed panel")
	panel.enable_city_style()
	var view:=Menu.new();view.configure(parent,panel);panel.catalog=view
	view.enable_city_dock(func():
		return Vector4(parent.size.x*.14,parent.size.y*.15,parent.size.x*.985,parent.size.y*.81))
	panel.configure_floating_placement(parent,func():
		return Rect2(Vector2(parent.size.x*.14,parent.size.y*.18),Vector2(parent.size.x*.54,parent.size.y*.62)))
	var before:Dictionary=s.construction.snapshot();var inventory:Dictionary=s.production.snapshot()
	for resolution in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=resolution
		await frames()
		var scale:=Geo.screen_from_local(parent).y.length()
		panel.position=parent.size*Vector2(.69,.16);panel.size=parent.size*Vector2(.30,.64)
		panel.set_mobile_touch_style(48.0/scale,roundi(14.0/scale))
		panel.show()
		view.group="All";view.search.text="";view.all_plans.set_pressed_no_signal(false);view.open();await frames()
		var bounds:=Rect2(Vector2.ZERO,Vector2(resolution)).grow(1)
		check(view.rows==1 and view.color==Color.TRANSPARENT and not panel._content.visible,"Nonmodal horizontal city cards; backing inspector hidden")
		check(not view._has_point(view.size*Vector2(.32,.22)),"Live map hit-test passes through above cards")
		check(bounds.encloses(screen_rect(view.frame)) and bounds.encloses(screen_rect(view.detail_shell)) and not screen_rect(view.frame).intersects(screen_rect(view.detail_shell)),"Strip and details in physical bounds without collision")
		for b in [view.all_plans,view.close_button,view.preview]:
			var r:=screen_rect(b)
			check(bounds.encloses(r) and r.size.x>=47.5 and r.size.y>=47.5,"Physical 48px browser control "+b.text+" "+str(r))
		await tap(view.all_plans)
		check(view.all_plans.button_pressed,"Actual all plans toggle")
		view.search.text=ICE;view._populate();await frames()
		check(view.preview.disabled and view.preview.text=="View only","Reference design cannot be placed")
		view.search.text=HOUSE;view._populate();await frames()
		check(view.matches.size()==1 and not view.preview.disabled,"Exact gated live farmhouse card")
		if view._active_tiles.has(0):await tap(view._active_tiles[0])
		check(not view.visible and panel._content.visible and panel._review_mode and panel._current_def==HOUSE,"Physical direct tap restores real inspection and enters reviewed placement")
		for b in [panel._review_card.cancel_button,panel._review_card.rotate_button,panel._review_card.plan_button]:
			var r:=screen_rect(b)
			check(b.is_visible_in_tree() and bounds.encloses(r) and r.size.x>=47.5 and r.size.y>=47.5,"Physical placement control "+b.text+" "+str(r))
			var pair:Dictionary=panel._review_card._floating_visuals[b]
			check(r.encloses(screen_rect(pair.symbol)) and r.encloses(screen_rect(pair.caption)) and not screen_rect(pair.symbol).intersects(screen_rect(pair.caption)),"Original symbol and readable accessible caption separate and fully contained")
			check(pair.caption.text==b.text and pair.caption.get_theme_font_size("font_size")*scale>=11.9 and pair.symbol.mouse_filter==Control.MOUSE_FILTER_IGNORE and pair.caption.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Native tap remains unobstructed and exact caption is readable")

		var orientation:int=panel._orientation_deg
		await tap(panel._review_card.rotate_button)
		check(panel._orientation_deg==(orientation+90)%360,"Physical rotate updates real quote")
		await tap(panel._review_card.cancel_button)
		check(panel._preview_cancelled and panel._review_card._floating_visuals[panel._review_card.cancel_button].caption.text=="Resume","Cancelled preview changes the visible and accessible action to Resume")
		await tap(panel._review_card.cancel_button)
		check(not panel._preview_cancelled,"Real Resume button restores the reviewed preview")
		check(s.construction.snapshot()==before and s.production.snapshot()==inventory,"Browsing and rotation conserve owner sites and inventory")
		panel.hide();await frames()
		check(not panel._review_card.actions.visible,"Closing inspector hides detached action row")
	parent.queue_free();await frames()
	print("CITY_BUILD_STRIP_QA checks=",tested," failures=",failed);quit(int(failed>0))
