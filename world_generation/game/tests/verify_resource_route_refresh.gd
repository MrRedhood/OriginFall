extends "res://game/tests/verify_city_storage_local_haul.gd"
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const City=preload("res://game/scripts/independent_session.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
func frames()->void:
	for i in 6:await process_frame
func picked(p:OptionButton)->Variant:return p.get_selected_metadata() if p.selected>=0 else null
func route_index(p:OptionButton,kind:String,id:String)->int:
	for i in p.item_count:
		if p.get_item_metadata(i)=={"kind":kind,"id":id}:return i
	return -1
func exact_legacy_routes(p:OptionButton)->bool:
	# Both immutable producer IDs remain as references in legacy; newer
	# domestic metal casting must not silently retarget a removed trade link.
	return p.item_count==2 and route_index(p,"recipe","cast_bronze_stock")>=0 and route_index(p,"recipe","domestic_paid_cast_bronze")>=0
func press(down:bool,tap:Vector2)->void:
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=tap;event.global_position=tap
	root.push_input(event,false);await process_frame
func center(guide,button:Button)->Vector2:
	guide.browser_scroll.ensure_control_visible(button);await frames()
	var bounds:=Rect2(Geo.point(button,Vector2.ZERO),Geo.point(button,button.size)-Geo.point(button,Vector2.ZERO))
	check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(bounds.get_center()),"Actual compact 48px route action center")
	return bounds.get_center()
