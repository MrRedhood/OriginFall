extends SceneTree
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Camp=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const ManualWater=preload("res://game/scripts/city_raw_water_tanks.gd")
const WaterService=preload("res://game/scripts/local_water_service.gd")
const Market=preload("res://game/scripts/city_starter_market.gd")
const MarketStock=preload("res://game/scripts/local_basket_storage.gd")
const MarketRations=preload("res://game/scripts/city_starter_distribution.gd")
const MarketCargo=preload("res://game/scripts/city_local_haul.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
func wait_until(p:Callable,ms:int)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while not p.call() and Time.get_ticks_msec()<deadline:await create_timer(.05).timeout
	return p.call()
func center(scene,geo:Array)->bool:
	var xy:Array=scene.world.local_xy(geo[0],geo[1])
	scene.target.x=xy[0];scene.target.z=xy[1]
	scene._camera_input_dirty=true;scene._flush_camera_input()
	await process_frame
	return await wait_until(func():return scene._economy_settled(),30000)
func _initialize()->void:call_deferred("run")
func run()->void:
	root.size=Vector2i(960,600)
	var controller=Menu.instantiate();root.add_child(controller);current_scene=controller
	await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text="20261227"
	if controller.storage.save_exists(20261227):printerr("FAIL: Test requires isolated data");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	ck(scene!=null and await wait_until(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null,60000),"Actual city ready")
	if scene==null or scene.camp_picker==null:quit(1);return
	ck(is_instance_valid(scene.planning_panel) and is_instance_valid(scene.hud_layout._planning_button) and not scene.hud_layout._planning_button.visible,"Planning cannot interrupt camp arrival")
	ck(await Camp.place(self,scene),"Actual camp placement")
	scene.living.game_speed=0.0
	ck(await wait_until(func():return scene._economy_settled() and scene.settler_view.actors.size()==30 and scene.settler_view._arriving.is_empty(),90000),"Real thirty-person settled city")
	if failures:controller.queue_free();await process_frame;quit(1);return
	var w=scene.workshop
	var day:int=scene._current_game_day()
	var definition:Dictionary=w.construction.definition("BLD-000003")
	var stock:Dictionary={}
	for phase in definition.stages:
		for id in phase.materials:stock[id]=int(stock.get(id,0))+int(phase.materials[id])*4
	for id in stock:ck(w.production.credit_external(str(id),int(stock[id]),"test:planning-ui:"+str(id)),"Finite labeled site supplies")
	var placed:Dictionary={}
	var placement_reasons:Dictionary={}
	var camp:Array=w.camp.point
	# Site vegetation generation is asynchronous in actual gameplay. Wait
	# for the same authoritative assessed point, not 192 instant commands
	# which abandon each pending query before the worker can finish it.
	var placement_deadline:=Time.get_ticks_msec()+60000
	for radius in [8.0,12.0,16.0,22.0,28.0,34.0,42.0,48.0]:
		for i in 24:
			if Time.get_ticks_msec()>=placement_deadline:break
			var angle:=float(i)*TAU/24.0
			var point:Array=scene.world.geodesic(camp[0],camp[1],cos(angle)*radius,sin(angle)*radius)
			var assessed:Array=[{}]
			await wait_until(func():
				if not scene._economy_settled():return false
				assessed[0]=w.construction.assess("BLD-000003",float(point[0]),float(point[1]),day,w.current_techs(),w.current_era())
				return assessed[0].get("reason")!="site_clearance_unavailable"
			,mini(4000,maxi(0,placement_deadline-Time.get_ticks_msec())))
			var result:Dictionary=assessed[0]
			if result.get("ok",false):
				result=scene._workshop_command({"api":1,"action":"place","definition_id":"BLD-000003","lat":point[0],"lon":point[1],"orientation_deg":0,"accept_conditional":true})
				if result.get("ok",false):placed=result.instance;break
			var reason:String=str(result.get("reason","unknown"))
			placement_reasons[reason]=int(placement_reasons.get(reason,0))+1
		if not placed.is_empty() or Time.get_ticks_msec()>=placement_deadline:break
	ck(not placed.is_empty() and placed.has("tiles"),"Actual paid-requirements shelter plan for source")
	if placed.is_empty():printerr("PLANNING_SOURCE_REJECTIONS ",JSON.stringify(placement_reasons));controller.queue_free();await process_frame;quit(1);return
	var bounds:Dictionary=placed.tiles
	var geo_a:Array=scene.world.from_global_meters(float(bounds.x)+.1,float(bounds.z)+.1)
	var geo_b:Array=scene.world.from_global_meters(float(bounds.x+bounds.width)-.1,float(bounds.z+bounds.depth)-.1)
	var hud=scene.hud_layout
	ck(hud._planning_button.visible,"Actual mobile planning control after camp")
	hud._planning_button.pressed.emit();var panel=scene.planning_panel
	ck(panel.visible and not scene.virtual_benchmark.visible,"Real Plan button opens tool and shelters benchmarking UI")
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
	ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(1).encloses(panel.get_global_rect()) and panel.position.x>=200,"Compact side panel remains in bounds with camera lane")
	ck(panel._copy_first.custom_minimum_size.y*Geometry.window_from_local(panel._copy_first).y.length()>=47.5 and panel._review.custom_minimum_size.y*Geometry.window_from_local(panel._review).y.length()>=47.5,"Actual scaled mobile planning touch target sizes")
	ck(await center(scene,geo_a),"Camera moved to source first corner")
	panel._copy_first.pressed.emit()
	ck(await center(scene,geo_b),"Camera moved to opposite source corner")
	panel._copy_second.pressed.emit()
	ck(panel._layout.get("rows",[]).size()==1,"Actual camera controls capture exact single source footprint")
	if panel._layout.is_empty():controller.queue_free();await process_frame;quit(1);return
	panel._rotate.pressed.emit()
	ck(panel._rotation==90,"Real rotation control updates plan")
	var before_count:int=w.construction.instance_count(true)
	var before_stock:Dictionary=w.production.inventory_snapshot()
	var success:=false
	for radius in [18.0,28.0,42.0,60.0,78.0]:
		for i in 12:
			var angle:=float(i)*TAU/12.0
			var point:Array=scene.world.geodesic(camp[0],camp[1],cos(angle)*radius,sin(angle)*radius)
			if not await center(scene,point):continue
			panel._review.pressed.emit()
			if panel._quote.get("pending",false):await wait_until(func():return not panel._quote.get("pending",false),4000)
			if panel._quote.get("ok",false):success=true;break
		if success:break
	ck(success,"Actual reviewed legal paste destination")
	if not success:controller.queue_free();await process_frame;quit(1);return
	var rows:Array=panel._quote.rows
	ck(scene.site_footprint.current.get("blueprint",[])==rows and scene.site_footprint._strip_markers.size()>=rows.size(),"Trusted multi-footprint terrain preview rendered")
	ck(w.construction.instance_count(true)==before_count and w.production.inventory_snapshot()==before_stock,"Review never copies ownership, stock or built progress")
	var oversized:Array=[]
	for i in 25:oversized.append(rows[0])
	ck(not scene.site_footprint.show_blueprint(scene.world,oversized,scene.day) and scene.site_footprint.current.is_empty(),"Strict 24-outline cap")
	panel._review.pressed.emit()
	if panel._quote.get("pending",false):await wait_until(func():return not panel._quote.get("pending",false),4000)
	if panel._accept.visible:panel._accept.button_pressed=true
	panel._confirm.pressed.emit()
	ck(w.construction.instance_count(true)==before_count+1 and w.production.inventory_snapshot()==before_stock,"Actual paste creates one ordinary planned structure; no duplicated materials")
	ck(w.construction.get_instance(str(placed.id))==placed,"Source structure unchanged")
	ck(scene.city_journal.entries.any(func(e):return str(e.text).contains("district sites")),"Ordinary city journal records actual district plan")
	ck(scene.site_footprint.current.is_empty(),"Confirmation clears preview")
	panel._overlay_refresh.pressed.emit()
	ck(panel._overlay_cells.size()==81 and panel._overlay_summary.text.contains("9 × 9") and panel._overlay_summary.text.contains("eligible manual action") and panel._overlay_summary.text.contains("Not potable water"),"Actual bounded manual raw-water access grid, no invented supply or treatment")
	ck(scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.triangles==324 and scene.planning_coverage_mesh.samples==181,"Single actual terrain-following 81-cell world overlay with shared bounded samples")
	var overlay:Dictionary=w.planning_coverage(scene._planning_point(),"water",scene._current_game_day())
	var bad_overlay:Dictionary=overlay.duplicate(true);bad_overlay.cells.append(overlay.cells[0])
	ck(not scene.planning_coverage_mesh.show_coverage(scene.world,bad_overlay,scene.day) and not scene.planning_coverage_mesh.visible,"Oversized world overlay rejected without geometry")
	panel._overlay_refresh.pressed.emit()
	ck(scene.planning_coverage_mesh.visible,"Refresh restores only valid actual coverage")
	panel._overlay_mode.select(4);panel._overlay_mode.item_selected.emit(4)
	ck(panel._overlay_summary.text.contains("isolated") and scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.current_mode=="routes" and scene.planning_coverage_mesh.triangles==324 and scene.planning_coverage_mesh.samples==181,"Real route layer rendered with existing bounded terrain mesh and honest legend")
	var tabs:=panel.find_child("PlanningTabs",true,false) as TabContainer
	tabs.current_tab=1
	for i in 6:await process_frame
	panel._overlay_mode.select(0);panel._overlay_mode.item_selected.emit(0)
	ck(scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.current_mode=="water" and panel._overlay_mode.is_visible_in_tree() and panel._overlay_mode.custom_minimum_size.y*Geometry.window_from_local(panel._overlay_mode).y.length()>=47.5 and panel._overlay_summary.text.contains("ready at camera sites"),"Actual visible 48px manual water-access selector and real owner summary")
	panel._dated_inspected_day+=1;panel._process(0.0)
	ck(not scene.planning_coverage_mesh.visible and panel._overlay_cells.all(func(cell):return cell.color==Color("#52605d")),"Stale manual water access clears both actual displays")
	panel._overlay_mode.select(5);panel._overlay_mode.item_selected.emit(5)
	ck(panel._overlay_summary.text.contains("shared edge") and scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.current_mode=="frontage" and scene.planning_coverage_mesh.triangles==324 and scene.planning_coverage_mesh.samples==181 and panel._overlay_mode.is_visible_in_tree() and panel._overlay_mode.custom_minimum_size.y*Geometry.window_from_local(panel._overlay_mode).y.length()>=47.5,"Actual visible compact frontage layer shares bounded mesh and physical mobile touch target")
	for mode_index in [6,7]:
		panel._overlay_mode.select(mode_index);panel._overlay_mode.item_selected.emit(mode_index)
		ck(panel._overlay_summary.text.contains("capacity") and panel._overlay_summary.text.contains("cell centers") and scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.current_mode==["heat","cool"][mode_index-6] and scene.planning_coverage_mesh.triangles==324 and scene.planning_coverage_mesh.samples==181 and panel._overlay_mode.custom_minimum_size.y*Geometry.window_from_local(panel._overlay_mode).y.length()>=47.5,"Actual compact thermal range layer uses bounded world mesh and physical 48px selector")
	# A failed inspection must never leave a previously green grid visible.
	var saved_point_provider:Callable=panel._point_provider
	panel._point_provider=func():return [INF,0.0]
	panel._overlay_cells[40].color=Color("#5da88c")
	panel._overlay_refresh.pressed.emit()
	ck(not scene.planning_coverage_mesh.visible and panel._overlay_cells.all(func(cell):return cell.color==Color("#52605d")) and panel._dated_inspected_day==-1,"Rejected thermal inspection clears old colors and mesh, not just its label")
	panel._point_provider=saved_point_provider;panel._overlay_refresh.pressed.emit()
	panel._dated_inspected_day+=1;panel._process(0.0)
	ck(not scene.planning_coverage_mesh.visible and panel._overlay_summary.text.contains("Calendar changed") and panel._overlay_cells.all(func(cell):return cell.color==Color("#52605d")),"Stale dated thermal snapshot clears both displays until fresh inspection")
	panel._overlay_refresh.pressed.emit()
	panel._overlay_mode.select(8);panel._overlay_mode.item_selected.emit(8)
	ck(scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.current_mode=="housing" and scene.planning_coverage_mesh.triangles==324 and scene.planning_coverage_mesh.samples==181 and panel._overlay_summary.text.contains("current bed shortage") and panel._overlay_summary.text.contains("Residents retain their homes while eligible") and panel._overlay_summary.text.contains("absent observation does not mean a vacant home") and panel._overlay_mode.custom_minimum_size.y*Geometry.window_from_local(panel._overlay_mode).y.length()>=47.5,"Actual compact housing layer uses real live shelter capacity, honest observations, bounded mesh and 48px selector")
	panel._overlay_mode.select(9);panel._overlay_mode.item_selected.emit(9)
	ck(scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.current_mode=="condition" and scene.planning_coverage_mesh.triangles==324 and scene.planning_coverage_mesh.samples==181 and panel._overlay_summary.text.contains("not a storm forecast") and not panel._condition_picker.visible and not panel._condition_open.visible,"Actual compact condition layer shows real empty completed-site grid, no bogus damaged structures")
	panel._dated_inspected_day+=1;panel._process(0.0)
	ck(not scene.planning_coverage_mesh.visible and panel._overlay_cells.all(func(cell):return cell.color==Color("#52605d")) and not panel._condition_open.visible,"Stale condition report clears both meshes and action")
	panel._overlay_refresh.pressed.emit()
	panel._overlay_mode.select(10);panel._overlay_mode.item_selected.emit(10)
	ck(scene.planning_coverage_mesh.visible and scene.planning_coverage_mesh.current_mode=="development" and scene.planning_coverage_mesh.triangles==324 and scene.planning_coverage_mesh.samples==181 and panel._overlay_summary.text.contains("8m indicative terrain footprint") and panel._overlay_summary.text.contains("actual Build review"),"Actual compact development layer uses real terrain and bounded mesh")
	panel.close_panel()
	ck(not panel.visible and not scene.planning_coverage_mesh.visible and scene.site_footprint.current.is_empty() and panel._overlay_cells.all(func(cell):return cell.color==Color("#52605d")),"Close clears footprint, 2D coverage and mesh and restores world")
	scene._toggle_workshop();var desk=scene.construction_panel
	if is_instance_valid(scene.build_catalog):scene.build_catalog.hide()
	desk._switch_tab(1)
	for i in 6:await process_frame
	desk._maintenance_open.pressed.emit()
	for i in 6:await process_frame
	ck(desk._maintenance_box.visible and desk._maintenance_report.rows.is_empty() and desk._maintenance_select.disabled and desk._maintenance_open.custom_minimum_size.y*Geometry.window_from_local(desk._maintenance_open).y.length()>=47.5 and desk._maintenance_filter.custom_minimum_size.y*Geometry.window_from_local(desk._maintenance_filter).y.length()>=47.5,"Actual compact maintenance backlog, physical touch sizes, no fabricated worn sites or action")
	desk._switch_tab(0)
	ck(desk.select_building_definition("BLD-000031"),"Actual starter hearth placement definition")
	desk._set_review_mode(true)
	for i in 6:await process_frame
	var heat:Dictionary=Thermal.spec("BLD-000031")
	ck(not heat.is_empty() and desk._range_caption.contains(str(heat.radius_m)) and desk._range_caption.contains("planned only") and desk._site_label.text.contains("Construction does not grant service"),"Actual proposed heating radius and capacity are owner-defined, never active")
	ck(is_instance_valid(scene.site_footprint.ring) and scene.site_footprint.ring.visible and scene.site_footprint.ring.material_override.albedo_color in [Color("#ffd081cc"),Color("#ff9185cc")],"Actual planned thermal ring uses amber or prohibited red, not active green")
	ck(desk.select_building_definition(WaterService.BASIN_TYPE),"Actual starter catchment placement definition")
	desk._set_review_mode(true)
	for i in 6:await process_frame
	var water_reach:=ManualWater.manual_reach(WaterService.BASIN_TYPE)
	ck(water_reach==WaterService.REACH_M and desk._range_caption.contains("%.0f m"%water_reach) and desk._range_caption.contains("planned only") and desk._site_label.text.contains("Not potable water, pipe coverage or automatic delivery"),"Actual compact planned manual catchment reach, no 70m placeholder or network claim")
	ck(is_instance_valid(scene.site_footprint.ring) and scene.site_footprint.ring.visible and scene.site_footprint.ring.material_override.albedo_color in [Color("#ffd081cc"),Color("#ff9185cc")],"Actual catchment range preview is amber/red planned, not operating")
	if is_instance_valid(scene.site_footprint.ring) and scene.site_footprint.ring.mesh!=null:
		var extent:Vector3=scene.site_footprint.ring.mesh.get_aabb().size
		ck(absf(extent.x-water_reach*2.0)<1.0 and absf(extent.z-water_reach*2.0)<1.0,"Actual world-meter ring diameter equals twice authoritative manual radius")
	else:ck(false,"Actual manual water ring mesh")
	# Starter Market used to show no ring, despite three real bounded owner
	# distances. Inspect a paid-plan preview without constructing anything.
	var before_market:Dictionary=w.production.snapshot()
	var before_sites:Dictionary=w.construction.snapshot()
	var prior_point:Array=scene._planning_point()
	var prior_zoom:float=scene.zoom
	desk.hide();scene._open_build_category("Stores")
	var browser=scene.build_catalog
	var market_index:int=browser.matches.map(func(row):return row.id).find(Market.ID)
	ck(market_index>=0,"Actual starter market exists in ordinary Stores catalog")
	if market_index>=0:
		browser._select(market_index)
		ck(browser.info.text.contains("%.0f m manual market stock access"%MarketStock.REACH_M) and browser.info.text.contains("%.0f m of the camp"%MarketRations.REACH_M) and browser.info.text.contains("Not household service coverage"),"Actual market card labels real access and camp requirements separately")
		for i in 8:await process_frame
		var preview:Button=browser.preview
		var transform:=Geometry.window_from_local(preview)
		var box:=Rect2(transform*Vector2.ZERO,transform.basis_xform(preview.size))
		ck(box.size.x>=47.5 and box.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(box),"Market Preview remains accessible on compact device")
		var tap:=Geometry.point(preview,preview.size*.5)
		for pressed in [true,false]:
			var event:=InputEventMouseButton.new();event.position=tap;event.global_position=tap;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;root.push_input(event,false);await process_frame
		for i in 8:await process_frame
		ck(not browser.visible and desk.visible and desk._current_def==Market.ID and scene.zoom>=MarketStock.REACH_M*2.9-0.1,"Actual physical Preview click frames real market radius instead of only the tiny building")
		var cp:Array=w.camp.point
		ck(await center(scene,scene.world.geodesic(cp[0],cp[1],80.0,0.0)),"Actual proposed market site inside camp reach")
		desk._refresh_site()
		ck(desk._range_caption.contains("%.0f m manual market stock access"%MarketStock.REACH_M) and desk._site_label.text.contains("Inside communal ration reach") and desk._site_label.text.contains("%.0f m needs a paid carrier"%MarketCargo.REACH),"Market placement describes actual inside-camp eligibility and separate cargo limit")
		ck(is_instance_valid(scene.site_footprint.ring) and scene.site_footprint.ring.visible and scene.site_footprint.ring.material_override.albedo_color in [Color("#ffd081cc"),Color("#ff9185cc")],"Market access ring planned amber or prohibited red, never active green")
		if scene.site_footprint.ring.mesh!=null:
			var extent:Vector3=scene.site_footprint.ring.mesh.get_aabb().size
			ck(absf(extent.x-MarketStock.REACH_M*2.0)<1.0 and absf(extent.z-MarketStock.REACH_M*2.0)<1.0,"Actual terrain-following market ring diameter equals twice authoritative manual reach")
		else:ck(false,"Actual market ring geometry")
		root.size=Vector2i(960,600)
		for i in 8:await process_frame
		ck(await center(scene,scene.world.geodesic(cp[0],cp[1],220.0,0.0)),"Actual proposed market site outside camp reach")
		desk._refresh_site()
		ck(desk._range_caption.contains("planned only") and desk._site_label.text.contains("Outside communal ration reach") and scene.site_footprint.ring.visible,"Outside camp remains a manual-access preview, never claims ration distribution")
		root.size=Vector2i(640,320)
		for i in 8:await process_frame
	desk.hide()
	ck(not scene.site_footprint.ring.visible and w.production.snapshot()==before_market and w.construction.snapshot()==before_sites,"Closing market preview clears world range; all navigation remains read-only")
	scene.zoom=prior_zoom
	ck(await center(scene,prior_point),"Restore original planning view for independent maintenance checks")
	# Complete an actual paid source building through the live calendar;
	# no fake condition row, direct state mutation or forced repair.
	ck(scene._workshop_command({"api":1,"action":"set_crew","instance_id":str(placed.id),"workers":4}).ok,"Actual source requests ordinary willing builders")
	ck(w.production.credit_external("hazelnut",400,"test:condition-ui:rations") and w.production.credit_external("rainwater",400,"test:condition-ui:water"),"Finite explicit fixture rations for live construction")
	var target_day:int=scene._current_game_day()+4
	scene.living.request_days(4)
	var advanced:bool=await wait_until(func():return scene._current_game_day()>=target_day and scene.living.calendar_target==0 and scene._economy_settled(),150000)
	ck(advanced and w.construction.structurally_ready(str(placed.id)) and int(w.construction.get_instance(str(placed.id)).condition)<10000,"Actual completed paid source and elapsed daily wear")
	if advanced and w.construction.structurally_ready(str(placed.id)):
		hud._planning_button.pressed.emit()
		panel.find_child("PlanningTabs",true,false).current_tab=1
		panel._overlay_mode.select(9);panel._overlay_mode.item_selected.emit(9)
		for i in 6:await process_frame
		var selected:int=panel._condition_ids.find(str(placed.id))
		ck(selected>=0 and panel._condition_picker.visible and panel._condition_open.visible and panel._condition_picker.custom_minimum_size.y*Geometry.window_from_local(panel._condition_picker).y.length()>=47.5 and panel._condition_open.custom_minimum_size.y*Geometry.window_from_local(panel._condition_open).y.length()>=47.5,"Actual compact completed-site option and open-review physical touch controls")
		if selected>=0:
			panel._condition_picker.select(selected);panel._condition_picker.item_selected.emit(selected)
			var state_before:String=JSON.stringify([w.construction.snapshot(),w.production.snapshot()],"",true,true).sha256_text()
			panel._condition_open.pressed.emit()
			ck(not panel.visible and desk.visible and desk._current_instance==str(placed.id) and desk._active_tab==1 and JSON.stringify([w.construction.snapshot(),w.production.snapshot()],"",true,true).sha256_text()==state_before,"Actual site navigation opens Projects without mutation or service suspension")
			desk._repair.pressed.emit()
			ck(not desk._repair_ticket.is_empty() and desk._repair_info.text.contains("suspends operation") and w.construction.structurally_ready(str(placed.id)) and JSON.stringify([w.construction.snapshot(),w.production.snapshot()],"",true,true).sha256_text()==state_before,"Fresh explicit repair review, no click-through repair or stock mutation")
	desk.hide()
	ck(w.production.audit().valid and w.living_population()==30,"Population and production conserved")
	print("CITY_PLANNING_UI_QA checks=",checks," failures=",failures)
	controller.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
