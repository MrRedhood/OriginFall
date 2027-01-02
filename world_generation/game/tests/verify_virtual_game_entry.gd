extends SceneTree
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const V=preload("res://game/scripts/virtual_world.gd")
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const EntryCampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Storage=preload("res://game/scripts/city_storage_catalog.gd")
const Workshop=preload("res://game/scripts/independent_session.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const CivilCalendar=preload("res://game/scripts/settlement_calendar.gd")
const CultivationPanel=preload("res://game/scripts/cultivation_panel.gd")
const SEED: int = -2026122917
var checks:=0
var failures:=0
var citizen_measurements:Dictionary={}

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)

func wait_for(condition:Callable,timeout_msec:int=30000)->bool:
	var until:=Time.get_ticks_msec()+timeout_msec
	while not condition.call() and Time.get_ticks_msec()<until:
		await create_timer(.025).timeout
	return condition.call()

func find_clay(world)->Dictionary:
	# Use real seeded river-bank grid definitions; no artificial stock receipt.
	for z in [100000.0,166666.0,250000.0,333333.0,400000.0]:
		for channel in 5:
			var phase:float=world.terrain.phase
			var center:float=(channel+0.5)*float(world.side_length_m)/5.0
			var bank:=center+sin(z*0.000047+phase+channel)*14500.0+sin(z*0.00011+phase*0.7+channel*2.0)*2500.0
			var width:=30.0+22.0*(0.5+0.5*sin(z*0.000032+channel+phase))
			for sign in [-1.0,1.0]:
				var geo:Array=world.from_global_meters(bank+sign*(width+20.0),z)
				var ij:=Loose.source_indices(world,geo[0],geo[1])
				for dz in range(-2,3):
					for dx in range(-2,3):
						var source:=Loose.geographic_source(world,ij[0]+dz,ij[1]+dx)
						if source.get("resource_id")=="alluvial_clay":return source
	return {}

func _initialize()->void:
	call_deferred("run")