func run()->void:
	root.size=Vector2i(640,320);root.content_scale_size=Vector2i(640,320);Input.use_accumulated_input=false
	await frames()
	catalog=Catalog.new()
	var modern_world:=TileHaulWorld.new();var modern=City.new()
	var legacy_world:=FixtureWorld.new();var legacy=City.new()
	check(modern.configure(modern_world) and legacy.configure(legacy_world),"Actual independent current V2 and older owner contexts")
	if not modern.ready or not legacy.ready:quit(1);return
	var modern_ctx:={"camp":true,"city_v2":true,"flora_revision":15,"era":"Modern"}
	var legacy_ctx:={"camp":true,"city_v2":false,"flora_revision":0,"era":"Modern"}
	var context:=modern_ctx.duplicate()
	var guide:=Guide.new();var profiles:=Profiles.new(catalog);guide.asset_catalog=profiles;profiles.construction_catalog=modern.construction
	root.add_child(guide);guide.position=Vector2.ZERO;guide.size=root.get_visible_rect().size
	guide.bind(catalog);guide.bind_workshop(modern.construction,modern.production,func():return context)
	var scale:=Geo.screen_from_local(guide).y.length();guide.set_mobile_touch_style(ceilf(48.0/scale),roundi(16.0/scale))
	check(guide.open_resource_reference("cast_bronze"),"Actual finite trade resource")
	await frames()
	var selected:={"kind":"asset","id":Trade.WAREHOUSE}
	var ix:=-1
	for i in guide._asset_resource_picker.item_count:
		if guide._asset_resource_picker.get_item_metadata(i)==selected:ix=i
	check(ix>=0 and guide._asset_resource_picker.item_count>=3,"Actual V2 finite trade warehouse and alternative source/producer links")
	if ix<0:quit(1);return
	guide._asset_resource_picker.select(ix);guide._asset_resource_picker.item_selected.emit(ix)
	var before:Dictionary=modern.production.snapshot();var old_stock:Dictionary=legacy.production.snapshot()
	guide._asset_resource_picker.show_popup();await frames()
	check(guide._asset_resource_picker.get_popup().visible,"Actual chosen route popup open")
	guide.refresh_live_readiness();await frames()
	check(guide._asset_resource_picker.get_popup().visible and picked(guide._asset_resource_picker)==selected,"Unchanged source refresh preserves open popup and exact kind+ID")
	guide._asset_resource_picker.get_popup().hide();await frames()
	var tap:=await center(guide,guide._asset_resource_button)
	var scroll:float=guide.detail.get_v_scroll_bar().max_value*.4;guide.detail.get_v_scroll_bar().value=scroll;scroll=guide.detail.get_v_scroll_bar().value
	var outer:int=guide.browser_scroll.scroll_vertical
	check(scroll>0 and outer>0,"Actual compact rich and outer scroll moved")
	guide.refresh_live_readiness();await frames()
	check(absf(guide.detail.get_v_scroll_bar().value-scroll)<=1 and abs(guide.browser_scroll.scroll_vertical-outer)<=1,"Unchanged source refresh preserves scrolling")
	await press(true,tap)
	# Existing source policy genuinely removes V2 trade links when entering
	# an older independent save/context; catalog producer reference remains.
	context.clear();context.merge(legacy_ctx)
	guide.refresh_live_readiness();await frames()
	check(exact_legacy_routes(guide._asset_resource_picker) and guide._asset_resource_picker.selected<0 and guide._asset_resource_picker.text=="Choose route" and guide._asset_resource_button.disabled,"Disappearing exact warehouse clears choice despite remaining recipe")
	await press(false,tap)
	check(guide.mode.selected==0 and guide.selected_id=="cast_bronze","Physical stale release cannot retarget remaining recipe")
	tap=await center(guide,guide._asset_resource_button)
	await press(true,tap);await press(false,tap)
	check(guide.mode.selected==0 and guide.selected_id=="cast_bronze","Physical tap after refresh cannot retarget remaining reference")
	guide._asset_resource_button.pressed.emit()
	check(guide.mode.selected==0 and guide.selected_id=="cast_bronze","Stale signal does not navigate")
	var bar:=guide.detail.get_v_scroll_bar()
	check(absf(bar.value-clampf(scroll,0,maxf(0,bar.max_value-bar.page)))<=1,"Changed route text keeps attainable rich scroll")
	# Returning V2 links remain unselected after a stale choice, not reset.
	context.clear();context.merge(modern_ctx);guide.refresh_live_readiness();await frames()
	check(guide._asset_resource_picker.item_count>=3 and guide._asset_resource_picker.selected<0 and guide._asset_resource_button.disabled,"Returning routes still require deliberate selection")
	context.clear();context.merge(legacy_ctx);guide.refresh_live_readiness();await frames()
	if guide.mode.selected!=0 or guide.selected_id!="cast_bronze":guide.open_resource_reference("cast_bronze")
	# Deliberate new route choice is still possible.
	var exact_recipe_index:=route_index(guide._asset_resource_picker,"recipe","cast_bronze_stock")
	check(exact_recipe_index>=0,"Exact earlier bronze recipe remains selectable")
	if exact_recipe_index<0:quit(1);return
	guide._asset_resource_picker.select(exact_recipe_index);guide._asset_resource_picker.item_selected.emit(exact_recipe_index)
	check(not guide._asset_resource_button.disabled and picked(guide._asset_resource_picker)=={"kind":"recipe","id":"cast_bronze_stock"},"Explicit remaining reference producer only")
	tap=await center(guide,guide._asset_resource_button)
	await press(true,tap);await press(false,tap)
	check(guide.mode.selected==1 and guide.selected_id=="cast_bronze_stock","Physical deliberate recipe reference navigation")
	# New actual owner context, even if same reference label, cannot silently
	# carry a pending selected route across ownership/world switch.
	context.clear();context.merge(modern_ctx);guide.bind_workshop(modern.construction,modern.production,func():return context);profiles.construction_catalog=modern.construction
	check(guide.open_resource_reference("cast_bronze"),"Reopen original source context")
	for i in guide._asset_resource_picker.item_count:
		if guide._asset_resource_picker.get_item_metadata(i)==selected:guide._asset_resource_picker.select(i);guide._asset_resource_picker.item_selected.emit(i)
	context.clear();context.merge(legacy_ctx);profiles.construction_catalog=legacy.construction
	guide.bind_workshop(legacy.construction,legacy.production,func():return context)
	await frames()
	check(exact_legacy_routes(guide._asset_resource_picker) and guide._asset_resource_picker.selected<0 and guide._asset_resource_button.disabled,"Actual owner transition invalidates prior exact link")
	# Route click before refresh must revalidate against actual current context.
	context.clear();context.merge(modern_ctx);profiles.construction_catalog=modern.construction;guide.bind_workshop(modern.construction,modern.production,func():return context)
	check(guide.open_resource_reference("cast_bronze"),"Actual source guide before stale tap")
	for i in guide._asset_resource_picker.item_count:
		if guide._asset_resource_picker.get_item_metadata(i)==selected:guide._asset_resource_picker.select(i);guide._asset_resource_picker.item_selected.emit(i)
	tap=await center(guide,guide._asset_resource_button)
	context.clear();context.merge(legacy_ctx)
	await press(true,tap);await press(false,tap)
	check(guide.mode.selected==0 and guide.selected_id=="cast_bronze" and guide._asset_resource_button.disabled,"Stale direct physical action before refresh refuses removed warehouse")
	# Same exact remaining route across actual owner transition still needs
	# deliberate reselection, even though its reference ID is unchanged.
	exact_recipe_index=route_index(guide._asset_resource_picker,"recipe","cast_bronze_stock")
	check(exact_recipe_index>=0,"Exact identical producer link before owner transition")
	if exact_recipe_index<0:quit(1);return
	guide._asset_resource_picker.select(exact_recipe_index);guide._asset_resource_picker.item_selected.emit(exact_recipe_index)
	profiles.construction_catalog=legacy.construction;guide.bind_workshop(legacy.construction,legacy.production,func():return context)
	check(exact_legacy_routes(guide._asset_resource_picker) and guide._asset_resource_picker.selected<0 and guide._asset_resource_button.disabled,"Same exact route in another owner is not silently inherited")
	# Nearby resource is still guarded by actual source eligibility and
	# never emits other stock. Existing resource mode source remains genuine.
	context.camp=true;context.era="Stone Age"
	check(guide.open_resource_reference("oak_branch") and guide.gather_button.get_parent().visible,"Actual supported nearby resource")
	var nearby_events:Array=[]
	guide.gathering_requested.connect(func(id):nearby_events.append(id))
	tap=await center(guide,guide.gather_button)
	context.camp=false
	await press(true,tap);await press(false,tap)
	check(nearby_events.is_empty() and guide.gather_button.disabled and not guide.gather_button.get_parent().visible,"Stale Nearby physical click without camp eligibility denied")
	context.camp=true;guide.refresh_live_readiness();await frames()
	check(guide.gather_choices.item_count==1 and guide.gather_choices.selected<0 and guide.gather_button.disabled,"Reappearing exact Nearby action requires deliberate choice")
	guide.gather_choices.select(0);guide.gather_choices.item_selected.emit(0)
	tap=await center(guide,guide.gather_button);await press(true,tap);await press(false,tap)
	check(nearby_events==["oak_branch"],"Deliberate Nearby physical action emits exact eligible resource only")
	check(modern.production.snapshot()==before and legacy.production.snapshot()==old_stock,"Read-only source guide never mutates either actual owner stock")
	guide.queue_free();await frames();print("RESOURCE_ROUTE_REFRESH_QA checks=",tested," failures=",failed);quit(1 if failed else 0)
