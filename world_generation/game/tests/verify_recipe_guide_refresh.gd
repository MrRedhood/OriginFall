extends "res://game/tests/verify_construction.gd"
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const RecipeId:="reed_thatch_handbundle"
func picked(p:OptionButton)->String:return str(p.get_selected_metadata()) if p.selected>=0 else ""
func frames()->void:
	for i in 6:await process_frame
func press(action:Button,down:bool,tap:Vector2)->void:
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=tap;event.global_position=tap
	root.push_input(event,false);await process_frame
func control_center(guide,action:Button)->Vector2:
	guide.browser_scroll.ensure_control_visible(action)
	await frames()
	var bounds:=Rect2(Geo.point(action,Vector2.ZERO),Geo.point(action,action.size)-Geo.point(action,Vector2.ZERO))
	print("BOUNDS ",action.text," ",bounds," root=",root.size," guide=",guide.size," outer=",guide.browser_scroll.scroll_vertical," scale=",Geo.screen_from_local(guide).y.length());check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(bounds.get_center()),"Physical compact action reachable "+action.text)
	return bounds.get_center()
func run()->void:
	root.size=Vector2i(640,320);root.content_scale_size=Vector2i(640,320);Input.use_accumulated_input=false
	await frames()
	catalog=Catalog.new()
	var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var hearth:Dictionary=original.records.filter(func(row):return row.id=="BLD-000031")[0]
	def_data={"schema_version":1,"records":[hearth]}
	var world:=FixtureWorld.new();var stock=Production.new(catalog);var owner=make(world,stock,0,8)
	var sites:Array[String]=[]
	for i in 2:
		add_materials(stock,hearth,"hearth-"+str(i))
		var plan:Dictionary=owner.place(hearth.id,float(i)*50.0/world.radius,0,0,[],false,"Stone Age")
		check(plan.ok,"Actual fixture paid hearth "+str(i))
		if not plan.ok:quit(1);return
		sites.append(plan.instance.id)
		check(owner.set_crew(plan.instance.id,4).ok,"Actual crew assigned")
	check(advance(owner,3,256,true) and sites.all(func(id):return owner.is_operational(id)),"Two completed real compatible hearths")
	var guide:=Guide.new();guide.asset_catalog=Profiles.new(catalog);guide.asset_catalog.construction_catalog=owner
	root.add_child(guide);guide.position=Vector2.ZERO;guide.size=root.get_visible_rect().size
	guide.bind(catalog);guide.bind_workshop(owner,stock,func():return {"day":owner.current_day(),"era":"Stone Age","techs":["fiber.prepare"],"city_v2":false,"research_enabled":false})
	var scale:=Geo.screen_from_local(guide).y.length()
	guide.set_mobile_touch_style(ceilf(48.0/scale),roundi(16.0/scale))
	var gather_events:Array[String]=[];var stations:Array=[]
	guide.gathering_requested.connect(func(id):gather_events.append(id))
	guide.recipe_workshop_requested.connect(func(id,recipe):stations.append([id,recipe]))
	check(guide.open_recipe_reference(RecipeId),"Actual compact recipe guide")
	await frames()
	check(guide.gather_choices.item_count==2 and guide.station_choices.item_count==2,"Two exact real shortages and matching workplaces")
	if guide.gather_choices.item_count!=2 or guide.station_choices.item_count!=2:quit(1);return
	guide.gather_choices.select(1);guide.gather_choices.item_selected.emit(1)
	guide.station_choices.select(1);guide.station_choices.item_selected.emit(1)
	var selected_gather:=picked(guide.gather_choices);var selected_station:=picked(guide.station_choices)
	check(selected_station==sites[1] and not selected_gather.is_empty(),"Deliberate second exact shortage and workplace selected")
	guide.station_choices.show_popup();await frames()
	var popup:=guide.station_choices.get_popup()
	check(popup.visible,"Actual workplace popup open before readiness refresh")
	guide.refresh_live_readiness();await frames()
	check(popup.visible and picked(guide.station_choices)==selected_station,"Unchanged refresh keeps open popup and exact selected option")
	popup.hide();await frames()
	var tap:=await control_center(guide,guide.station_button)
	var inside:=guide.detail.get_v_scroll_bar()
	inside.value=maxf(0,inside.max_value-inside.page)*.55
	var dscroll:float=inside.value;var outer:int=guide.browser_scroll.scroll_vertical
	print("SCROLL detail=",dscroll," max=",inside.max_value," page=",inside.page," outer=",outer);check(dscroll>0 and outer>0,"Actually scrolled both compact guide and rich detail")
	var before:Dictionary=stock.snapshot();var initial_owner:Dictionary=owner.snapshot()
	await press(guide.station_button,true,tap)
	guide.refresh_live_readiness()
	await frames()
	check(picked(guide.gather_choices)==selected_gather and picked(guide.station_choices)==selected_station,"Unchanged tick preserves exact second selections")
	check(absf(inside.value-dscroll)<=1.0 and abs(guide.browser_scroll.scroll_vertical-outer)<=1,"Unchanged refresh preserves both scroll positions")
	await press(guide.station_button,false,tap)
	check(stations==[[selected_station,RecipeId]],"Physical release after refresh opens selected exact second workplace")
	check(stock.snapshot()==before and owner.snapshot()==initial_owner,"Guide refresh and navigation read-only")
	# A stock change alters the rich text but leaves both options valid.
	var previous_text:=guide.detail.text
	var partial_material:String=catalog.recipe(RecipeId).inputs.keys().filter(func(id):return id!=selected_gather)[0]
	check(stock.credit_external(partial_material,1,"fixture:guide:partial"),"Actual partial stock change still leaves both shortages")
	guide.refresh_live_readiness();await frames()
	check(guide.detail.text!=previous_text and picked(guide.gather_choices)==selected_gather and picked(guide.station_choices)==selected_station,"Changed live text preserves both exact still-valid selections")
	check(absf(inside.value-dscroll)<=1.0 and abs(guide.browser_scroll.scroll_vertical-outer)<=1,"Changed live detail preserves scroll after frames")
	# Clicking the shortage button while unchanged must preserve the exact selected input.
	var g_tap:=await control_center(guide,guide.gather_button)
	await press(guide.gather_button,true,g_tap);guide.refresh_live_readiness();await frames();await press(guide.gather_button,false,g_tap)
	check(gather_events==[selected_gather],"Physical unchanged refresh opens selected exact second shortage")
	# Actual stock resolves only the selected shortage. Other shortage remains.
	check(stock.credit_external(selected_gather,int(catalog.recipe(RecipeId).inputs[selected_gather]),"fixture:guide:fulfilled"),"Finite stock fulfills selected shortage")
	g_tap=await control_center(guide,guide.gather_button)
	await press(guide.gather_button,true,g_tap);await press(guide.gather_button,false,g_tap)
	check(guide.gather_choices.item_count==1 and guide.gather_choices.selected<0 and guide.gather_choices.text=="Choose shortage" and guide.gather_button.disabled,"Invalidated shortage clears selection without choosing unrelated alternative")
	guide.gather_button.pressed.emit()
	check(gather_events.size()==1,"Disabled stale shortage cannot dispatch")
	guide.gather_choices.select(0);guide.gather_choices.item_selected.emit(0)
	var other:=picked(guide.gather_choices)
	check(not guide.gather_button.disabled and other!=selected_gather,"Explicit new shortage selection enables exact alternative")
	var before_click_stock:Dictionary=stock.snapshot()
	g_tap=await control_center(guide,guide.gather_button)
	await press(guide.gather_button,true,g_tap);await press(guide.gather_button,false,g_tap)
	check(gather_events==[selected_gather,other] and stock.snapshot()==before_click_stock,"Physical deliberate alternative opens exact ID without stock mutation")
	check(owner.request_repair(selected_station).ok,"Actual chosen hearth temporarily removed from operational list")
	# Before periodic refresh, stale physical selection must be rejected at dispatch.
	tap=await control_center(guide,guide.station_button);await press(guide.station_button,true,tap);await press(guide.station_button,false,tap)
	check(stations.size()==1 and guide.station_choices.item_count==1 and guide.station_choices.selected<0 and guide.station_choices.text=="Choose workplace" and guide.station_button.disabled,"Invalid chosen station fails closed at click, remaining station not silently selected")
	guide.refresh_live_readiness();await frames()
	check(guide.station_choices.selected<0 and guide.station_button.disabled,"Repeated refresh cannot auto-select another workplace")
	guide.station_choices.select(0);guide.station_choices.item_selected.emit(0)
	tap=await control_center(guide,guide.station_button);await press(guide.station_button,true,tap);await press(guide.station_button,false,tap)
	check(stations==[[selected_station,RecipeId],[sites[0],RecipeId]],"Physical deliberate other operational workplace only")
	# An invalidated selection persists even while no options exist and reappear.
	check(stock.credit_external(other,int(catalog.recipe(RecipeId).inputs[other]),"fixture:guide:fulfilled-other"),"Finite stock now fulfills all shortages")
	guide.refresh_live_readiness();await frames()
	check(guide.gather_choices.item_count==0 and guide.gather_button.disabled and not guide.gather_button.get_parent().visible,"No shortage hides actual action")
	check(stock.reserve_inputs({other:int(catalog.recipe(RecipeId).inputs[other])},"fixture:guide:later-reservation"),"Actual reservation reintroduces exact shortage")
	guide.refresh_live_readiness();await frames()
	check(guide.gather_choices.item_count==1 and guide.gather_choices.selected<0 and guide.gather_button.disabled,"Returning shortage still requires deliberate choice after invalidation")
	var peer_stock=Production.new(catalog);var peer=make(world,peer_stock,0,8)
	for i in 2:
		add_materials(peer_stock,hearth,"peer-"+str(i))
		var plan:Dictionary=peer.place(hearth.id,float(i)*50.0/world.radius,0,0,[],false,"Stone Age")
		check(plan.ok and plan.instance.id==sites[i] and peer.set_crew(plan.instance.id,4).ok,"Other owner legitimately reuses instance ID")
	check(advance(peer,3,256,true) and sites.all(func(id):return peer.is_operational(id)),"Other owner has two paid matching workplaces")
	guide.bind_workshop(peer,peer_stock,func():return {"day":peer.current_day(),"era":"Stone Age","techs":["fiber.prepare"],"city_v2":false,"research_enabled":false})
	await frames()
	check(guide.station_choices.item_count==2 and guide.station_choices.selected<0 and guide.station_button.disabled,"Owner switch with same ID requires explicit new workplace selection")
	guide.station_button.pressed.emit()
	check(stations.size()==2,"Stale shared instance ID never dispatches in other owner")
	guide.queue_free();await process_frame
	print("RECIPE_GUIDE_REFRESH_QA checks=",tested," failures=",failed," stations=",stations," shortages=",gather_events);quit(1 if failed else 0)
