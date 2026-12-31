extends SceneTree
const Production=preload("res://production_engine.gd")
const ITERATIONS:=400
var checks:=0
var failures:=0

func ck(ok:bool,description:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(description)

func _initialize()->void:call_deferred("run")

func run()->void:
	root.size=Vector2i(960,600)
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(20261227,false)
	scene.set_virtual_world_requested()
	root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<deadline and (scene.workshop==null or not scene.workshop.ready or scene.living==null or not scene.living.ready_for_life or scene.virtual_regions==null):
		await create_timer(.05).timeout
	ck(scene.workshop!=null and scene.workshop.ready and scene.hud_layout._city_mode,"actual virtual city stock rail ready")
	if failures:scene.queue_free();await process_frame;quit(1);return
	scene.living.game_speed=0.0
	var hud=scene.hud_layout
	var stock=scene.workshop.production
	var ids:Array=stock.catalog.resource_ids()
	# Synthetic large-inventory benchmark; no changes to actual player saves.
	var count:=0
	for id in ids:
		if stock.credit_external(str(id),1+count%5,"qa:stockcache:"+str(count)):count+=1
	ck(count==ids.size() and count>=2500,"actual production owner populated with every catalog resource")
	var owner:Dictionary={"stock":stock,"calls":0,"held_calls":0,"use_key":true}
	hud._city_inventory_provider=func()->Dictionary:
		owner.calls+=1
		return owner.stock.inventory_snapshot()
	hud._city_reserved_provider=func()->Dictionary:
		owner.held_calls+=1
		return owner.stock.reserved_stock_snapshot()
	var revision:=func()->String:
		if not owner.use_key:return ""
		return str(owner.stock.get_instance_id())+":"+str(owner.stock.economy_revision())
	# The no-revision case reproduces the pre-cache refresh behavior.
	hud._city_inventory_revision_provider=Callable()
	hud._refresh_city_stock_detail()
	var before_totals:Dictionary=hud._city_stock_totals.duplicate()
	var before_text:Dictionary={}
	for key in hud._stock_group_buttons:before_text[key]=hud._stock_group_buttons[key].text
	owner.calls=0
	var old_start:=Time.get_ticks_usec()
	for i in ITERATIONS:hud._refresh_city_stock_detail()
	var old_us:=Time.get_ticks_usec()-old_start
	var old_calls:int=owner.calls
	hud._city_inventory_revision_provider=revision
	hud._city_inventory_key=""
	owner.calls=0
	var new_start:=Time.get_ticks_usec()
	for i in ITERATIONS:hud._refresh_city_stock_detail()
	var new_us:=Time.get_ticks_usec()-new_start
	var new_calls:int=owner.calls
	ck(old_calls==ITERATIONS and new_calls==1,"unchanged owner revision projects once instead of every HUD poll")
	ck(owner.held_calls==0,"Closed detailed inventory never queries held projection")
	ck(before_totals==hud._city_stock_totals,"cached and uncached exact category totals agree")
	for key in before_text:ck(before_text[key]==hud._stock_group_buttons[key].text,"exact category caption preserved "+key)
	hud._open_stock_inventory("Timber")
	var open_text:String=hud._stock_detail.text
	ck(open_text.contains("Oak log") or open_text.to_lower().contains("oak log"),"real stock detail remains readable")
	var held_open_calls:int=owner.held_calls
	hud._stock_search.text="oak_log";hud._refresh_city_stock_detail()
	ck(hud._stock_detail.text.to_lower().contains("oak log") and not hud._stock_detail.text.to_lower().contains("maple log"),"Exact resource ID search filters selected category")
	ck(hud._stock_guide_picker.get_selected_metadata()=="oak_log" and not hud._stock_guide_button.disabled,"Exact category search exposes real stock guide target")
	ck(owner.calls==new_calls and owner.held_calls==held_open_calls,"Search changes reuse both owner projections at the same revision")
	hud._stock_search.text="not_a_real_resource";hud._refresh_city_stock_detail()
	ck(hud._stock_detail.text.contains("No resources match"),"Missing category search is explicit")
	ck(hud._stock_guide_button.disabled and hud._stock_guide_selection.is_empty(),"Empty search cannot open a stale guide target")
	hud._stock_search.text="";hud._refresh_city_stock_detail()
	hud._stock_empty.set_pressed_no_signal(true)
	hud._refresh_city_stock_detail()
	ck(owner.calls==new_calls,"category/filter changes reuse current inventory projection")
	ck(stock.credit_external("oak_log",7,"qa:stockcache:changed"),"owned stock revision changes on real credit")
	hud._refresh_city_stock_detail()
	ck(owner.calls==new_calls+1 and hud._city_inventory_cache.get("oak_log")==stock.available("oak_log"),"stock change invalidates exact snapshot")
	ck(hud._city_stock_totals==hud._stock_groups.totals(stock.inventory_snapshot()),"post-change category totals match authority")
	var replacement=Production.new(stock.catalog)
	ck(replacement.credit_external("oak_log",2,"qa:stockcache:replacement"),"second real stock owner populated")
	owner.stock=replacement;hud._refresh_city_stock_detail()
	ck(owner.calls==new_calls+2 and hud._city_inventory_cache.get("oak_log")==2,"owner identity invalidates old world inventory")
	ck(hud._stock_detail.text.to_lower().contains("oak log") and hud._stock_detail.text.contains(" •  2"),"open detail updates after owner replacement")
	owner.use_key=false
	var calls:int=owner.calls
	hud._refresh_city_stock_detail();hud._refresh_city_stock_detail()
	ck(owner.calls==calls+2,"empty revision never serves stale cached inventory")
	owner.use_key=true
	hud._stock_empty.set_pressed_no_signal(false)
	ck(replacement.reserve_inputs({"oak_log":2},"qa:stockcache:held"),"Actual entire selected resource held in escrow")
	hud._refresh_city_stock_detail()
	var held_calls:int=owner.held_calls
	ck(hud._stock_detail.text.contains("2 reserved / held") and hud._stock_detail.text.to_lower().contains("oak log  •  0") and int(hud._city_stock_totals.Timber)==0,"Held-only resource displayed without counting as available")
	for i in 20:hud._refresh_city_stock_detail()
	ck(owner.held_calls==held_calls,"Unchanged open inventory does not re-project held stock")
	ck(replacement.release_reservation("qa:stockcache:held"),"Actual held stock returned once")
	hud._refresh_city_stock_detail()
	ck(owner.held_calls==held_calls+1 and hud._stock_detail.text.contains("0 reserved / held") and int(hud._city_stock_totals.Timber)==2 and replacement.audit().valid,"Release invalidates both held and available projections")
	root.size=Vector2i(640,320)
	for frame in 8:await process_frame
	var card:Control=hud._modal_cards[hud._stock_dialog]
	var geo=preload("res://game/scripts/physical_screen_geometry.gd")
	ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(card.get_global_rect()),"Searchable stock category remains within compact screen")
	ck(hud._stock_search.size.y*geo.screen_from_local(hud._stock_search).y.length()>=47.5 and hud._stock_empty.size.y*geo.screen_from_local(hud._stock_empty).y.length()>=47.5,"Search and Show empty retain 48px real touch height")
	hud._stock_search.text="oak_log";hud._refresh_city_stock_detail()
	for frame in 8:await process_frame
	var guide_button:Button=hud._stock_guide_button
	var picker:OptionButton=hud._stock_guide_picker
	for control in [guide_button,picker]:
		var transform:Transform2D=geo.window_from_local(control)
		var box:=Rect2(transform*Vector2.ZERO,transform.basis_xform(control.size))
		ck(box.size.x>=47.5 and box.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(box),"Stock guide control remains usable at 640×320")
	var original_owner_snapshot:Dictionary=stock.snapshot()
	var replacement_snapshot:Dictionary=replacement.snapshot()
	var point:=geo.point(guide_button,guide_button.size*.5)
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;root.push_input(event,false)
	for frame in 8:await process_frame
	ck(scene.recipe_book.visible and scene.recipe_book.selected_id=="oak_log" and not hud._stock_dialog.visible,"Actual compact tap opens exact resource in world guide")
	ck(stock.snapshot()==original_owner_snapshot and replacement.snapshot()==replacement_snapshot,"Stock guide navigation is strictly read-only")
	scene.recipe_book.hide();root.size=Vector2i(960,600)
	for frame in 8:await process_frame
	hud._open_stock_inventory("Timber");hud._stock_search.text="oak_log";hud._refresh_city_stock_detail()
	for frame in 8:await process_frame
	point=geo.point(guide_button,guide_button.size*.5)
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;root.push_input(event,false)
	for frame in 8:await process_frame
	ck(scene.recipe_book.visible and scene.recipe_book.selected_id=="oak_log" and not hud._stock_dialog.visible,"Actual wide tap opens exact resource in world guide")
	print("CITY_STOCK_REFRESH_CACHE_QA checks=",checks," failures=",failures," resources=",ids.size()," iterations=",ITERATIONS," uncached_usec=",old_us," cached_usec=",new_us," uncached_snapshots=",old_calls," cached_snapshots=",new_calls," static_memory_bytes=",OS.get_static_memory_usage())
	scene.queue_free();await process_frame
	quit(1 if failures else 0)
