extends "res://game/tests/verify_construction.gd"
const Session=preload("res://game/scripts/independent_session.gd")
const CatalogView=preload("res://game/ui/build_catalog.gd")
const Footprint=preload("res://game/scripts/site_footprint_preview.gd")
const Art=preload("res://game/ui/colony_art.gd")
const RuntimeProbe=preload("res://game/scripts/preview_runtime_probe.gd")
class Ground extends FixtureWorld:
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:
		return [lat+north/radius,lon+east/radius]
func frames()->void:
	for i in 6:await process_frame
func run()->void:
	var w:=Ground.new()
	var s:=Session.new()
	check(s.configure(w),"Actual expanded owner")
	if not s.ready:quit(1);return
	var panel:=PanelScript.new()
	var parent:=Control.new()
	root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)
	var view:=CatalogView.new()
	view.configure(parent,panel);panel.catalog=view
	var presenter:=PresenterScript.new();root.add_child(presenter)
	var footprint:=Footprint.new();root.add_child(footprint);footprint.presenter=presenter
	check(presenter.bind(w,s.construction),"Verified exterior source")
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":["stone_tools"],"era":"Stone Age"}
	panel.site_preview_changed.connect(func(q):
		if q.is_empty():footprint.clear()
		else:footprint.show_quote(w,q,0))
	check(panel.bind(s.construction,s.production,func():return ctx),"Workshop binding")
	var before:Dictionary=s.construction.snapshot()
	view.open()
	check(view.entries.size()==118 and s.construction.definitions().size()==118,"118 blueprints, including three civic sites")
	check(view.columns>10 and view.locked.has("BLD-000038"),"Horizontal catalog and Stone Age road lock")
	var seen_locked:=false
	for d in view.entries:
		if view.locked.has(d.id) or d.survey_only:seen_locked=true
		elif seen_locked:check(false,"Unlocked entries precede locked entries")
	for d in view.entries:check(Art.picture(d.id)!=null,d.name)
	await frames()
	var unique:Dictionary={}
	for item in view.matches:unique[item.id]=Art.category(item)
	# Both staged content tiers now explicitly admit the bounded legacy
	# thumbnail atlas for V2 construction-card fallback. The legacy-owner
	# fixture can inspect its reference gallery; the actual V2 starter menu
	# remains compact and gallery-free (tested separately below).
	check(Art.legacy_gallery_available() and Art.SHEET_COUNT==32,"Exact 32-page staged atlas and index admitted for previews")
	var expected_cards:=2162
	check(view.matches.size()==expected_cards and unique.size()==expected_cards and view.exteriors.size()==2044,"Legacy owner exposes exact reference gallery and blueprints")
	check(view.matches[117].id==view.entries[117].id and view.matches[118].has("cell"),"All live blueprints precede gallery-only art")
	for page in Art.SHEET_COUNT:
		var image:=Art.exterior(page*64) as AtlasTexture
		check(image!=null and image.atlas.get_size()==Vector2(1024,1024),"Exterior page "+str(page))
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
		for d in view.entries:check(Art.v1_picture(d.id)!=null,"Legacy gameplay card retained "+d.id)
	view.scroll.scroll_horizontal=int(view.scroll.get_h_scroll_bar().max_value)
	await frames()
	check(view._active_tiles.has(expected_cards-1) and view.grid.get_child_count()<48 and not view._active_tiles.has(0),"Swipe window reaches last card with bounded controls")
	if view._active_tiles.has(expected_cards-1):
		view._active_tiles[expected_cards-1].pressed.emit()
		check(view.selection.id==view.matches.back().id and view.preview.disabled,"Final gallery card cannot plan a site")
	view.search.text="BLD-000006";view._populate()
	await frames()
	check(view.matches.size()==1 and view.selection.name=="Pit House" and view.preview.text=="View only" and view.hero.texture is AtlasTexture,"Find and inspect original Pit House exterior")
	view._preview()
	check(view.visible and s.construction.snapshot()==before and not footprint.marker.visible,"Gallery selection never issues a construction command")
	view.search.clear();view._populate()
	for screen in [Vector2i(640,320),Vector2i(960,540),Vector2i(1600,720)]:
		root.size=screen;await frames()
		var bounds:=Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(2)
		print("LAYOUT ",screen," frame=",view.frame.get_global_rect()," grid=",view.scroll.size," info=",view.info.size)
		check(bounds.encloses(view.frame.get_global_rect()) and bounds.encloses(view.preview.get_global_rect()),"Frame and preview in bounds")
		check(view.scroll.size.y>=105 and view.info.size.y>45,"Grid and details usable")
	var reached:Dictionary={}
	for tab in view.tabs:
		tab.pressed.emit()
		check(view.grid.get_child_count()>0,"Category "+tab.tooltip_text)
		if tab.tooltip_text=="All":continue
		for item in view.matches:reached[item.id]=tab.tooltip_text
	check(reached==unique,"Every card can be reached via its category")
	# Promoted auxiliary storage variants retain the immutable authored
	# reference gallery in legacy sessions but must use the same category
	# for filtering, displayed description and search in both owners.
	for id in ["BLD-000058","BLD-000732","BLD-000781","BLD-001829"]:
		check(reached.get(id)=="Stores" and unique.get(id)=="Stores","Exact legacy auxiliary-store card reachable in Stores: "+id)
	view._filter("Stores");view.search.text="BLD-001829";view._populate()
	check(view.matches.size()==1 and view.selection.id=="BLD-001829" and view.info.text.contains("Stores"),"Legacy reference details use matching category")
	view.search.clear();view._populate()
	var category_examples:=[["BLD-000001","Homes"],["BLD-000021","Stores"],["BLD-000132","Craft"],["BLD-910003","Services"],["BLD-910001","Research"],["BLD-000661","Water"],["BLD-000038","Roads"]]
	category_examples.append_array([["BLD-000136","Craft"],["BLD-000079","Stores"],["BLD-005891","Food"],["PBL-000106","Services"],["PBL-000187","Homes"],["PBL-000054","Research"]])
	for pair in category_examples:
		check(reached.get(pair[0])==pair[1],"Category by function "+pair[0]+" in "+pair[1])
	var water_owner=preload("res://game/scripts/city_raw_water_tanks.gd")
	var water_service=preload("res://game/scripts/local_water_service.gd")
	for id in [water_service.BASIN_TYPE]:
		view._filter("All");view.search.text=str(s.construction.definition(id).name);view._populate()
		var index:int=view.matches.map(func(d):return d.id).find(id)
		check(index>=0,"Actual raw-water construction card "+str(id))
		if index>=0:
			view._select(index)
			check(view.info.text.contains("%.0f m"%water_owner.manual_reach(id)) and view.info.text.contains("Manual raw-water reach") and view.info.text.contains("planned only") and view.info.text.contains("Not potable water"),"Actual owner-defined manual reach and honest build card "+str(id))
	var receiver=preload("res://game/scripts/city_manual_raw_receivers.gd")
	check(receiver.has("BLD-000654") and receiver.capacity("BLD-000654")==64 and receiver.gate("BLD-000654")=="family_1_water" and water_owner.manual_reach("BLD-000654")==160.0 and not receiver.has("BLD-000661") and water_owner.manual_reach("BLD-000661")==0.0,"Exact paid finite raw-water receiver now admitted; unsupported treatment infrastructure cannot inherit its manual radius")
	view._filter("All");view.search.text="hospital";view._populate()
	check(view.selection.id=="PBL-000039" and "200 m" in view.info.text,"Dedicated general hospital")
	view.preview.pressed.emit();await frames()
	check(footprint.ghost.mesh==Art.SURVEY_MESH["PBL-000039"] and footprint.ring.visible,"Actual hospital exterior survey")
	panel._place_selected()
	check(before==s.construction.snapshot(),"Survey cannot construct")
	panel._survey_box.get_child(1).get_child(0).pressed.emit()
	check(footprint.current.width_m==17 and footprint.current.orientation_deg==90,"Survey rotates footprint")
	panel._survey_box.get_child(1).get_child(1).pressed.emit()
	view.search.text="infirmary";view._populate()
	check(view.selection.id=="BLD-910003" and "180 m" in view.info.text,"Infirmary found by name")
	view.preview.pressed.emit();await frames()
	check(panel._review_mode and not view.visible,"Site review")
	check(footprint.ring.visible and footprint.grid.visible,"Range and grid")
	for i in 500:
		if footprint.ghost.visible:break
		await create_timer(.01).timeout
	check(footprint.ghost.visible and footprint.ghost.mesh!=null,"Async actual exterior loaded")
	panel._rotate_review()
	check(is_equal_approx(footprint.ghost.rotation.y,-PI/2),"Cardinal rotation")
	panel._toggle_site_preview()
	check(not footprint.ring.visible and not footprint.ghost.visible and not footprint.grid.visible,"Cancel removes overlays")
	check(s.construction.snapshot()==before and s.production.inventory_snapshot().is_empty(),"Preview no simulation mutations")
	panel.hide()
	var local=Construction.new()
	var ledger=Production.new(s.catalog)
	check(local.configure(w,ledger,s.definitions),"Isolated coverage fixture")
	var house:Dictionary=local.definition("BLD-000001")
	var placed:Dictionary=local.place(house.id,0.0,0.0,0,[],true)
	check(placed.ok and local.homes_in_radius(0.0,0.0,200)==0,"No unbuilt homes counted")
	add_materials(ledger,house,"survey")
	check(advance(local,4,8),"Complete home")
	check(local.homes_in_radius(199.9/w.radius,0.0,200)==1,"Operational home just inside")
	check(local.homes_in_radius(200.1/w.radius,0.0,200)==0,"Home outside excluded")
	ctx["camp"]=true
	ctx["era"]="Stone Age"
	view.open();view.search.text="Arcane University";view._populate()
	check(view.preview.disabled and "Classical" in view.info.text and view.home.visible,"Campus era shown, locked and camp reachable")
	ctx["era"]="Industrial"
	ctx["techs"]=["masonry","industrial_construction"]
	view.open();view.search.text="hospital";view._populate()
	check(view.preview.text=="Preview site" and not view.preview.disabled,"Industrial hospital becomes a building")
	var profiles:=preload("res://game/scripts/asset_profiles.gd").new(s.catalog)
	profiles.construction_catalog=local
	for id in Art.SURVEY_MESH:
		check(profiles.definition(id).get("profile_construction_scope")=="staged_construction","Live construction guide "+id)
		var civic:Dictionary=local.definition(id)
		var x:float=100+int(str(id).right(3))*40.0
		var built:Dictionary=local.place(id,x/w.radius,0,local.current_day(),civic.techs,true,civic.era)
		check(built.ok,"Civic placement "+id)
		if not built.ok:continue
		add_materials(ledger,civic,id)
		check(local.set_crew(built.instance.id,2).ok and advance(local,local.current_day()+45,8) and local.is_operational(built.instance.id),"Civic construction completes "+id)
		for i in 300:
			if presenter.preview_mesh(id)!=null:break
			await create_timer(.01).timeout
		check(presenter.preview_mesh(id)!=null,"Checked civic pack "+id)
	parent.queue_free();footprint.queue_free();presenter.queue_free()
	await check_settlers()
	await check_camp_placement()
	await frames()
	print("COLONY_BUILD_QA checks=",tested," failures=",failed)
	quit(int(failed>0))

