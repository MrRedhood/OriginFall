extends "res://game/tests/verify_construction.gd"
## Actual authority, exact existing cards and physical clicks: presentation
## must never substitute a raw historical exterior note for a live effect.
const Session=preload("res://game/scripts/independent_session.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const HOUSE:="BLD-000046"
const STORE:="BLD-000028"
const ICE:="BLD-000029"
func frames()->void:
	for i in 6:await process_frame
func click(control:Control)->void:
	var pos:=Geo.point(control,control.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	await frames()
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
func find(view:Control,id:String,tap:bool=true)->void:
	view.search.text=id
	view._populate()
	await frames()
	check(view.matches.size()==1 and str(view.selection.get("id",""))==id,"Exact card filter "+id)
	if tap and view._active_tiles.has(0):await click(view._active_tiles[0])
	check(str(view.selection.get("id",""))==id,"Physical card selection "+id)
	var actual:=view.hero.texture as AtlasTexture
	var expected:=Art.exterior(Exteriors.cell(id)) as AtlasTexture
	if Art.legacy_gallery_available():
		check(actual!=null and expected!=null and actual.region==expected.region and actual.atlas.resource_path==expected.atlas.resource_path,"Exact authored artwork "+id)
func run()->void:
	var w:=Virtual.new();check(w.configure_virtual(20261230),"Actual seeded virtual world")
	var s:=Session.new(true);check(s.configure(w),"Actual current V2 construction and stock authority")
	if not s.ready:quit(1);return
	var parent:=Control.new();root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelScript.new();parent.add_child(panel)
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":[],"era":"Stone Age","research_enabled":true,"research_gates":{HOUSE:"family_1_food",STORE:"family_3_food"},"camp":true}
	check(panel.bind(s.construction,s.production,func():return ctx),"Real context-backed panel")
	var view:=Menu.new();view.configure(parent,panel);panel.catalog=view
	var before:Dictionary=s.construction.snapshot();var inventory:Dictionary=s.production.snapshot()
	for size in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=size
		ctx.era="Stone Age";ctx.techs=[];ctx.research_gates={HOUSE:"family_1_food",STORE:"family_3_food"}
		view.group="All";view.search.text="";view.all_plans.set_pressed_no_signal(false);view.open();await frames()
		check(not view.matches.any(func(d):return d.id in [HOUSE,STORE,ICE]),"Default menu hides locked and reference cards")
		await click(view.all_plans)
		check(view.all_plans.button_pressed,"Physical All plans toggle")
		await click(view.tabs[view.GROUPS.find("Homes")])
		check(view.group=="Homes","Physical Homes category filter")
		await find(view,HOUSE)
		var info:String=view.info.text
		check(view.preview.disabled and view.preview.text=="Locked" and info.contains("Research Neolithic Food"),"Locked owner-backed card cannot construct")
		check(info.find("Locked ·")>=0 and info.find("Locked ·")<info.find("Materials ·"),"Lock reason precedes material list")
		check(info.contains("Housing capacity · 5 residents") and info.contains("No automatic farming") and not info.contains("No production or service effects"),"Exact effective shelter and honest scope")
		check(info.contains("Cobble") and info.contains("78 crew-hours"),"Original material and labor quote")
		await click(view.tabs[view.GROUPS.find("Stores")])
		await find(view,STORE)
		info=view.info.text
		check(view.preview.disabled and view.preview.text=="Locked" and info.contains("250 units") and info.contains("refrigeration") and not info.contains("No production or service effects"),"Exact locked preserved-food custody, no false refrigeration")
		await click(view.tabs[view.GROUPS.find("All")])
		await find(view,ICE)
		info=view.info.text
		check(view.preview.disabled and view.preview.text=="View only" and info.contains("Reference only") and info.find("Reference only")<info.find("Materials ·"),"Reference card explicitly not functional before budget")
		view._preview()
		check(view.visible and s.construction.snapshot()==before and s.production.snapshot()==inventory,"Locked/reference preview cannot mutate authority")
		ctx.era="Bronze Age";ctx.techs=["research.family_1_food","research.family_3_food"];ctx.research_gates={}
		view._refresh_access(true)
		view.search.text="";view._populate();await frames()
		await click(view.all_plans)
		check(not view.all_plans.button_pressed and view.matches.any(func(d):return d.id==HOUSE) and view.matches.any(func(d):return d.id==STORE) and not view.matches.any(func(d):return d.id==ICE),"Actual gate context admits only operational cards")
		await click(view.tabs[view.GROUPS.find("Homes")])
		await find(view,HOUSE,false)
		check(not view.preview.disabled and view.preview.text=="Preview site","Eligible farmhouse can preview")
		var bounds:=Rect2(Vector2.ZERO,Vector2(size)).grow(1)
		for b in [view.all_plans,view.tabs[view.GROUPS.find("Homes")],view.preview,view.close_button]:
			var r:=screen_rect(b)
			check(bounds.encloses(r) and r.size.x>=47.5 and r.size.y>=47.5,"Physical 48px target in bounds "+str(size)+"/"+b.text+" "+str(r))
		check(bounds.encloses(screen_rect(view.frame)) and bounds.encloses(screen_rect(view.info)) and screen_rect(view.info).size.y>=48,"Readable details and complete frame in physical bounds "+str(size))
		check((not view.hero.visible and screen_rect(view.info).size.y>=150) if size.y==320 else view.hero.visible,"Short screen prioritizes readable detail; wide screen retains expanded artwork")
		print("BUILD_CARD_TRUTH_LAYOUT ",size," frame=",screen_rect(view.frame)," details=",screen_rect(view.info)," preview=",screen_rect(view.preview))
		# Search/category selection is not a permission to place. The actual
		# deliberate card tap directly enters movable review in one gesture.
		check(view.visible and s.construction.snapshot()==before and s.production.snapshot()==inventory,"Automatic category selection leaves browser open and state unchanged")
		if size.x==640:await tap(view._active_tiles[0])
		else:await click(view._active_tiles[0])
		check(not view.visible and panel._review_mode and panel._current_def==HOUSE and panel._review_card.current.definition_id==HOUSE and panel._review_card.plan_button.text=="Build","One physical unlocked-card tap enters exact direct Build preview")
		check(s.construction.snapshot()==before and s.production.snapshot()==inventory,"Direct preview never places or spends before Build")
		view.open();await frames()
		await click(view.close_button)
		check(not view.visible and view.grid.get_child_count()==0,"Physical close releases cards")
		panel.show()
	check(s.construction.snapshot()==before and s.production.snapshot()==inventory,"All card browsing leaves actual construction and stock unchanged")
	parent.queue_free();await frames()
	print("BUILD_CARD_TRUTH_QA checks=",tested," failures=",failed);quit(int(failed>0))