func run()->void:
	root.size=Vector2i(960,600)
	var controller:=Menu.instantiate()
	root.add_child(controller)
	await process_frame
	controller.menu.show_play()
	controller.menu.seed_editor.text=str(SEED)
	if controller.storage.save_exists(SEED):
		printerr("Test seed already exists, will not modify it");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	check(scene!=null,"actual menu Start New opens world")
	if scene==null:quit(1);return
	check(await wait_for(func():return scene.worker==null and scene.world is V and scene.workshop!=null and scene.workshop.ready,45000),"new active virtual world and existing workshop ready")
	if not scene.world is V or scene.workshop==null or not scene.workshop.ready:
		controller.queue_free();await process_frame;quit(1);return
	check(scene.map.is_virtual_world and scene.map.texture.get_size()==Vector2(256,256),"new square navigation map; no planet atlas")
	check(scene.world.atlas.size()<128 and not scene.atlas_panel.catalog.is_bound(),"legacy atlas not prepared")
	var map_button:Button=scene.hud_layout._map_button
	check(map_button.get_meta("world_action","")=="World map" and map_button.get_meta("full_caption","")=="World map" and map_button.get_meta("short_caption","")=="Map" and map_button.tooltip_text=="World map" and map_button.get_meta("city_icon_only",false) and map_button.text.is_empty() and map_button.icon!=null and map_button.icon==scene.hud_layout._icon("map") and map_button.icon_alignment==HORIZONTAL_ALIGNMENT_CENTER,"Exact responsive mobile icon-only World map with unchanged action and accessible labels")
	check(scene.render_window_km==12 and scene.virtual_horizon.requested.size()==36 and scene.world.side_length_m==500000,"default hard bounded 12km render window in 500km map")
	check(scene.camp_picker!=null and scene.workshop.camp==null,"real camp placement flow, not a disconnected map demo")
	if scene.virtual_benchmark!=null and scene.virtual_benchmark.has_method("set_interaction_enabled"):
		check(not scene.virtual_benchmark.visible,"benchmark cannot intercept unconfirmed camp placement")
	check(await wait_for(func():return scene.camp_picker!=null and not scene.camp_picker.confirm.disabled and scene.chunks.size()==scene.needed_cells.size() and scene.virtual_horizon.resident.size()==36,60000),"complete near and 12km coarse terrain, legal initial camp")
	if scene.camp_picker==null or scene.camp_picker.confirm.disabled:
		controller.queue_free();await process_frame;quit(1);return
	var original_origin:Vector2i=scene.world.origin_chunk
	var absolute_nodes:Dictionary={}
	for key in scene.chunks:
		absolute_nodes[original_origin+key]=scene.chunks[key].get_instance_id()
	var start_target:Vector3=scene.target
	scene.target.x=530.0
	scene._camera_input_dirty=true
	scene._flush_camera_input()
	check(scene.virtual_rebases==1 and scene.world.origin_chunk!=original_origin and absf(scene.target.x)<128.0,"actual camera pan performs integer origin shift")
	var expected_x:=original_origin.x*128.0+530.0
	var actual_x:float=scene.world.origin_chunk.x*128.0+scene.target.x
	check(absf(expected_x-actual_x)<.001,"world camera position conserved")
	var retained:=0
	for key in scene.chunks:
		var abs_key:Vector2i=scene.world.origin_chunk+key
		if absolute_nodes.get(abs_key,-1)==scene.chunks[key].get_instance_id():retained+=1
	check(retained>0,"pan/rebase retains overlapping existing detailed mesh nodes")
	# Restore the exact legal camp preview selected by the actual site rules.
	scene._reset_camp_site()
	await process_frame
	check(await wait_for(func():return not scene.camp_picker.confirm.disabled and scene.living.focus_job==null and scene.living.requested.is_empty() and scene.chunks.has(Vector2i(floori(scene.target.x/128),floori(scene.target.z/128))) and not controller.is_loading_world(),150000),"real legal camp remains placeable after rebase and actual first-view curtain")
	if scene.camp_picker.confirm.disabled or controller.is_loading_world():
		controller.queue_free();await process_frame;quit(1);return
	var chosen:Array=scene.world.geodesic(scene.world.anchor_lat,scene.world.anchor_lon,scene.target.x,-scene.target.z)
	check(await EntryCampStart.place(self,scene),"Actual physical camp confirmation on the rebased legal point")
	check(scene.camp_picker==null and scene.workshop.camp!=null,"actual settlement established")
	if scene.camp_picker!=null:printerr("Camp blocked: ",scene.camp_picker.hint.text," sync ",scene.workshop.synchronized(0)," clock ",scene.workshop.production.clock," inventory ",scene.workshop.production.inventory_snapshot())
	if scene.workshop.camp==null:
		controller.queue_free();await process_frame;quit(1);return
	check(scene.workshop.camp.residents.size()==30 and scene.workshop.camp.point==chosen,"exact existing 30 settlers/camp location preserved")
	check(scene.workshop.production.available("oak_branch")==54,"real earlier camp material shipment unchanged")
	var cm:Array=scene.world.global_meters(chosen[0],chosen[1])
	var region:=C.region(cm[0],cm[1],scene.world.side_length_m)
	var row:Dictionary=scene.virtual_regions.region_snapshot(region)
	check(row.get("population",-1)==30 and row.get("stocks",{}).is_empty(),"actual regional camp population with no mirrored inventory")
	scene.hud_layout._open_details()
	var diagnostic:String=str(scene.hud_layout._region_status_provider.call())
	check(diagnostic.contains("of 2500") and diagnostic.contains("30 registered residents") and diagnostic.contains("render window 12 km") and scene.hud_layout._detail_text.text.contains("30") and not scene.hud_layout._detail_text.text.contains("render window"),"Exact region authority retained; normal city details hides technical counters")
	scene.hud_layout.close_details_if_open()
	scene._toggle_cultivation()
	await process_frame
	var area_ui=scene.cultivation_panel
	var area_labels:Array[String]=[]
	for index in area_ui.area_task.item_count:area_labels.append(area_ui.area_task.get_item_text(index))
	check(area_ui.area_box.visible and area_labels==["Collect wood","Collect stones","Search for seeds","Search for crops","Gather herbs","Search for domestic animals","Collect spring water","Collect salt crust","Collect gypsum","Collect native copper","Collect cassiterite","Collect kaolin clay","Collect chalcopyrite ore","Collect bornite ore","Collect chalcocite ore","Collect malachite ore","Collect azurite ore","Collect cassiterite ore","Collect gypsum ore","Collect kaolinite ore","Collect magnetite ore","Collect hematite ore","Collect goethite ore","Collect coastal beach pebbles","Collect coastal driftwood","Collect soapstone","Collect serpentinite","Collect schist","Collect quartzite","Collect laterite","Collect gneiss","Collect gabbro","Collect dolomite rock","Collect diorite","Collect conglomerate"] and CultivationPanel.AREA_ACTIONS==["wood","stone","seeds","crops","herbs","animals","spring_water","halite","gypsum_rock","native_copper","cassiterite","kaolin_clay","chalcopyrite_ore","bornite_ore","chalcocite_ore","malachite_ore","azurite_ore","cassiterite_ore","gypsum_ore","kaolinite_ore","magnetite_ore","hematite_ore","goethite_ore","coastal_beach_pebble","coastal_driftwood","soapstone","serpentinite","schist","quartzite","laterite","gneiss","gabbro","dolomite_rock","diorite","conglomerate"] and not area_ui.seed_search_button.visible,"Exact thirty-five named citizen orders preserve old and new finite mineral sources")
	area_ui.area_pick.button_pressed=true
	var area_center:Vector2=scene.camera.get_viewport().get_visible_rect().size*0.5
	var area_press:=InputEventScreenTouch.new();area_press.position=area_center;area_press.index=0;area_press.pressed=true
	check(scene._area_input(area_press) and scene._area_rect.size==Vector2i.ONE and not area_ui.area_send.disabled,"Terrain tap selects a single search cell")
	var area_drag:=InputEventScreenDrag.new();area_drag.index=0;area_drag.position=area_center+Vector2(140,40)
	scene._area_input(area_drag)
	var area_release:=InputEventScreenTouch.new();area_release.position=area_drag.position;area_release.index=0;area_release.pressed=false
	check(scene._area_input(area_release) and scene._area_rect.has_area() and scene._area_rect.get_area()<=36 and scene.site_footprint.marker.visible,"Drag draws a bounded terrain preview")
	area_ui.area_pick.button_pressed=false
	check(not scene._area_rect.has_area() and not scene.site_footprint.marker.visible and scene.workshop.area_order.is_empty(),"Cancel is read-only")
	scene._toggle_cultivation()
	var hud=scene.hud_layout
	var month_elapsed:=0.0
	var month_count:=0
	for d in 365:
		month_elapsed+=CivilCalendar.day_seconds(d)
		if CivilCalendar.date(d+1).month!=CivilCalendar.date(d).month:
			check(absf(month_elapsed-180.0)<0.0001,"Exact 3-minute month at 1x")
			month_elapsed=0.0;month_count+=1
	check(month_count==12 and CivilCalendar.date(365).year==2,"Twelve actual months per game year")
	for d in [0,50,120,210,330]:
		var sample:Dictionary=scene.world.sample(chosen[0],chosen[1],180+d)
		check(CivilCalendar.season_slot(d)==int(sample.climate.season_slot),"Calendar season matches actual regional climate")
	check(scene.workshop.research!=null and scene.workshop.research.points()==0 and scene.workshop.research.locked_building("BLD-000031").is_empty(),"Starter school needs no research points, actual construction still applies")
	check(scene.workshop.research.locked_building("BLD-910003")=="Novice Medicine" and scene.workshop.research.locked_building("BLD-000116")=="Novice Medicine","One medicine family gates both starter clinic and herbal workplace")
	check(not scene._city_research_buy("medicine_novice").ok,"No research purchase without earned points")
	check(scene.hud_layout._research_button!=null,"Central technology menu button")
	check(not scene._city_research_buy("currency_cloth").ok and not scene._city_tax_rate(10).ok,"Currency needs earned research; new tax policies are retired")
	hud._finance_button.pressed.emit()
	check(hud._finance_dialog.visible and hud._finance_reserve_apply.disabled and hud._finance_detail.text.contains("currency not invented"),"OriginCoin finance panel correctly locked in barter era")
	root.size=Vector2i(640,320)
	for frame in 8:await process_frame
	check(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(hud._modal_cards[hud._finance_dialog].get_global_rect()),"Finance panel fits compact landscape")
	hud._workforce_button.pressed.emit()
	for frame in 8:await process_frame
	check(hud._workforce_dialog.visible and not hud._finance_dialog.visible and hud._workforce_summary.text.contains("30 residents"),"Professional roster is a real citizen count and mutually exclusive mobile panel")
	check(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(hud._modal_cards[hud._workforce_dialog].get_global_rect()),"Workforce panel fits compact landscape")
	hud._workforce_search.text="this nonexistent citizen";hud._workforce_signature="";hud._refresh_workforce()
	check(hud._workforce_detail.text.contains("No residents matching"),"Profession roster search filters genuine residents")
	hud._workforce_search.text="";hud._workforce_signature=""

	hud.close_details_if_open()
	root.size=Vector2i(960,600)
	for frame in 8:await process_frame

	check(scene.city_journal!=null and scene.city_journal.entries.size()>0,"Dated lower-left settlement event journal")
	hud._journal_button.pressed.emit()
	check(hud._journal_dialog.visible and hud._journal_detail.text.contains("Year 1") and hud._journal_detail.text.contains("30 residents"),"Actual event journal modal renders dated settlement arrival")
	hud.close_details_if_open()
	hud._research_button.pressed.emit()
	check(hud._research_dialog.visible and hud._research_title.text.contains("0 points"),"Central research menu shows actual zero balance")
	check(hud._research_info.text.contains("Research progress • 0/") and not hud._research_info.text.contains("distinct technology grants") and not hud._research_info.text.contains("receipt slots"),"New settlement shows zero purchased families without internal diagnostics")
	check(hud._research_title.text.contains("+0%") and hud._research_info.text.contains("35y"),"Research menu exposes actual tier clocks and institute bonus")
	check(hud._research_status_filter.item_count==5 and hud._research_status_filter.get_item_metadata(1)=="ready","Research has actual ready/locked/done/reference status filters")
	hud._research_status_filter.select(1);hud._research_status_filter.item_selected.emit(1)
	check(hud._research_rows.is_empty() and hud._research_unlock.disabled and hud._research_info.text.contains("No research families match"),"Zero earned points correctly show no eligible paid research")
	hud._research_status_filter.select(4);hud._research_status_filter.item_selected.emit(4)
	check(hud._research_rows.size()>0 and hud._research_rows.all(func(row):return row.get("playability")=="reference_only"),"References isolated without granting research")
	hud._research_status_filter.select(0);hud._research_status_filter.item_selected.emit(0)
	var medical:=-1
	for index in hud._research_filter.item_count:
		if hud._research_filter.get_item_text(index)=="Medical":medical=index
	check(medical>=0,"Medical category is selectable")
	if medical>=0:
		hud._research_filter.select(medical);hud._research_filter.item_selected.emit(medical)
		check(hud._research_rows.size()>0 and hud._research_rows.all(func(row):return "Medical" in row.categories),"Category selection filters actual technologies")
		hud._research_filter.select(0);hud._research_filter.item_selected.emit(0)
	root.size=Vector2i(640,320)
	for frame in 8:await process_frame
	var research_card:Control=hud._modal_cards[hud._research_dialog]
	var safe_research_rect:=Rect2(Vector2.ZERO,scene.ui_root.size).grow(2)
	check(safe_research_rect.encloses(research_card.get_global_rect()),"Research panel fits compact landscape screen: "+str(research_card.get_global_rect())+" in "+str(safe_research_rect))
	var status_rect:Rect2=hud._research_status_filter.get_global_rect()
	var status_scale:Vector2=preload("res://game/scripts/physical_screen_geometry.gd").screen_from_local(hud._research_status_filter).get_scale()
	check(safe_research_rect.encloses(status_rect) and hud._research_status_filter.size.y*absf(status_scale.y)>=47.5,"New research status filter retains real 48px touch height in compact panel")
	root.size=Vector2i(960,600)
	for frame in 8:await process_frame

	var novice_index:=-1
	for i in hud._research_rows.size():
		if hud._research_rows[i].id=="medicine_novice":novice_index=i;break
	if novice_index>=0:
		hud._research_list.select(novice_index);hud._research_list.item_selected.emit(novice_index)
	check(novice_index>=0 and hud._research_info.text.contains("Earn 1 more RP") and hud._research_info.text.contains("Starter Clinic") and hud._research_unlock.disabled,"Novice Medicine group displays related buildings and refuses unavailable points")
	hud.close_details_if_open()
	var stock_before_season:Dictionary=scene.workshop.production.inventory_snapshot()
	var blocked:Dictionary=scene.workshop.command_cultivation(scene.living.ecology,{"api":1,"action":"plant_hazel"},chosen[0],chosen[1],scene._current_game_day())
	check(not blocked.ok and blocked.reason.contains("season") and scene.workshop.production.inventory_snapshot()==stock_before_season,"Out-of-season planting refuses before seed debit")
	check(scene.living.game_speed==1.0,"New V2 game starts at real 1× speed")
	check(hud._city_mode and hud._city_categories.size()==9,"V2 reference-style city HUD with eight construction groups and asset guide")
	hud._refresh_summary()
	for frame in 3:await process_frame
	check(hud._city_stats.text.contains("Population 30") and hud._city_stats.text.contains("°C") and hud._city_stat_chips.size()==3 and hud._city_stat_chips.all(func(chip):return chip.panel.visible and chip.icon.texture!=null) and hud._city_stat_chips[0].label.text=="30 Citizens" and hud._city_stat_chips[1].label.text==hud._city_stat_values[1] and hud._city_stat_chips[1].label.text.contains("°C"),"Actual visible population and camera-temperature chips, not merely hidden legacy text")
	check(hud._stock_groups.valid and hud._stock_groups.by_id.size()==scene.workshop.catalog.resource_count() and hud._stock_group_buttons.size()==12,"Every real stock resource maps to one of 12 rail categories")
	var inventory:Dictionary=scene.workshop.production.inventory_snapshot()
	hud._refresh_city_stock_detail()
	var sum:=0
	for group in hud._stock_groups.totals(inventory):sum+=int(hud._stock_groups.totals(inventory)[group])
	var exact:=0
	for id in inventory:exact+=int(inventory[id])
	check(sum==exact,"Category counters reconcile exactly to available stock ledger")
	var timber:Button=hud._stock_group_buttons["Timber"]
	for frame in 5:await process_frame
	if hud._compact_stock_mode:
		var inventory_point:=preload("res://game/scripts/physical_screen_geometry.gd").point(hud._inventory_button,hud._inventory_button.size*.5)
		for down in [true,false]:
			var open_inventory:=InputEventMouseButton.new();open_inventory.position=inventory_point;open_inventory.global_position=inventory_point;open_inventory.button_index=MOUSE_BUTTON_LEFT;open_inventory.pressed=down
			root.push_input(open_inventory,false);await process_frame
		for frame in 5:await process_frame
	var stock_point:=preload("res://game/scripts/physical_screen_geometry.gd").point(timber,timber.size*.5)
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.position=stock_point;event.global_position=stock_point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,false)
		await process_frame
	check(timber.text.contains(str(hud._stock_groups.totals(inventory)["Timber"])),"Rail displays exact timber category total")
	check(hud._stock_dialog.visible and hud._stock_detail.text.contains("Oak branch") and hud._stock_detail.text.contains("54"),"Stock icon opens actual timber inventory and exact stock")
	var owned_rows:Array=hud._stock_groups.rows("Timber",inventory,false)
	check(not owned_rows.is_empty() and owned_rows.all(func(row):return int(inventory.get(row.id,0))==row.available),"Category drill-down has exact current quantities")
	hud._stock_empty.button_pressed=true
	check(hud._stock_detail.text.contains("Maple log"),"Full category includes currently empty catalog resources")
	hud.close_details_if_open()
	check(not hud._stock_dialog.visible and scene.workshop.production.inventory_snapshot()==inventory,"Stock inspection and close never mutate inventory")
	check(scene.clock_picker.item_count==5 and scene.clock_picker.get_item_metadata(4)==5.0,"Ordered pause, 1x, 2x, 3x, 5x only")
	for i in range(1,5):
		scene.clock_picker.select(i);scene.clock_picker.item_selected.emit(i)
		var rate:float=CivilCalendar.PLAYER_SPEEDS[i]
		check(scene.living.game_speed==rate,"Actual time rate %dx"%int(rate))
	hud._toggle_pause();check(scene.living.game_speed==0.0,"HUD pause controls simulation")
	hud._toggle_pause();check(scene.living.game_speed==5.0,"HUD resume restores selected speed")
	# Geometry, menu browsing and touch checks below await different numbers of
	# real frames with/without authored assets. Pause now so the survival/
	# school oracle begins at a deterministic calendar boundary, not 5×.
	hud._toggle_pause();scene.living.city_calendar_credit=0.0
	check(scene.living.game_speed==0.0,"Pause calendar during asynchronous visual checks")
	var homes:Button=hud._city_categories[0]
	for frame in 5:await process_frame
	var home_point:=preload("res://game/scripts/physical_screen_geometry.gd").point(homes,homes.size*.5)
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.position=home_point;event.global_position=home_point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,false)
		await process_frame
	check(scene.build_catalog.visible and scene.build_catalog.group=="Homes","Home icon opens actual filtered build catalog")
	var all_homes:bool=not scene.build_catalog.matches.is_empty()
	for d in scene.build_catalog.matches:all_homes=all_homes and preload("res://game/ui/colony_art.gd").category(d)=="Homes"
	check(all_homes,"Only housing blueprints in home category")
	scene.build_catalog.open_category("Services")
	var services:Array=scene.build_catalog.matches.map(func(d):return d.id)
	check("BLD-000036" not in services and "BLD-920010" not in services,"Locked watchtower and police station hidden from starter Services menu")
	check(scene.workshop.research.locked_building("BLD-000036")=="Community Safety & Watch" and scene.workshop.research.locked_building("BLD-920010")=="Police & Public Safety","Safety buildings locked by actual research families")
	# Starter logistics must be discoverable in the ordinary unlocked mobile
	# build menu, not merely reachable via backend commands/reference gallery.
	scene.build_catalog.open_category("Stores")
	var store_ids:Array=scene.build_catalog.matches.map(func(d):return d.id)
	var yard_index:int=store_ids.find("BLD-930001");var market_index:int=store_ids.find("BLD-930002")
	check(yard_index>=0 and market_index>=0 and "BLD-000030" not in store_ids,"Starter yard and fixed market visible; later warehouse still research-locked")
	if yard_index>=0:
		scene.build_catalog._select(yard_index)
		check(not scene.build_catalog.preview.disabled and scene.build_catalog.hero.texture!=null and scene.build_catalog.info.text.contains("drag to size"),"Actual yard visual card describes adjustable paid footprint")
	if market_index>=0:
		scene.build_catalog._select(market_index)
		check(not scene.build_catalog.preview.disabled and scene.build_catalog.hero.texture!=null and scene.build_catalog.info.text.contains("7 × 6 tiles") and not scene.build_catalog.info.text.contains("drag to size"),"Actual market visual card uses fixed 7×6 footprint")
	var food_button:Button=hud._city_categories[1]
	var food_point:=preload("res://game/scripts/physical_screen_geometry.gd").point(food_button,food_button.size*.5)
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.position=food_point;event.global_position=food_point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,false)
		await process_frame
	check(scene.build_catalog.group=="Food" and not scene.build_catalog.matches.is_empty(),"Food icon opens actual food/pasture buildings")
	var browser=scene.build_catalog
	browser.all_plans.button_pressed=true
	browser.all_plans.pressed.emit()
	browser.open_category("All")
	var plan_ids:Array=browser.matches.filter(func(d):return not d.has("cell")).map(func(d):return d.id)
	check(plan_ids.size()==scene.workshop.construction.definitions().size() and scene.workshop.construction.definitions().all(func(d):return d.id in plan_ids),"All plans retains every historical definition")
	var reference_index:int=plan_ids.find("BLD-003971")
	check(reference_index>=0 and browser.matches[reference_index].get("playability")=="reference_only","Exterior-only plan is labeled reference")
	if reference_index>=0:browser._select(reference_index)
	check(browser.preview.disabled and browser.preview.text=="View only","Exterior reference cannot enter build review")
	check(not browser.research_shortcut.visible and scene._build_card_research_gate("BLD-003971").is_empty(),"A reference-only plan cannot open an operational unlock shortcut")
	browser.research_shortcut.pressed.emit()
	check(not hud._research_dialog.visible,"Hidden reference research action ignored")
	var unique_cards:Dictionary={}
	for card in browser.matches:unique_cards[card.id]=true
	check(unique_cards.size()==browser.matches.size() and unique_cards.size()>=2358,"Building and infrastructure references included once")
	print("ALL_PLANS cards=",unique_cards.size()," construction=",plan_ids.size())
	var clinic_index:=plan_ids.find("BLD-910003")
	if clinic_index>=0:browser._select(clinic_index)
	check(clinic_index>=0 and browser.preview.disabled and browser.info.text.contains("Novice Medicine"),"Locked clinic has a named research requirement and cannot be placed")
	check(browser.research_shortcut.visible and not browser.research_shortcut.disabled and not browser.preview.visible and browser._shortcut_family=="medicine_novice","Locked clinic exposes exact owner gate in the existing card-action slot")
	var before_link_research:Dictionary=scene.workshop.research.snapshot()
	var before_link_stock:Dictionary=scene.workshop.production.snapshot()
	var before_link_construction:Dictionary=scene.workshop.construction.snapshot()
	# Tampered/stale family displayed by an old card must not be dispatched.
	browser._shortcut_family="medicine_advanced";browser.research_shortcut.pressed.emit()
	check(not hud._research_dialog.visible and browser.visible and browser._shortcut_family=="medicine_novice","Stale displayed family revalidated rather than opening a different technology")
	var geo=preload("res://game/scripts/physical_screen_geometry.gd")
	for physical_size in [Vector2i(640,320),Vector2i(960,600)]:
		root.size=physical_size
		for frame in 8:await process_frame
		var control:Button=browser.research_shortcut
		var transform:Transform2D=geo.window_from_local(control)
		var box:=Rect2(transform*Vector2.ZERO,transform.basis_xform(control.size))
		check(control.visible and box.size.x>=47.5 and box.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1.0).encloses(box),"Locked card research action fully touch-sized "+str(physical_size))
		var tap:=geo.point(control,control.size*.5)
		for pressed in [true,false]:
			var event:=InputEventMouseButton.new();event.position=tap;event.global_position=tap;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;root.push_input(event,false)
			await process_frame
		for frame in 8:await process_frame
		check(hud._research_dialog.visible and hud._research_selection=="medicine_novice" and hud._research_search.text.is_empty() and hud._research_query_text()=="id:medicine_novice" and hud._research_unlock.disabled and not browser.visible and not scene.construction_panel.visible,"Physical locked-card click opens exact family without placement or spend "+str(physical_size))
		hud.close_details_if_open()
		scene._open_build_category("Services");browser.open_category("All")
		browser.all_plans.button_pressed=true;browser.all_plans.pressed.emit()
		browser.search.text="BLD-910003";browser._populate()
		check(browser.selection.get("id","")=="BLD-910003" and browser.research_shortcut.visible,"Reopen same locked card")
	# Empty search and unlocked starter cards never advertise a stale family.
	browser.search.text="no_such_building";browser._populate();browser.research_shortcut.pressed.emit()
	check(browser.selection.is_empty() and not browser.research_shortcut.visible and not hud._research_dialog.visible,"Empty category result cannot open research")
	browser.search.text="BLD-930001";browser._populate()
	check(browser.selection.get("id","")=="BLD-930001" and not browser.preview.disabled and browser.preview.visible and not browser.research_shortcut.visible,"Unlocked starter yard keeps original Preview action")
	check(not hud.open_research_family("no_such_family") and not hud._research_dialog.visible,"Unknown exact family fails closed without opening modal")
	check(scene.workshop.research.snapshot()==before_link_research and scene.workshop.production.snapshot()==before_link_stock and scene.workshop.construction.snapshot()==before_link_construction,"All card links, stale and empty actions preserve points, inventory and construction")
	browser.search.text="";browser._populate()
	browser.all_plans.button_pressed=false
	browser.all_plans.pressed.emit()
	browser.open_category("Food")
	var plot_ids:Array=scene.build_catalog.matches.map(func(d):return d.id)
	check(preload("res://game/scripts/livestock_plot_catalog.gd").IDS.all(func(id):return id not in plot_ids and not scene.workshop.construction.definition(id).is_empty()),"All twelve farm/pasture/paddock/barn types exist but locked blueprints stay hidden")
	check(preload("res://game/ui/colony_art.gd").picture("PBL-000104")!=null and preload("res://game/ui/colony_art.gd").picture("PBL-000201")!=null,"Distinct procedural livestock cards")
	var panel=scene.construction_panel
	check(panel.select_building_definition("PBL-000104"),"Explicit guide preview of locked pasture; placement remains blocked")
	panel.show();panel._set_review_mode(true)
	for frame in 8:await process_frame
	var old_records:int=scene.workshop.construction.instance_count(true)
	var drag_start:=Vector2(360,220);var drag_end:=Vector2(600,400)
	var press:=InputEventScreenTouch.new();press.index=0;press.position=drag_start;press.pressed=true
	root.push_input(press,false);await process_frame
	check(panel._plot_dragging and scene._plot_pointer==0,"Actual touch press begins plot capture")
	var drag_event:=InputEventScreenDrag.new();drag_event.index=0;drag_event.position=drag_end;drag_event.relative=drag_end-drag_start
	root.push_input(drag_event,false);await process_frame
	var changed_size:bool=panel._plot_width>10 or panel._plot_depth>10
	var release:=InputEventScreenTouch.new();release.index=0;release.position=drag_end;release.pressed=false
	root.push_input(release,false);await process_frame
	check(changed_size and not panel._plot_dragging and scene._plot_pointer==-2,"Touch stretch sizes and releases the blueprint: %sx%s; active=%s pointer=%s"%[panel._plot_width,panel._plot_depth,panel._plot_dragging,scene._plot_pointer])
	check(scene.workshop.construction.instance_count(true)==old_records,"Dragging never auto-builds or consumes stock")
	# Preserve a real prior resized/rotated draft when Android interrupts
	# a second gesture; it is only an unconfirmed placement preview.
	panel._orientation_picker.select(1);panel._select_orientation(1)
	var prior_plot:Array=[panel._plot_width,panel._plot_depth,panel._plot_geo.duplicate(),panel._plot_anchor.duplicate(),panel._orientation_deg]
	var plot_stock_before:Dictionary=scene.workshop.production.snapshot()
	var plot_sites_before:Dictionary=scene.workshop.construction.snapshot()
	press=InputEventScreenTouch.new();press.index=0;press.position=drag_start;press.pressed=true
	root.push_input(press,false);await process_frame
	check(panel._plot_dragging and scene._plot_pointer==0,"Second real terrain gesture reopens the reviewed plot")
	drag_event=InputEventScreenDrag.new();drag_event.index=0;drag_event.position=Vector2(430,260);drag_event.relative=drag_event.position-drag_start
	root.push_input(drag_event,false);await process_frame
	var extra:=InputEventScreenTouch.new();extra.index=1;extra.position=Vector2(450,245);extra.pressed=true
	root.push_input(extra,false);await process_frame
	check(not panel._plot_dragging and scene._plot_pointer==-2 and [panel._plot_width,panel._plot_depth,panel._plot_geo,panel._plot_anchor,panel._orientation_deg]==prior_plot,"Second finger cancels only the current gesture and restores prior exact dimensions, center and rotation")
	for index in [1,0]:
		var up:=InputEventScreenTouch.new();up.index=index;up.position=drag_start;up.pressed=false;root.push_input(up,false);await process_frame
	check(scene.workshop.production.snapshot()==plot_stock_before and scene.workshop.construction.snapshot()==plot_sites_before,"Interrupted gesture preserves complete stock and construction snapshots")
	# The compact landscape uses the same real physical capture. Focus
	# interruption is common on Android when switching briefly to a popup.
	root.size=Vector2i(640,320)
	for frame in 8:await process_frame
	var compact_start:=Vector2(235,135);var compact_end:=Vector2(365,225)
	var compact_press:=InputEventScreenTouch.new();compact_press.index=0;compact_press.position=compact_start;compact_press.pressed=true
	root.push_input(compact_press,false);await process_frame
	check(panel._plot_dragging and scene._plot_pointer==0,"Actual compact terrain press captures plot")
	var compact_drag:=InputEventScreenDrag.new();compact_drag.index=0;compact_drag.position=compact_end;compact_drag.relative=compact_end-compact_start
	root.push_input(compact_drag,false);await process_frame
	check(str(panel._review_card.current.get("compact_summary","")).contains("×") and not bool(panel._review_card.current.get("plan",true)),"Compact live drag shows changing dimensions and cannot confirm construction")
	scene.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	scene.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var compact_release:=InputEventScreenTouch.new();compact_release.index=0;compact_release.position=compact_end;compact_release.pressed=false
	root.push_input(compact_release,false);await process_frame
	check(not panel._plot_dragging and scene._plot_pointer==-2 and [panel._plot_width,panel._plot_depth,panel._plot_geo,panel._plot_anchor,panel._orientation_deg]==prior_plot,"Actual focus interruption restores prior draft at compact landscape")
	# Real tile owner controls every variable plot, including rectangular
	# farms and the different dry-yard bound. All bills are read-only.
	var plot_owner=scene.workshop.construction
	var cp:Array=scene.workshop.camp.point
	var start_geo:Array=scene.world.geodesic(cp[0],cp[1],100.0,100.0)
	var east_geo:Array=scene.world.geodesic(start_geo[0],start_geo[1],600.0,0.0)
	var far_geo:Array=scene.world.geodesic(start_geo[0],start_geo[1],600.0,600.0)
	for plot_spec in [["PBL-000115",1,200],["PBL-000119",1,200],["PBL-000104",10,200],["PBL-000201",10,200],["BLD-930001",2,50]]:
		var plot_id:String=plot_spec[0];var minimum:int=plot_spec[1];var maximum:int=plot_spec[2]
		check(panel.select_building_definition(plot_id) and panel.plot_drag_enabled(),"Exact resizable definition "+plot_id)
		panel._set_review_mode(true)
		check(panel.begin_plot_drag(start_geo) and panel._plot_width==minimum and panel._plot_depth==minimum and str(panel._review_card.current.get("compact_summary","")).contains("min edge"),"Minimum owner-bound visible during drag "+plot_id)
		check(panel.update_plot_drag(east_geo) and panel._plot_width==maximum and panel._plot_depth==minimum,"Independent rectangular axis clamp "+plot_id)
		check(panel.update_plot_drag(far_geo) and panel._plot_width==maximum and panel._plot_depth==maximum and str(panel._review_card.current.get("compact_summary","")).contains("max edge") and panel._site_label.text.contains("%d–%d per side"%[minimum,maximum]),"Maximum owner-bound visible during drag "+plot_id)
		var expected_bill:Dictionary={}
		var actual_definition:Dictionary=plot_owner.upgraded_placement_definition(plot_id,maximum,maximum,scene.workshop.current_techs())
		for stage in actual_definition.get("stages",[]):
			for input in stage.materials:expected_bill[input]=int(expected_bill.get(input,0))+int(stage.materials[input])
		check(panel._review_card.current.get("total_materials",{})==expected_bill and not bool(panel._review_card.current.get("plan",true)),"Actual maximum material bill, no placement authorization "+plot_id)
		panel.finish_plot_drag(far_geo)
		check(not panel._plot_dragging and panel._plot_width==maximum and panel._plot_depth==maximum,"Maximum draft retained after release "+plot_id)
		var max_draft:Array=[panel._plot_width,panel._plot_depth,panel._plot_geo.duplicate(),panel._plot_anchor.duplicate(),panel._orientation_deg]
		check(panel.begin_plot_drag(start_geo),"Start new draft from prior maximum "+plot_id)
		panel.finish_plot_drag([],true)
		check([panel._plot_width,panel._plot_depth,panel._plot_geo,panel._plot_anchor,panel._orientation_deg]==max_draft,"Cancel restores max draft, no silent reset "+plot_id)
	# Market remains a fixed owner-approved 7×6 plan, never adjustable.
	check(panel.select_building_definition("BLD-930002") and not panel.plot_drag_enabled() and not panel.begin_plot_drag(start_geo) and plot_owner.tile_footprint("BLD-930002")==Vector2i(7,6) and plot_owner.placement_definition("BLD-930002",2,2).is_empty(),"Fixed market rejects drag and resized footprint")
	check(scene.workshop.production.snapshot()==plot_stock_before and scene.workshop.construction.snapshot()==plot_sites_before,"All plot sizing and cancellation preserve exact authoritative stock/projects")
	root.size=Vector2i(960,600)
	for frame in 8:await process_frame
	panel.hide()

	hud._city_categories[-1].pressed.emit()
	check(scene.recipe_book.visible and scene.recipe_book._filtered.size()==4275,"Asset icon opens all exact registered assets")
	var assigned:=0
	var group_ids:Dictionary={}
	for group in preload("res://game/scripts/settlement_asset_categories.gd").GROUPS:
		if group=="All":continue
		scene.recipe_book._select_asset_group(group)
		for asset in scene.recipe_book._filtered:
			assigned+=1;group_ids[asset.id]=true
		check(not scene.recipe_book._filtered.is_empty(),"Asset group "+group+" has actual records")
	check(assigned==4275 and group_ids.size()==4275,"Every asset is assigned once to an icon category")
	scene.recipe_book.hide()
	for screen_size in [Vector2i(640,320),Vector2i(960,600),Vector2i(1600,720)]:
		root.size=screen_size
		for frame in 8:await process_frame
		var safe_rect:=Rect2(Vector2.ZERO,scene.ui_root.size).grow(2)
		check(safe_rect.encloses(hud._city_dock_scroll.get_global_rect()) and safe_rect.encloses(hud._city_stock_scroll.get_global_rect()) and safe_rect.encloses(hud._city_stats.get_global_rect()),"Reference-style HUD safe bounds "+str(screen_size))
		check(hud._city_stock_scroll.position.x<hud._city_stats.position.x+1 and hud._city_stock_scroll.position.y>=hud.hud_bottom,"Stocks stay on left below header")
		check(hud._city_dock_scroll.position.y>=hud._city_stock_scroll.position.y+hud._city_stock_scroll.size.y,"Icon dock separate from stock list")
	root.size=Vector2i(960,600)
	for frame in 8:await process_frame
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
		check(scene._virtual_citizen_art_ready,"V1 actual stage provides every approved citizen derivative")
		check(await wait_for(func():return scene.settler_view.actors.size()==30 and scene.settler_view._arriving.is_empty(),60000),"30 individually rendered V1 citizens arrived")
		var near:Dictionary=scene.settler_view.v1_metrics()
		citizen_measurements["near"]=near
		var picks:Array=scene.settler_view.inspection_candidates()
		check(picks.size()==30,"Actual visible citizen meshes are selectable")
		var unique:Dictionary={}
		for hit in picks:
			unique[hit.id]=true
			var profile:Dictionary=scene.profile_catalog.inspect(hit.asset,hit.id,hit.observed)
			check(profile.has("citizen_visual") and profile.instance_id==hit.id and profile.observed["Resident ID"]==hit.id,"Real resident appearance profile")
		check(unique.size()==30,"No duplicate citizen pick IDs")
		# Actual imported V1 actor integration with explicit presentation
		# fixture statuses. Separate survival test advances real daily
		# cold/hot/normal conditions; this does not mutate citizen state.
		root.size=Vector2i(640,320)
		for frame in 8:await process_frame
		var thermal_roster:Dictionary=scene.workshop.survival.render_roster()
		var thermal_state_hash:=JSON.stringify(scene.workshop.survival.snapshot()).sha256_text()
		for person in thermal_roster.people:
			person.thermal_feels="comfortable";person.need_alert=""
		var thermal_indices:Array=[]
		var thermal_pixels:Array=[]
		for index in scene.settler_view.actors:
			var actor:Node3D=scene.settler_view.actors[index]
			if index>=thermal_roster.people.size() or actor.position.distance_to(scene.target)>scene.settler_view.THERMAL_MARKER_DISTANCE:continue
			var head:Variant=scene.settler_view._status_head(actor,index)
			if not head is Vector3 or scene.camera.is_position_behind(actor.to_global(head)):continue
			var pixel:Vector2=scene.camera.unproject_position(actor.to_global(head))
			if not root.get_visible_rect().grow(-15).has_point(pixel) or thermal_pixels.any(func(p):return p.distance_to(pixel)<scene.settler_view.THERMAL_MARKER_SCREEN_GAP):continue
			thermal_indices.append(index);thermal_pixels.append(pixel)
			if thermal_indices.size()==2:break
		check(thermal_indices.size()==2,"Two actual nearby rendered citizens available for compact thermal marker check")
		if thermal_indices.size()==2:
			thermal_roster.people[thermal_indices[0]].thermal_feels="cold";thermal_roster.people[thermal_indices[1]].thermal_feels="hot"
		scene.settler_view._sync_thermal_indicators(thermal_roster.people,scene.target,38.0)
		var labels:Array=scene.settler_view._thermal_markers.values()
		check(labels.size()==2 and labels.any(func(marker):return marker.get_meta("status","")=="cold") and labels.any(func(marker):return marker.get_meta("status","")=="hot"),"Actual imported citizen actors show distinct overhead original status pictograms at compact size")
		check(labels.all(func(marker):return marker.fixed_size and marker.texture!=null and marker.texture.get_width()==48 and not marker.no_depth_test and scene.settler_view.actors.values().has(marker.get_parent())),"Actual markers follow imported citizen actors and fixed-size readability settings")
		for person in thermal_roster.people:person.thermal_feels="comfortable"
		scene.settler_view._sync_thermal_indicators(thermal_roster.people,scene.target,scene.zoom)
		check(scene.settler_view.thermal_indicator_count()==0 and JSON.stringify(scene.workshop.survival.snapshot()).sha256_text()==thermal_state_hash,"Clearing actual V1 presentation indicators is read-only")
		# Detached render-only priority fixture. Real threshold and recovery
		# behavior is exercised in the survival owner regression.
		if thermal_indices.size()==2:
			thermal_roster.people[thermal_indices[0]].thermal_feels="hot"
			thermal_roster.people[thermal_indices[0]].need_alert="thirst"
			thermal_roster.people[thermal_indices[1]].need_alert="illness"
			scene.settler_view._sync_thermal_indicators(thermal_roster.people,scene.target,38.0)
			labels=scene.settler_view._thermal_markers.values()
			check(labels.size()==2 and labels.any(func(marker):return marker.get_meta("status","")=="thirst") and labels.any(func(marker):return marker.get_meta("status","")=="illness") and not labels.any(func(marker):return marker.get_meta("status","")=="hot"),"Actual imported actor markers prioritize acute needs over temperature")
			for person in thermal_roster.people:
				person.thermal_feels="comfortable";person.need_alert=""
			scene.settler_view._sync_thermal_indicators(thermal_roster.people,scene.target,38.0)
			check(scene.settler_view.thermal_indicator_count()==0 and JSON.stringify(scene.workshop.survival.snapshot()).sha256_text()==thermal_state_hash,"Actual acute marker removal never mutates survival owner")
		root.size=Vector2i(960,600)
		for frame in 8:await process_frame
		var selected_citizen:Dictionary={}
		for hit in picks:
			var center:Vector3=hit.transform*hit.bounds.get_center()
			if scene.camera.is_position_behind(center):continue
			var point:Vector2=scene.camera.unproject_position(center)
			if not root.get_visible_rect().has_point(point):continue
			var selected:Dictionary=scene.inspect_screen(point)
			if selected.has("citizen_visual"):
				selected_citizen=selected
				scene._tap_profile(point)
				break
		check(not selected_citizen.is_empty() and scene.profile_panel.visible and scene.profile_panel.current.instance_id==selected_citizen.get("instance_id"),"Actual world tap opens specific resident profile")
		check(scene.followed_citizen_id==str(selected_citizen.get("instance_id","")) and scene.zoom<=12.0 and scene.follow_button.visible,"Actual V1 citizen tap follows the same stable identity at close zoom")
		var tracking:Dictionary=scene.settler_view.follow_sample(scene.followed_citizen_id)
		check(not tracking.is_empty() and scene.target.distance_to(tracking.position)<.05,"V1 camera targets the selected actual renderer position")
		scene._stop_citizen_follow()
		check(not scene.follow_button.visible,"V1 follow can be released cleanly")

		if scene.profile_panel.visible:scene.profile_panel.close_profile()
		check(scene.recipe_book.find_asset_reference("")==4275,"Guide contains every appearance")
		var category:OptionButton=scene.recipe_book.category_filter
		for i in category.item_count:
			if category.get_item_metadata(i)=="Citizens and species":
				category.select(i);scene.recipe_book._filter();break
		check(scene.recipe_book._filtered.size()==138,"Guide citizen category: all 138")
		check(scene.recipe_book.open_asset_reference(picks[0].asset),"Exact resident appearance guide reference")
		for screen_size in [Vector2i(640,320),Vector2i(1600,720)]:
			root.size=screen_size
			for frame in 8:await process_frame
			var card_rect:Rect2=scene.recipe_book.get_global_rect()
			check(Rect2(Vector2.ZERO,scene.ui_root.size).grow(1).encloses(card_rect) and category.visible and category.size.y>=category.custom_minimum_size.y,"Asset guide fits safe screen "+str(screen_size))
		root.size=Vector2i(960,600)
		for frame in 8:await process_frame
		scene.recipe_book.hide()
		check(near.v1_enabled and near.individual_actors==30 and near.individual_close<=4 and near.individual_triangles<=4*2200+26*650,"actual close/normal citizen triangle budget")
		scene.zoom=420.0;scene._camera_input_dirty=true;scene._flush_camera_input()
		check(await wait_for(func():return scene.settler_view.v1_metrics().crowd_instances==30 and scene.settler_view.actors.is_empty(),30000),"actual zoom-out swaps residents to crowd MultiMesh")
		var crowd:Dictionary=scene.settler_view.v1_metrics()
		citizen_measurements["crowd"]=crowd
		var crowd_picks:Array=scene.settler_view.inspection_candidates()
		var crowd_ids:Dictionary={}
		for hit in crowd_picks:crowd_ids[hit.id]=true
		check(crowd_picks.size()==30 and crowd_ids==unique,"Crowd retains exact original 30 selectable identities")
		check(crowd.crowd_triangles<=30*150 and crowd.crowd_buckets>0 and scene.workshop.camp.residents.size()==30,"crowd remains non-authoritative and within R2 budget")
		if not crowd_picks.is_empty():
			var crowd_id:String=crowd_picks[0].id
			check(scene._start_citizen_follow(crowd_id) and scene.followed_citizen_id==crowd_id,"Visible R2 resident can be followed without inventing a new identity")
			check(await wait_for(func():return not scene.settler_view.follow_sample(crowd_id).is_empty() and scene.settler_view.actors.size()==30,30000),"Following R2 resident rehydrates actual close models within budget")
			scene._stop_citizen_follow()

		scene.zoom=800.0;scene._camera_input_dirty=true;scene._flush_camera_input()
		check(await wait_for(func():return scene.settler_view.actors.is_empty() and scene.settler_view.v1_metrics().crowd_instances==0,30000),"far zoom retires individual/crowd models")
		check(scene.settler_view.inspection_candidates().is_empty(),"No phantom citizen picks when only population marker rendered")
		check(is_instance_valid(scene.settler_view._v1_far_label) and scene.settler_view._v1_far_label.visible and scene.settler_view._v1_far_label.text=="30 residents","far overview marker is actual population")
		scene.zoom=38.0;scene._camera_input_dirty=true;scene._flush_camera_input()
		check(await wait_for(func():return scene.settler_view.actors.size()==30 and scene.settler_view.v1_metrics().crowd_instances==0,30000),"R0/R1 rehydration after zoom back")
		# Explicit Performance profile keeps every existing resident
		# represented while reducing animated rigs/draw work, not simulation.
		var old_graphics:Dictionary=scene.graphics_requested.duplicate(true)
		scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
		check(await wait_for(func():
			var g:Dictionary=scene.settler_view.v1_metrics()
			return g.individual_actors==scene.settler_view.V1_PERFORMANCE_ANIMATED_LIMIT and g.crowd_instances==30-g.individual_actors and g.fallback_instances==0,30000),"Performance profile rehydrates all original thirty with capped individual rigs and exact R2")
		var low:Dictionary=scene.settler_view.v1_metrics();var low_ids:Dictionary={}
		for hit in scene.settler_view.inspection_candidates():low_ids[hit.id]=true
		check(low.visible_total==30 and low_ids==unique and low.individual_close<=4 and low.crowd_triangles<=30*150,"No resident lost in Performance tier switch")
		var chosen_id:=""
		for hit in scene.settler_view.inspection_candidates():
			if hit.observed.get("Render tier")=="R2":chosen_id=hit.id;break
		if not chosen_id.is_empty():
			check(scene._start_citizen_follow(chosen_id),"Performance crowd citizen selected by exact identity")
			check(await wait_for(func():
				return scene.settler_view.inspection_candidates().any(func(hit):return hit.id==chosen_id and hit.observed.get("Render tier") in ["R0","R1"]),30000),"Selected crowd resident promoted to actual individual under same cap")
			scene._stop_citizen_follow()
		else:check(false,"Performance crowd identities available for selection")
		scene.set_graphics_preferences(old_graphics)
		check(await wait_for(func():return scene.settler_view.actors.size()==30 and scene.settler_view.v1_metrics().fallback_instances==0,30000),"Balanced/Detail restores original animated tier after explicit Performance test")
	scene.living.game_speed=0.0
	check(await wait_for(func():return scene.workshop.synchronized(scene._current_game_day()),30000),"existing workshop boundary")
	scene.set_render_window_km(8)
	await process_frame
	await process_frame
	check(scene.virtual_horizon.requested.size()==16 and scene.virtual_horizon.resident.size()<=16,"runtime 8km selection")
	scene._toggle_map()
	check(scene.map_open and scene.map.expanded and root.disable_3d and not scene.atlas_panel.visible,"new world map never opens legacy feature atlas")
	if scene.virtual_benchmark!=null and scene.virtual_benchmark.has_method("set_interaction_enabled"):
		check(not scene.virtual_benchmark.visible,"benchmark cannot intercept expanded map controls")
	scene._toggle_map()
	check(not root.disable_3d and not scene.map_open,"3D resumes without replacing world")
	var far:=C.to_geo(499900.0,499900.0,scene.world.side_length_m)
	scene._jump(far[0],far[1])
	scene.set_render_window_km(16)
	await process_frame
	await process_frame
	check(scene.virtual_horizon.requested.size()==36,"runtime hard maximum 12km")
	var bounds:Array=scene.virtual_horizon.metrics().coarse_bounds_m
	check(bounds[2]==C.PLAY_SIDE_M and bounds[3]==C.PLAY_SIDE_M and bounds[2]-bounds[0]==12000.0,"far boundary exactly physical world edge")
	check(scene.workshop.camp.residents.size()==30 and scene.workshop.production.available("oak_branch")==54,"camera jump cannot grant or delete citizens or stock")
	check(scene._visible_region_status().contains("No registered regional population"),"Distant untouched region shows actual absence, not invented stock")
	scene._jump(chosen[0],chosen[1])
	scene.set_render_window_km(12)
	check(await wait_for(func():return scene.worker==null and scene.living.focus_job==null and scene.living.ready_for_life and scene.workshop.synchronized(scene._current_game_day()) and scene.virtual_horizon.resident.size()==36,60000),"settlement rehydrated in same game")
	scene.living.request_days(1)
	check(await wait_for(func():return scene._current_game_day()>=1 and scene.virtual_regions.day==scene._current_game_day() and scene.workshop.synchronized(scene._current_game_day()),90000),"coarse ledger and workshop advance to actual completed calendar day")
	var before_stock:Dictionary=scene.workshop.production.inventory_snapshot()
	var before:Dictionary=scene.snapshot_metrics()
	check(before.detailed_chunks<=25 and before.coarse_loaded==36 and before.render_window_km==12,"benchmark actual chunk counters")
	check(scene.workshop.safety.view().guard_count==2 and scene.workshop.safety.view().police_count==0,"Actual starting day has two guards and no unresearched police")
	check(scene._visible_region_status().contains("Public safety") and scene.workshop.safety.view().risk_permille<350,"World status displays staffing and actual theft deterrence")
	check(scene.workshop.careers.synchronized(scene._current_game_day()) and scene.workshop.careers.view().current_counts.guard==scene.workshop.safety.view().guard_count,"Career owner reflects actual staffed guard shifts")
	var roster:Dictionary=scene._city_workforce_view()
	check(roster.worked==scene.workshop.careers.view().actual_shifts.size() and roster.population==30 and roster.counts.get("Guard",0)==scene.workshop.safety.view().guard_count,"Workforce roster reconciles actual named jobs and population")
	check(scene.workshop.civic.view().visits_today==0 and scene._visible_region_status().contains("Supportive care"),"Unbuilt healthcare grants no wellbeing service")
	check(scene.workshop.water_service.staffed_assignments(scene._current_game_day()).is_empty() and scene._visible_region_status().contains("Rainwater collection: 0 active collectors"),"Unbuilt catchment grants no water collection or fake job")

	var finance:Dictionary=scene.workshop.money.view()
	check(finance.valid and not finance.active and finance.total==0 and finance.accounts==0 and finance.tax_collected==0,"Real starting guard shifts use resource economy before money research")
	check(scene._visible_region_status().contains("OriginCoin not yet researched"),"World status displays actual barter economy")
	var research_view:Dictionary=scene.workshop.research_view()
	var v2_grants:Dictionary={}
	var v2_recipes:Dictionary={}
	var v2_gates:Dictionary={}
	for family in scene.workshop.research.nodes.values():
		for grant in family.grants:v2_grants[grant]=true
		for linked_recipe in family.recipes:v2_recipes[linked_recipe.id]=true
		for linked_building in family.buildings:v2_gates[linked_building.id]=family.id
	check(research_view.grant_count==v2_grants.size() and research_view.recipe_count==v2_recipes.size(),"V2 unique grants and recipe links agree with every research family")
	check(v2_gates==scene.workshop.research.gates and research_view.gated_building_count==v2_gates.size(),"V2 research links agree with construction gate owners")
	print("ORIGINFALL_V2_LINKS grants=",v2_grants.size()," linked_recipes=",v2_recipes.size()," starter_entries=",scene.workshop.research.starter.size())
	print("ORIGINFALL_V2_RESEARCH families=",research_view.node_count," branches=",research_view.branch_count," gated_buildings=",scene.workshop.research.gates.size())
	print("ORIGINFALL_V2_BUILDINGS definitions=",scene.workshop.construction.definitions().size()," added_industry=",Industry.ROWS.size()," warehouse=",Storage.ID)
	check(scene.workshop.construction.definition(Storage.ID)==Storage.definition(Storage.ID),"Actual city contains original warehouse identity and mechanics")
	var aliases_valid:=true
	for id in Industry.ROWS:
		if scene.workshop.construction.definition(id)!=Industry.definition(id) or scene.profile_catalog.definition(id).is_empty():aliases_valid=false;break
	check(aliases_valid,"Every specialized authored identity is playable with a bound world-guide profile")
	check(research_view.catalog_valid and research_view.node_count>0 and research_view.max_nodes==20000 and research_view.max_branches==500,"Live research catalog and bounded expansion capacity")
	scene._queue_world_save()
	var path:="user://originfall_world_%s.json"%SEED
	check(await wait_for(func():return FileAccess.file_exists(path) and scene.workshop_save=="",60000),"actual atomic game save")
	var saved:=Workshop._read_verified_payload(path)
	check(saved.code=="payload" and saved.data.atlas==V.atlas_identity(SEED,C.PLAY_SIDE_M),"save identifies new virtual contract")
	if saved.code=="payload":
		var view:Dictionary=saved.data.view
		check(not C.to_meters(view.virtual_position,scene.world.side_length_m).is_empty() and str(view.virtual_region_state.seed)==str(SEED),"canonical coordinate and equation checkpoint persisted")
		check(view.has("city_journal") and view.has("city_calendar_credit") and saved.data.has("research") and saved.data.has("citizen_careers") and saved.data.has("citizen_education") and saved.data.has("citizen_money") and saved.data.has("civic_services"),"Journal, accelerated clock credit, research, careers, education, money and civic services persisted")
		var bad_research:Dictionary=saved.data.duplicate(true);bad_research.research.spent=999
		check(scene.workshop.load_snapshot(bad_research).is_empty(),"Invalid research point balance rejected atomically")
		var malformed:Dictionary=saved.data.duplicate(true)
		malformed.view.virtual_position.region_id=C.PLAY_REGION_COUNT*C.PLAY_REGION_COUNT-1
		check(scene.workshop.load_snapshot(malformed).is_empty(),"tampered tuple rejected before applying save")
		# Separate scratch authority from the real checksummed game. Grant one
		# earned RP only in this test harness to exercise the purchase entrypoint
		# without simulating 250 years; never touch the saved playable city.
		var trial=Workshop.new()
		check(trial.configure(scene.world) and not trial.load_snapshot(saved.data).is_empty(),"Independent currency trial restored from actual city save")
		if trial.camp!=null:
			trial.research.earned=1
			var trial_day:int=trial.construction.current_day()
			var unlocked:Dictionary=trial.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},trial_day)
			check(unlocked.ok and trial.research.points()==0 and trial.money.view().active and trial.money.view().total==12000 and trial.money.view().public_balance==0 and trial.money.view().private_total==0,"Real session research enables conserved trade currency, no free public or private cash")
			check(not trial.command({"api":1,"action":"research_unlock","research_id":"currency_digital"},trial_day).ok,"Cannot skip ordered currency technologies")
			var monetary_before:Dictionary=trial.money.snapshot()
			check(not trial.command({"api":1,"action":"set_origincoin_tax","percent":20},trial_day).ok and trial.money.snapshot()==monetary_before,"Public command rejects retired taxation without changing any account or tax history")
			trial.set_site_async_generation(false)
			var building_count:int=trial.construction.instance_count(true)
			var actual_site:Dictionary={}
			for dist in [20,32,48,64,80]:
				for angle_index in 24:
					var angle:=float(angle_index)*TAU/24.0
					var point:Array=scene.world.geodesic(chosen[0],chosen[1],dist*cos(angle),dist*sin(angle))
					var assessed:Dictionary=trial.construction.assess("BLD-000031",point[0],point[1],trial_day,trial.current_techs(),trial.current_era())
					if assessed.ok:actual_site={"lat":assessed.lat,"lon":assessed.lon};break
				if not actual_site.is_empty():break
			check(not actual_site.is_empty(),"Genuine cleared legal material blueprint in separate currency trial")
			if not actual_site.is_empty():
				var stock_before:Dictionary=trial.production.inventory_snapshot()
				var placed:Dictionary=trial.command({"api":1,"action":"place","definition_id":"BLD-000031","lat":actual_site.lat,"lon":actual_site.lon,"accept_conditional":true},trial_day)
				check(placed.ok and placed.get("origincoin_paid")==0 and trial.construction.instance_count(true)==building_count+1 and trial.money.snapshot()==monetary_before and trial.production.inventory_snapshot()==stock_before,"Zero-coin plan succeeds with genuine site; actual material stages remain payable and no currency or stock is silently charged")
		trial.close_site_clearance()

	if saved.code!="payload":
		controller.queue_free();await process_frame;quit(1);return
	controller._return_to_menu()
	await process_frame
	controller._start_world(SEED,true)
	await controller.await_world_instance()
	var reopened=controller.world
	check(await wait_for(func():return reopened!=null and reopened.worker==null and reopened.world is V and reopened.workshop!=null and reopened.workshop.camp!=null and reopened.workshop_save=="" and not controller.is_loading_world(),150000),"menu restore reopens same virtual game after actual first-view curtain")
	if reopened!=null and reopened.workshop!=null and reopened.workshop.camp!=null:
		reopened.living.game_speed=0.0
		var restored_point:Array=reopened.workshop.camp.point
		var distance:float=reopened.world.distance_m(restored_point[0],restored_point[1],chosen[0],chosen[1])
		var restored_stock:Dictionary=reopened.workshop.production.inventory_snapshot()
		check(distance<0.000001 and reopened.workshop.camp.residents.size()==30 and restored_stock==before_stock,"exact pre-save inventory and sub-micrometre restored camp coordinate")
		if distance>=0.000001 or restored_stock!=before_stock:printerr("Restore mismatch: distance_m=",distance," before=",before_stock," after=",restored_stock)
		check(reopened.virtual_regions.region_snapshot(region).get("population",-1)==30,"restored regional roster")
		check(reopened.render_window_km==12,"restored render setting")
		check(reopened.atlas_panel.catalog.is_bound()==false,"restore still avoids retired sphere atlas")
		check(reopened.city_journal.entries.size()>0 and reopened.workshop.research.points()==0,"Journal and research restored with the same city")
		# Explicit host-only direct clock commands must wait for the
		# post-first-view release, after the exact restored state proof above.
		check(await wait_for(func():return not reopened.living.startup_calendar_held and reopened._economy_settled(),30000),"Research test requires a completed interactive world boundary and released startup clock")
		var prior_day:int=reopened._current_game_day()
		reopened.living.city_calendar_credit=0.0
		reopened.living.game_speed=1.0
		reopened.living._process(CivilCalendar.day_seconds(prior_day)+0.001)
		reopened.living.game_speed=0.0
		check(await wait_for(func():return reopened._current_game_day()==prior_day+1 and reopened._economy_settled(),30000),"Actual paid 1× city day runs all bounded day work")
		for rate in [2.0,3.0,5.0]:
			var date_day:int=reopened._current_game_day()
			var ration_before:int=reopened.workshop.survival.total_water
			reopened.living.city_calendar_credit=0.0
			reopened.living.game_speed=rate
			reopened.living._process(CivilCalendar.day_seconds(date_day)/rate+0.001)
			reopened.living.game_speed=0.0
			check(await wait_for(func():return reopened._current_game_day()==date_day+1 and reopened._economy_settled(),30000),"Actual %d× rate purchases one fully completed shared day"%int(rate))
			check(reopened.workshop.survival.total_water==ration_before+30 and reopened.workshop.construction.current_day()==date_day+1 and reopened.workshop.survival.last_day==date_day+1,"Exactly one citizen ration and construction boundary per actual day at %d×"%int(rate))
		var paused_day:int=reopened._current_game_day()
		reopened.living._process(180.0)
		check(reopened._current_game_day()==paused_day,"Paused automatic city clock acquires no time")
		var clay:=find_clay(reopened.world)
		check(not clay.is_empty(),"Real seeded riverbank clay source")
		if not clay.is_empty():
			reopened._jump(clay.lat,clay.lon)
			check(await wait_for(func():return reopened._economy_settled() and reopened.living.focus_job==null and reopened.living.ready_for_life,30000),"Local riverbank collection boundary")
			var gathered:Dictionary=reopened.workshop.gather_loose(clay.id,clay.lat,clay.lon,reopened._current_game_day())
			check(gathered.get("ok",false) and reopened.workshop.production.available("alluvial_clay")>=3,"Actual finite clay collection for starter school")
			reopened._jump(restored_point[0],restored_point[1])
			check(await wait_for(func():return reopened._economy_settled() and reopened.living.focus_job==null and reopened.living.ready_for_life,30000),"Return to actual settlement with owned materials")
		var built:Dictionary={}
		for radius in [12.0,18.0,26.0,40.0,60.0]:
			for i in range(16):
				var p:Array=reopened.world.geodesic(restored_point[0],restored_point[1],radius*cos(i*TAU/16.0),radius*sin(i*TAU/16.0))
				# Site-oracle and focus jobs can be queued independently after a
				# rejected candidate. Let the actual bounded owners finish before
				# retrying that same candidate; never bypass real placement/clearance.
				for attempt in 3:
					if not await wait_for(func():return reopened._economy_settled() and reopened.living.focus_job==null and reopened.living.ready_for_life and reopened.workshop.site_clearance._worker==null,30000):
						built={"ok":false,"reason":"Timed out waiting for actual site/focus owner"};break
					built=reopened._workshop_command({"api":1,"action":"place","definition_id":"BLD-000031","lat":p[0],"lon":p[1],"orientation_deg":0,"accept_conditional":true})
					if built.get("ok",false):break
					if str(built.get("reason",""))!="World is preparing" and not str(built.get("vegetation",{}).get("reason","")).contains("Preparing"):break
				if built.get("ok",false):break
			if built.get("ok",false):break
		check(built.get("ok",false),"Starter school is a real legal construction order: "+str(built.get("reason",""))+" "+str(built.get("vegetation",{}).get("reason","")))
		if built.get("ok",false):
			var id:String=str(built.instance.id)
			check(reopened._workshop_command({"api":1,"action":"set_crew","instance_id":id,"workers":0}).ok,"Real school left awaiting crew")
			reopened._journal_poll_ms=-1000;reopened._city_journal_tick()
			check(reopened.city_journal.pending.get("id","")==id,"Actual awaiting-crew maroon event")
			reopened._city_journal_choice("two")
			check(reopened.workshop.construction.get_instance(id).crew==2 and reopened.city_journal.pending.is_empty(),"Player decision assigns real two-person crew")
			var target_day:int=reopened._current_game_day()+6
			reopened.living.request_days(6)
			check(await wait_for(func():return reopened._current_game_day()>=target_day and reopened._economy_settled(),90000),"Six real calendar days processed with school construction and research")
			# Separate real material-delivery and hammer shifts may take longer
			# than the historic one-day material reservation. Allow a bounded
			# additional work window without granting materials or research.
			for extra_work_day in 6:
				if reopened.workshop.construction.is_operational(id) and int(reopened.workshop.research.tier_work.starter)>0:break
				var next_day:int=reopened._current_game_day()+1
				reopened.living.request_days(1)
				if not await wait_for(func():return reopened._current_game_day()>=next_day and reopened._economy_settled(),30000):break
			check(reopened.workshop.construction.is_operational(id) and reopened.workshop.research.points()==0 and int(reopened.workshop.research.tier_work.starter)>0,"Only completed operational starter school advances the 35-year clock")
			var rp:int=reopened.workshop.research.points()
			var result:Dictionary=reopened._city_research_buy("medicine_novice")
			check(not result.ok and reopened.workshop.research.points()==rp,"Research costs cannot be paid before earning points")
			check(reopened.workshop.research.locked_building("BLD-910003")=="Novice Medicine" and reopened.workshop.research.locked_building("BLD-000116")=="Novice Medicine","Unpaid family keeps both related building gates locked")
			check(not reopened._city_research_buy("medicine_novice").ok and reopened.workshop.research.points()==rp,"Repeated refused research cannot change balance")
			check(not reopened._city_research_buy("medicine_advanced").ok,"Advanced Medicine remains gated by prerequisites and era")
			var school_cost:Dictionary=reopened.workshop.research.snapshot()
			reopened._queue_world_save()
			check(await wait_for(func():return reopened.workshop_save=="" and reopened.virtual_regions.day==reopened._current_game_day(),60000),"Save partial education progress")
			var second:=Workshop._read_verified_payload(path)
			check(second.code=="payload" and JSON.parse_string(JSON.stringify(school_cost))==second.data.research,"Exact partial education progress and point ledger saved")
			if second.code!="payload" or JSON.parse_string(JSON.stringify(school_cost))!=second.data.research:printerr("Research save status: ",reopened.workshop.save_status," expected: ",school_cost," saved: ",second.get("data",{}).get("research",{}))
			var loaded:Dictionary=reopened.workshop._restore_validated(second.data)
			check(not loaded.is_empty() and JSON.stringify(loaded.research.snapshot())==JSON.stringify(school_cost),"Research ownership and point ledger round-trip")
			if loaded.is_empty() or JSON.stringify(loaded.research.snapshot())!=JSON.stringify(school_cost):printerr("Research restore: ",loaded.is_empty()," expected: ",school_cost)
			# Actual Standard opening provisions are finite but now last 30
			# days. Preserve the ordinary menu/settlement and paid-school
			# proofs above, then explicitly run through their real remaining
			# ration horizon plus the historical 14-day shortage challenge.
			# No fixture deletion/reservation or invented mortality.
			var reserve:Dictionary=reopened.workshop.survival.ration_reserve_view()
			var accessible:Dictionary=reopened.workshop.construction.accessible_starter_rations()
			reserve.food+=int(accessible.get("hazelnut",0));reserve.water+=int(accessible.get("rainwater",0))
			var live_count:int=int(reserve.population)
			check(live_count==30 and reserve.food>=0 and reserve.water>=0,"Actual remaining Standard food/water and thirty named citizens before crisis")
			var remaining_days:int=ceili(float(maxi(int(reserve.food),int(reserve.water)))/maxi(1,live_count))
			reopened.living.request_days(remaining_days+14)
			check(await wait_for(func():return reopened.workshop.extinct() and reopened._economy_settled(),180000),"Real unsupplied settlement depletes finite provisions and reaches zero living citizens")
			if reopened.workshop.extinct():
				check(await wait_for(func():return reopened.virtual_regions.day==reopened._current_game_day() and reopened._sync_city_population(),30000),"Region mortality reconciled")
				reopened._journal_poll_ms=-1000;reopened._city_journal_tick()
				var actual_deaths:Array=reopened.workshop.survival.report_since(-1).filter(func(event):return event.has("cause"))
				check(actual_deaths.size()==30 and actual_deaths.all(func(event):return not str(event.name).is_empty() and not str(event.cause).is_empty()),"All actual citizen deaths have names and causes")
				check(reopened.workshop.construction.workforce_snapshot().capacity==0 and reopened.workshop.living_population()==0,"No living workforce or HUD population after extinction")
				check(reopened.virtual_regions.region_snapshot(region).population==0 and reopened.city_journal.entries.any(func(e):return str(e.text).contains("died:")),"Regional count and dated death journal reflect actual deaths")
				check(not reopened._calendar_gate(reopened._current_game_day()),"Extinction is terminal for new simulation days")
				reopened._queue_world_save()
				check(await wait_for(func():return reopened.workshop_save=="",30000),"Extinct world saved")
				var final_save:=Workshop._read_verified_payload(path)
				var final_restored:Dictionary=reopened.workshop._restore_validated(final_save.data) if final_save.code=="payload" else {}
				check(not final_restored.is_empty() and final_restored.survival.living_count()==0 and final_restored.construction.crew_capacity()==0 and final_restored.safety.last_day==reopened._current_game_day() and final_restored.money.view().valid and final_restored.money.view().accounts==0 and final_restored.money.view().total==0,"Death, safety and money state remain exact through actual checksummed save restoration")

	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
		# A checksummed legacy metadata fixture must be protected, not
		# interpreted as the new virtual world or overwritten.
		controller._return_to_menu();await process_frame
		const OLD_SEED:int=-2026122918
		var old_path:="user://originfall_world_%s.json"%OLD_SEED
		if not FileAccess.file_exists(old_path):
			var payload:=JSON.stringify({"world_seed":str(OLD_SEED),"atlas":"archived-sphere"})
			var F:=FileAccess.open(old_path,FileAccess.WRITE)
			F.store_string(JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}));F.close()
			var original:=FileAccess.get_sha256(old_path)
			controller._start_world(OLD_SEED,true)
			await controller.await_world_instance()
			var archived=controller.world
			check(await wait_for(func():return archived.worker==null and archived.label.text.contains("full recovery build"),30000),"V1 explicitly directs archived save to recovery build")
			check(FileAccess.get_sha256(old_path)==original and archived.world.atlas.is_empty(),"legacy save bytes protected, no implicit migration")
			controller._return_to_menu();await process_frame
			DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))
		else:check(false,"legacy test fixture collision; no existing save touched")
	print("VIRTUAL_GAME_ENTRY_QA checks=",checks," failures=",failures," retained_detail_nodes=",retained," metrics=",JSON.stringify(before)," citizen_measurements=",JSON.stringify(citizen_measurements))
	controller.queue_free()
	await process_frame
	# Only own newly-created test fixture files, never game/source content.
	for name in [path,path+".prev","user://originfall_world_%s.menu.json"%SEED]:
		if FileAccess.file_exists(name):DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
	quit(0 if failures==0 else 1)