func check_settlers()->void:
	var w:=World.new()
	check(w.load_atlas(),"Reference planet for founding")
	var s:=Session.new()
	var ecology:=Session.Ecology.new()
	check(s.configure(w) and ecology.initialize(w,Session.Plants.new(w.world_seed)) and s.ensure_gathering(ecology),"Ecology and workshop bound")
	var p:Array=[]
	for i in w.environment.provinces.size():
		if w.environment.provinces[i] not in [6,42,44]:continue
		p=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if s.found_camp(p[0],p[1]):break
	check(s.camp!=null,"Camp on valid land")
	if s.camp==null:return
	w.set_anchor(p[0],p[1])
	var roster:Array=s.camp.residents
	check(roster.size()==30 and roster.filter(func(a):return a.sex=="male").size()==10 and roster.filter(func(a):return a.sex=="female").size()==20,"Ten men and twenty women")
	check(not s.found_camp(p[0],p[1]) and s.production.available("oak_branch")==54,"Opening supplies credited once")
	check(s.construction.crew_capacity()==30 and s.current_era()=="Stone Age","New settlement workforce and age")
	var visual:=preload("res://game/scripts/settler_view.gd").new()
	root.add_child(visual)
	var v1_stage:bool=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"
	# This direct legacy-world fixture must choose the registry matching the
	# staged GLBs. Actual New Game enables V1 in its production entry point.
	if v1_stage:check(visual.enable_v1(),"Optimized registry explicitly bound to fixture")
	var view_zoom:=80.0 if v1_stage else 38.0
	visual.refresh(w,s.camp,s.construction,Vector3.ZERO,view_zoom,false)
	for i in 600:
		if visual.actors.size()==30:break
		await create_timer(.01).timeout
	var expected_triangles:=0
	var tier_ok:=true
	for recipe in visual._recipes:
		var count:=int(recipe.get("lod",{}).get("triangles",0))
		tier_ok=tier_ok and recipe.get("tier")=="R1" and count>0 and count<=650
		expected_triangles+=count
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")!="v1":check(expected_triangles==15000,"Exact original thirty R1 triangle count")
	check(visual.fire.visible and visual.actors.size()==30 and tier_ok and expected_triangles<=30*650 and visual.presenter.active_budget().triangles==expected_triangles,"Thirty checked R1 rigs, exact current triangle budget and visible campfire")
	check(not visual.founding_flag_report().firelight and visual.firelight==null and visual.flames==null,"Pure founding marker with no light or fire")
	check(visual.fire.has_node("SettlementFlag") and visual.founding_flag_report().flag_meshes==1 and visual.founding_flag_report().flag_triangles==36 and visual.fire.get_child_count()==1,"Single original flag mesh within the 64-triangle budget, separate from gameplay services")
	var cmd:={"api":1,"action":"place","definition_id":"BLD-000001","lat":p[0],"lon":p[1],"accept_conditional":true}
	var rejected:Dictionary=s.command(cmd,0)
	check(not rejected.ok and "Keep the settlement marker clear" in rejected.get("blockers",[]),"Protect the settlement marker")
	var result:Dictionary={}
	for i in 60:
		var ll:Array=w.geodesic(p[0],p[1],15+i*2,13)
		cmd.lat=ll[0];cmd.lon=ll[1]
		result=s.command(cmd,0)
		if result.ok:break
	check(result.ok and s.construction.resident_sites().size()==1,"Real local building assignment")
	if not result.ok:
		print("Site result ",result)
		visual.queue_free()
		return
	visual.refresh(w,s.camp,s.construction,Vector3.ZERO,view_zoom,true)
	check(visual.actors.has(0) and visual.actors[0].position.length()>10,"Builder shown at work site")
	var later:=cmd.duplicate()
	later.definition_id="PBL-000039"
	later.techs=["industrial_construction","masonry"]
	later.era="Far Future"
	later.lat=w.geodesic(p[0],p[1],0,60)[0]
	var blocked:Dictionary=s.command(later,0)
	check(not blocked.ok and "requires Industrial" in blocked.get("blockers",[]),"Forged client age cannot unlock hospital")
	for day in range(1,4):
		for i in 1000:
			if int(ecology.tick)/ecology.DAY_TICKS>=day:break
			ecology.advance_days(day,128)
		for i in 1000:
			if s.synchronized(day):break
			if not s.advance(day,8).ok:break
		check(s.synchronized(day) and int(ecology.tick)/ecology.DAY_TICKS==day,"Bounded calendar day "+str(day))
	check(s.current_era()=="Neolithic" and s.construction.resident_sites().is_empty(),"Shelter releases crew and unlocks second age")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(ecology),"",true,true))
	var restored:=Session.new()
	check(restored.configure(w) and not restored.load_snapshot(raw).is_empty(),"Full settlement save round trip")
	check(restored.camp!=null and restored.camp.residents==roster and restored.current_era()==s.current_era() and restored.production.inventory_snapshot()==s.production.inventory_snapshot(),"Restored residents, age and stock")
	raw.camp.people[0].entity_id="duplicate"
	check(restored.load_snapshot(raw).is_empty(),"Reject altered resident identity")
	raw.camp.people=roster.duplicate(true)
	raw.production.external["camp:hazelnut"].quantity+=1
	raw.production.inventory.hazelnut+=1
	check(restored.load_snapshot(raw).is_empty(),"Reject inflated opening ledger")
	visual.refresh(w,s.camp,s.construction,Vector3.ZERO,450,true)
	check(visual.actors.is_empty() and not visual.founding_flag_report().firelight,"Distant rigs and firelight retired")
	visual.queue_free()
	await frames()

