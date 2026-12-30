extends SceneTree
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const V=preload("res://game/scripts/virtual_world.gd")
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Workshop=preload("res://game/scripts/independent_session.gd")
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
	var scene=controller.world
	check(scene!=null,"actual menu Start New opens world")
	if scene==null:quit(1);return
	check(await wait_for(func():return scene.worker==null and scene.world is V and scene.workshop!=null and scene.workshop.ready,45000),"new active virtual world and existing workshop ready")
	if not scene.world is V or scene.workshop==null or not scene.workshop.ready:
		controller.queue_free();await process_frame;quit(1);return
	check(scene.map.is_virtual_world and scene.map.texture.get_size()==Vector2(256,256),"new square navigation map; no planet atlas")
	check(scene.world.atlas.size()<128 and not scene.atlas_panel.catalog.is_bound(),"legacy atlas not prepared")
	var map_button:Button=scene.hud_layout._map_button
	check(map_button.get_meta("world_action","")=="World map" and map_button.get_meta("full_caption","")=="World map" and map_button.get_meta("short_caption","")=="Map" and map_button.tooltip_text=="World map" and map_button.text in ["World map","Map"],"exact responsive mobile map label and action")
	check(scene.render_window_km==12 and scene.virtual_horizon.requested.size()==36 and scene.world.side_length_m==1500000,"default hard bounded 12km render window in 1500km map")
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
	check(await wait_for(func():return not scene.camp_picker.confirm.disabled and scene.living.focus_job==null and scene.living.requested.is_empty() and scene.chunks.has(Vector2i(floori(scene.target.x/128),floori(scene.target.z/128))),45000),"real legal camp remains placeable after rebase")
	if scene.camp_picker.confirm.disabled:
		controller.queue_free();await process_frame;quit(1);return
	var chosen:Array=scene.world.geodesic(scene.world.anchor_lat,scene.world.anchor_lon,scene.target.x,-scene.target.z)
	scene._place_camp()
	check(scene.camp_picker==null and scene.workshop.camp!=null,"actual settlement established")
	if scene.camp_picker!=null:printerr("Camp blocked: ",scene.camp_picker.hint.text," sync ",scene.workshop.synchronized(0)," clock ",scene.workshop.production.clock," inventory ",scene.workshop.production.inventory_snapshot())
	if scene.workshop.camp==null:
		controller.queue_free();await process_frame;quit(1);return
	check(scene.workshop.camp.residents.size()==30 and scene.workshop.camp.point==chosen,"exact existing 30 settlers/camp location preserved")
	check(scene.workshop.production.available("oak_branch")==54,"real earlier camp material shipment unchanged")
	var cm:Array=scene.world.global_meters(chosen[0],chosen[1])
	var region:=C.region(cm[0],cm[1])
	var row:Dictionary=scene.virtual_regions.region_snapshot(region)
	check(row.get("population",-1)==30 and row.get("stocks",{}).is_empty(),"actual regional camp population with no mirrored inventory")
	scene.hud_layout._open_details()
	check(scene.hud_layout._detail_text.text.contains("of 22500") and scene.hud_layout._detail_text.text.contains("30 registered residents") and scene.hud_layout._detail_text.text.contains("render window 12 km"),"Live region status with actual camp count and equation clock")
	scene.hud_layout.close_details_if_open()
	var hud=scene.hud_layout
	check(scene.living.game_speed==1.0,"New V2 game starts at real 1× speed")
	check(hud._city_mode and hud._city_categories.size()==9,"V2 reference-style city HUD with eight construction groups and asset guide")
	hud._refresh_summary()
	check(hud._city_stats.text.contains("Population 30") and hud._city_stats.text.contains("°C"),"Actual population and camera temperature on HUD")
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
	check(scene.clock_picker.item_count==9 and scene.clock_picker.get_item_metadata(5)==5.0,"Ordered pause, 1–5×, advanced speeds")
	for i in range(1,6):
		scene.clock_picker.select(i);scene.clock_picker.item_selected.emit(i)
		check(scene.living.game_speed==float(i),"Actual time rate %dx"%i)
	hud._toggle_pause();check(scene.living.game_speed==0.0,"HUD pause controls simulation")
	hud._toggle_pause();check(scene.living.game_speed==5.0,"HUD resume restores selected speed")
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
	var food_button:Button=hud._city_categories[1]
	var food_point:=preload("res://game/scripts/physical_screen_geometry.gd").point(food_button,food_button.size*.5)
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.position=food_point;event.global_position=food_point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,false)
		await process_frame
	check(scene.build_catalog.group=="Food" and not scene.build_catalog.matches.is_empty(),"Food icon opens actual food/pasture buildings")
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
		scene.zoom=800.0;scene._camera_input_dirty=true;scene._flush_camera_input()
		check(await wait_for(func():return scene.settler_view.actors.is_empty() and scene.settler_view.v1_metrics().crowd_instances==0,30000),"far zoom retires individual/crowd models")
		check(scene.settler_view.inspection_candidates().is_empty(),"No phantom citizen picks when only population marker rendered")
		check(is_instance_valid(scene.settler_view._v1_far_label) and scene.settler_view._v1_far_label.visible and scene.settler_view._v1_far_label.text=="30 residents","far overview marker is actual population")
		scene.zoom=38.0;scene._camera_input_dirty=true;scene._flush_camera_input()
		check(await wait_for(func():return scene.settler_view.actors.size()==30 and scene.settler_view.v1_metrics().crowd_instances==0,30000),"R0/R1 rehydration after zoom back")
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
	var far:=C.to_geo(1499900.0,1499900.0)
	scene._jump(far[0],far[1])
	scene.set_render_window_km(16)
	await process_frame
	await process_frame
	check(scene.virtual_horizon.requested.size()==36,"runtime hard maximum 12km")
	var bounds:Array=scene.virtual_horizon.metrics().coarse_bounds_m
	check(bounds[2]==C.SIDE_M and bounds[3]==C.SIDE_M and bounds[2]-bounds[0]==12000.0,"far boundary exactly physical world edge")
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
	scene._queue_world_save()
	var path:="user://originfall_world_%s.json"%SEED
	check(await wait_for(func():return FileAccess.file_exists(path) and scene.workshop_save=="",60000),"actual atomic game save")
	var saved:=Workshop._read_verified_payload(path)
	check(saved.code=="payload" and saved.data.atlas==V.atlas_identity(SEED),"save identifies new virtual contract")
	if saved.code=="payload":
		var view:Dictionary=saved.data.view
		check(not C.to_meters(view.virtual_position).is_empty() and str(view.virtual_region_state.seed)==str(SEED),"canonical coordinate and equation checkpoint persisted")
		var malformed:Dictionary=saved.data.duplicate(true)
		malformed.view.virtual_position.region_id=C.REGION_COUNT*C.REGION_COUNT-1
		check(scene.workshop.load_snapshot(malformed).is_empty(),"tampered tuple rejected before applying save")
	if saved.code!="payload":
		controller.queue_free();await process_frame;quit(1);return
	controller._return_to_menu()
	await process_frame
	controller._start_world(SEED,true)
	var reopened=controller.world
	check(await wait_for(func():return reopened!=null and reopened.worker==null and reopened.world is V and reopened.workshop!=null and reopened.workshop.camp!=null and reopened.workshop_save=="",90000),"menu restore reopens same virtual game")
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