func _touch_strip(start:Vector2,finish:Vector2)->void:
	var down:=InputEventScreenTouch.new()
	down.position=start
	down.pressed=true
	root.push_input(down,false)
	await process_frame
	for i in range(1,9):
		var drag:=InputEventScreenDrag.new()
		drag.position=start.lerp(finish,i/8.0)
		drag.relative=(finish-start)/8.0
		root.push_input(drag,false)
		await process_frame
	var up:=InputEventScreenTouch.new()
	up.position=finish
	up.pressed=false
	root.push_input(up,false)
	await frames()

func _click_at(pos:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pos
		e.global_position=pos
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,false)
	await frames()

func _wait_for(condition:Callable,ms:int=15000)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while not condition.call() and Time.get_ticks_msec()<deadline:
		await create_timer(.03).timeout
	return condition.call()

func check_camp_placement()->void:
	const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
	root.size=Vector2i(960,600)
	var controller:=preload("res://game/ui/world_menu_controller.tscn").instantiate()
	root.add_child(controller)
	await frames()
	controller.menu.show_play()
	controller.menu.seed_editor.text=str(World.SEED)
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	if scene==null:
		check(false,"Start New opens a fresh world")
		controller.queue_free()
		return
	var picker=scene.camp_picker
	# A real player tap cannot reach the terrain or HUD while the actual
	# startup loading curtain owns input, even if a site already validates.
	check(picker!=null and await _wait_for(func():return not picker.confirm.disabled and not controller.is_loading_world(),150000),"Opening site genuinely interactive after startup curtain")
	if picker==null or picker.confirm.disabled or controller.is_loading_world():
		controller.queue_free()
		return
	var session=scene.workshop
	check(session.camp==null and session.production.inventory_snapshot().is_empty(),"No early settlers or shipment")
	check(scene.settler_view.fire.visible and scene.settler_view.actors.is_empty() and scene.site_footprint.marker.visible,"Preview only")
	check(not scene.workshop_button.visible and scene.living.game_speed==0 and scene.living.ecology.tick==0,"Opening clock and actions held")
	scene._queue_world_save()
	check(scene.workshop_save=="" and not scene._workshop_command({}).ok,"No early save or command")
	for screen in [Vector2i(640,320),Vector2i(1600,720),Vector2i(960,600)]:
		root.size=screen
		await frames()
		check(Rect2(Vector2.ZERO,scene.ui_root.size).grow(1).encloses(picker.get_global_rect()),"Camp bar fits "+str(screen))
		check(picker.confirm.size.y*Geometry.screen_from_local(picker).y.length()>=47.5,"Camp touch size")
	await _click_at(Geometry.point(scene.hud_layout._map_button,scene.hud_layout._map_button.size*.5))
	check(await _wait_for(func():return scene.map_open and not picker.visible),"Atlas available before settling via actual physical button")
	if not scene.map_open:controller.queue_free();return
	scene._toggle_map()
	check(await _wait_for(func():return not scene.map_open and picker.visible),"Actual atlas closes and camp picker returns")
	await frames()
	var wet:Array=[]
	# A 256-point transect misses narrow actual rivers on new 500km
	# geography. Choose an authoritative channel centre, verify real water.
	if scene.world.has_method("virtual_contract"):
		var z:float=float(scene.world.side_length_m)*.5
		var channels:PackedFloat64Array=scene.world.terrain.channel_row(z)
		for i in range(0,channels.size(),2):
			var point:Array=scene.world.from_global_meters(channels[i],z)
			if scene.world.valid_location(point[0],point[1]) and scene.world.sample(point[0],point[1],0).water in ["river","freshwater lake","ocean"]:
				wet=point;break
	else:
		for i in 256:
			var cell:Array=scene.world.center(Vector2i(i,World.HEIGHT/2))
			if scene.world.sample(cell[0],cell[1],0).water!="none":
				wet=cell;break
	check(not wet.is_empty(),"Wet site fixture")
	if not wet.is_empty():
		scene._jump(wet[0],wet[1])
		check(await _wait_for(func():return picker.hint.text.contains("dry land")),"Wet ground explains rejection")
		scene._place_camp()
		check(not scene.settler_view.fire.is_visible_in_tree() and not scene.settler_view.founding_flag_report().firelight,"Invalid wet preview hides the marker and casts no light")
		check(picker.confirm.disabled and session.camp==null and session.production.inventory_snapshot().is_empty(),"No founding on water")
	await _click_at(Geometry.point(picker.reset_site,picker.reset_site.size*.5))
	check(await _wait_for(func():return not picker.confirm.disabled),"Suggested site restored")
	await _click_at(Vector2(545,300))
	check(await _wait_for(func():return not picker.confirm.disabled) and scene.target.x>1,"Terrain tap moves proposal")
	var chosen:Array=scene.world.geodesic(scene.world.anchor_lat,scene.world.anchor_lon,scene.target.x,-scene.target.z)
	await _click_at(Geometry.point(picker.confirm,picker.confirm.size*.5))
	check(session.camp!=null and session.camp.point==chosen and session.camp.residents.size()==30,"Physical confirmation uses selected point")
	if session.camp!=null:
		scene._place_camp()
		check(scene.camp_picker==null and session.production.available("oak_branch")==54 and scene.workshop_button.visible and scene.living.game_speed>0,"One shipment, HUD and clock restored")
		check(await _wait_for(func():return not scene.settler_view._arriving.is_empty()),"Settler walk-in starts")
		check(await _wait_for(func():return scene.settler_view.actors.size()==30 and scene.settler_view._arriving.is_empty()),"All 30 arrive")
		check(not scene.site_footprint.marker.visible and scene.settler_view.fire.position.distance_to(scene.target)<.2,"Preview replaced by permanent settlement flag")
		root.size=Vector2i(640,320)
		await frames()
		await _click_at(Geometry.point(scene.workshop_button,scene.workshop_button.size*.5))
		var menu=scene.build_catalog
		var unlocked:Array=[]
		for definition in session.construction.definitions():
			if preload("res://game/scripts/city_playability.gd").building(definition,session.catalog,session.construction).status!="playable":continue
			if not session.research.locked_building(str(definition.id)).is_empty():continue
			var age:String=preload("res://game/scripts/settler_camp.gd").required(definition,session.construction.ERA_ORDER,true)
			if session.construction.ERA_ORDER.find(session.current_era())<session.construction.ERA_ORDER.find(age):continue
			if definition.techs.all(func(tech):return tech in session.current_techs()):unlocked.append(definition.id)
		check(menu.visible and menu.matches.size()==unlocked.size() and menu.matches.all(func(d):return d.id in unlocked) and unlocked.size()<session.construction.definitions().size() and menu._v1_mode and menu.exteriors.is_empty(),"V2 starter menu shows exactly the currently unlocked playable compact blueprints at 640 × 320")
		var first_id:String=menu.selection.id
		var strip:ScrollContainer=menu.scroll
		# Cross multiple columns in the compact canvas (its readable cards
		# can have wider logical strides). The same real swipe must still
		# recycle the first card and must never select a blueprint.
		var start:=Geometry.point(strip,strip.size*Vector2(.92,.4))
		var finish:=Geometry.point(strip,strip.size*Vector2(.08,.4))
		await _touch_strip(start,finish)
		check(strip.scroll_horizontal>300 and menu.selection.id==first_id and not menu._active_tiles.has(0),"Touch swipe across buttons scrolls without selecting")
		await _touch_strip(finish,start)
		check(strip.scroll_horizontal<2 and menu._active_tiles.has(0),"Reverse touch swipe recycles the first column")
		# The actual Android smoke observes the bottom dock, not legacy
		# tabs. Compact 640 verified above. Narrow the real host window
		# further to exercise genuine category pagination as well, using
		# only its live page arrows (never ensure_control_visible).
		var hud=scene.hud_layout
		var initial_nav:=RuntimeProbe.catalog_navigation(menu,hud)
		check(not initial_nav.is_empty() and initial_nav.get("mode")=="dock","Actual 640px category probe does not point into hidden legacy tabs")
		root.size=Vector2i(480,320);await frames()
		var dock:ScrollContainer=hud._city_dock_scroll
		var roads:Button=dock.find_child("BuildCategoryRoads",true,false)
		check(not menu.tabs[menu.GROUPS.find("Roads")].is_visible_in_tree(),"Old Android-smoke coordinate belongs to a physically hidden legacy tab")
		var probe:=RuntimeProbe.new()
		probe._observe_camp(scene)
		check(probe._camp_reported,"Actual resident presence enables this developer observer")
		probe._observe_catalog(scene);await frames();probe._observe_catalog(scene)
		check(probe._catalog_sequence==1 and probe._catalog_state=="All","Actual compact catalog emits first complete All receipt")
		var narrow_start:=Geometry.point(strip,strip.size*Vector2(.83,.4))
		var narrow_finish:=Geometry.point(strip,strip.size*Vector2(.2,.4))
		await _touch_strip(narrow_start,narrow_finish)
		check(strip.scroll_horizontal>30,"Actual independent build-card swipe before category navigation")
		probe._observe_catalog(scene);await frames();probe._observe_catalog(scene)
		check(probe._catalog_sequence==2 and probe._catalog_state=="scrolled","Actual physical swipe emits fresh scrolled receipt")
		probe._observe_catalog(scene);await frames();probe._observe_catalog(scene)
		check(probe._catalog_sequence==2,"Unchanged same-state navigation does not emit duplicate receipt")
		var original_cards:Array=menu.matches.map(func(d):return str(d.id))
		var reachable:=false
		var pages:=0
		for page in 12:
			var nav:=RuntimeProbe.catalog_navigation(menu,hud)
			check(not nav.is_empty() and nav.get("mode")=="dock" and nav.get("scroll")==dock.scroll_horizontal,"Actual actionable developer navigation ticket")
			if nav.is_empty():break
			var point:=Vector2(nav.point[0],nav.point[1])
			if nav.action=="roads":
				reachable=roads!=null and roads.is_visible_in_tree() and dock.get_global_rect().has_point(roads.get_global_rect().get_center()) and nav.point==Geometry.center(roads)
				if reachable:await _click_at(point)
				break
			pages+=1
			var before_scroll:=dock.scroll_horizontal
			var arrow:Button=hud._dock_next if nav.action=="next" else hud._dock_prev
			check(arrow.is_visible_in_tree() and not arrow.disabled and nav.point==Geometry.center(arrow),"Probe identifies only a real visible enabled category page arrow")
			await _click_at(point)
			check((dock.scroll_horizontal>before_scroll if nav.action=="next" else dock.scroll_horizontal<before_scroll) and menu.group=="All" and menu.matches.map(func(d):return str(d.id))==original_cards,"Physical dock page advances in observed direction without filtering build cards")
			var previous_sequence:=probe._catalog_sequence
			probe._observe_catalog(scene);await frames();probe._observe_catalog(scene)
			check(probe._catalog_sequence==previous_sequence+1 and probe._catalog_state=="scrolled","Actual dock page emits a new same-state receipt instead of stale hidden coordinates")
		check(pages>0,"Narrow actual dock required a real page arrow before Roads")
		var previous_sequence:=probe._catalog_sequence
		probe._observe_catalog(scene);await frames();probe._observe_catalog(scene)
		check(probe._catalog_sequence==previous_sequence+1 and probe._catalog_state=="Roads","Actual category tap emits fresh digest-backed Roads receipt")
		var road_ids:Array=menu.matches.map(func(d):return str(d.id));road_ids.sort()
		check(reachable and menu.group=="Roads" and road_ids==["BLD-000751","BLD-920001"] and menu._active_tiles.has(0),"Only unlocked Stone Age pedestrian path and real loading depot are visible")
		check(not session.research.locked_building("BLD-000038").is_empty() and menu.locked.has("BLD-000038") and preload("res://game/ui/colony_art.gd").v1_picture("BLD-000038") is AtlasTexture and not scene.site_footprint.marker.visible,"Neolithic road remains researched-locked and authored card is retained off the starter menu")
		# Restore the supported 640px compact screen for the original
		# close regression. The narrower 480px lane above only stresses
		# category pagination; it is not a supported full build layout.
		root.size=Vector2i(640,320);await frames()
		check(menu.visible and menu.group=="Roads","Actual Roads category survives return to supported compact layout")
		await _click_at(Geometry.point(menu.close_button,menu.close_button.size*.5))
		check(not menu.visible and menu.grid.get_child_count()==0 and menu.hero.texture==null and not scene.construction_panel.visible,"Close releases images and restores gameplay")
		previous_sequence=probe._catalog_sequence
		probe._observe_catalog(scene)
		check(probe._catalog_sequence==previous_sequence+1 and probe._catalog_state=="closed","Actual physical close commits empty catalog receipt")
		# The category dock legitimately remains paged after Roads. The
		# subsequent Direct Build smoke must reveal the real Build button.
		if scene.living.game_speed>0:await _click_at(Geometry.point(hud._pause_button,hud._pause_button.size*.5))
		check(scene.living.game_speed==0.0 and await _wait_for(func():return scene._economy_settled()),"Actual paused settled owner before returning to Build")
		var before_sites:int=session.construction.instance_count(true)
		var before_stock:String=JSON.stringify(session.production.inventory_snapshot(),"",true).sha256_text()
		probe._observe_planning(scene)
		var return_pages:=0
		var reopened:=false
		for page in 12:
			var nav:=RuntimeProbe.catalog_navigation(menu,hud,"build")
			check(not nav.is_empty() and nav.get("mode")=="dock","Actual closed catalog Build navigation ticket")
			if nav.is_empty():break
			var point:=Vector2(nav.point[0],nav.point[1])
			if nav.action=="build":
				check(dock.get_global_rect().has_point(scene.workshop_button.get_global_rect().get_center()) and nav.point==Geometry.center(scene.workshop_button),"Returned Build is physically visible at supported 640px")
				await _click_at(point)
				reopened=menu.visible and scene.construction_panel.visible
				break
			var prior:=dock.scroll_horizontal
			var prior_seq:=probe._planning_sequence
			return_pages+=1
			await _click_at(point)
			probe._observe_planning(scene)
			check((dock.scroll_horizontal<prior if nav.action=="previous" else dock.scroll_horizontal>prior) and probe._planning_sequence==prior_seq+1 and not menu.visible,"Physical back-page emits fresh actual planning-ready observation")
		check(return_pages>0 and reopened,"Actual Roads close → back page → physical Build reopen")
		check(before_sites==session.construction.instance_count(true) and before_stock==JSON.stringify(session.production.inventory_snapshot(),"",true).sha256_text(),"Physical back-page and Build browse conserve exact paused authority")
		# The real browser preserves its Roads filter. A route-strip card
		# is not a fixed-building preview; use the genuine visible unlocked
		# fixed depot selected by the observational developer probe.
		probe._observe_planning(scene)
		var fixed:Dictionary=JSON.parse_string(probe._planning_sig)
		check(fixed.get("state")=="browsing" and fixed.get("definition")=="BLD-000751" and not preload("res://game/scripts/pedestrian_path_catalog.gd").is_route(str(fixed.get("definition",""))),"Actual Roads filter yields real fixed loading-depot card rather than route preview")
		if fixed.get("state")=="browsing" and fixed.has("card"):
			await _click_at(Vector2(fixed.card[0],fixed.card[1]))
			check(await _wait_for(func():return scene.construction_panel._review_mode and scene.construction_panel._current_def=="BLD-000751" and scene.site_footprint.marker.visible and scene.site_footprint.current.get("definition_id","")=="BLD-000751",20000),"Actual physical fixed card enters loading-depot review")
			probe._observe_planning(scene)
			var opened:Dictionary=JSON.parse_string(probe._planning_sig)
			check(opened.get("state")=="opened" and opened.get("build_label")=="Build" and opened.get("preview_visible") and opened.get("definition")=="BLD-000751","Actual fixed review marker identifies real Build and preview")
			if opened.get("state")=="opened" and opened.has("rotate"):
				var orientation:int=int(opened.orientation)
				await _click_at(Vector2(opened.rotate[0],opened.rotate[1]))
				check(await _wait_for(func():return scene.site_footprint.current.get("orientation_deg",-1)==(orientation+90)%360,20000),"Actual physical rotate changes fixed depot orientation")
				probe._observe_planning(scene)
				var rotated:Dictionary=JSON.parse_string(probe._planning_sig)
				check(rotated.get("state")=="rotated" and rotated.get("move",[]).size()==2,"Actual rotated fixed depot exposes unobstructed real world move target")
				if rotated.get("state")=="rotated" and rotated.get("move",[]).size()==2:
					await _click_at(Vector2(rotated.move[0],rotated.move[1]))
					check(await _wait_for(func():return scene.site_footprint.current.get("lat")!=rotated.site[0] or scene.site_footprint.current.get("lon")!=rotated.site[1],20000),"Actual physical map tap moves fixed depot review")
					probe._observe_planning(scene)
					var moved:Dictionary=JSON.parse_string(probe._planning_sig)
					check(moved.get("state")=="moved" and moved.get("definition")=="BLD-000751" and int(moved.get("orientation",-1))==(orientation+90)%360,"Actual moved fixed depot preserves exact plan and orientation")
					if moved.get("state")=="moved" and moved.has("close"):
						await _click_at(Vector2(moved.close[0],moved.close[1]))
						probe._observe_planning(scene)
						var closed:Dictionary=JSON.parse_string(probe._planning_sig)
						check(closed.get("state")=="closed" and closed.get("preview_hidden") and before_sites==session.construction.instance_count(true) and before_stock==JSON.stringify(session.production.inventory_snapshot(),"",true).sha256_text(),"Actual fixed depot preview/rotate/move/cancel conserve paused authority")
		probe.free()
	controller.queue_free()
	await frames()
