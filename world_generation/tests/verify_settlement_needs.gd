extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const WorkshopPanel=preload("res://game/scripts/construction_panel.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var anchor_height:=10.0
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var radius:=892062058.076
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(lat:float,lon:float)->Array:return [lon*radius,-lat*radius]
var checks:=0
var failures:=0
var defs:Dictionary
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func frames(n:int=5)->void:
	for i in n:await process_frame
func wait_boundary(scene)->bool:
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline:
		if scene.worker==null and scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.workshop.site_clearance!=null:return true
		await create_timer(.05).timeout
	return false
func click(button:Control)->void:
	var point:=Geometry.point(button,button.size*.5)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
		root.push_input(e,false)
	await frames()
func same(a,b)->String:return JSON.stringify([a.snapshot(),b.snapshot()]).sha256_text()
func owner_checks()->void:
	defs=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var catalog:=Catalog.new()
	var p:=Production.new(catalog)
	var c:=Construction.new()
	var world:=FixtureWorld.new()
	ck(c.configure(world,p,defs,0,2),"Explicit fixture owner configured with canonical definitions")
	ck(c.settlement_needs_snapshot().matches==0,"No fictitious needs when no projects or jobs")
	for i in 20:
		ck(c.place("BLD-000001",0.0,float(i)*40/world.radius,0,[],false,"Stone Age").ok,"Actual fixture project "+str(i))
	var state:=same(c,p)
	var v:=c.settlement_needs_snapshot()
	ck(v.matches==20 and v.projects==20 and v.attention==20 and v.rows.size()==16,"Exact count beyond bounded 16 visible rows")
	ck(v.rows[0].id=="BUILD-00000001" and v.rows[0].missing[0].id=="river_pebble" and v.rows[0].missing[0].units==6,"Stable stage shortage amount and order")
	ck(v.rows[1].missing[0].units==6,"Shortages independent per stage, not added as awarded stock")
	ck(same(c,p)==state,"No ledger or project changes by projection")
	v.rows[0].missing[0].units=999
	ck(c.settlement_needs_snapshot().rows[0].missing[0].units==6,"Returned view is a copy")
	ck(c.settlement_needs_snapshot(0).rows.is_empty() and not c.settlement_needs_snapshot(17).ok,"Bounded output limits")
	ck(p.credit_external("river_pebble",6,"qa:stage-stock"),"Explicit fixture stock")
	v=c.settlement_needs_snapshot()
	ck(v.attention==18 and v.rows[0].title=="Awaiting crew","Real stock resolves first stage shortages; projects without crew still flagged")
	ck(c.advance_budget(1,1).pending and not c.settlement_needs_snapshot().ok,"No partial-step view misrepresented as completed state")
	while c.pending_work():c.advance_budget(1,100)
	ck(c.settlement_needs_snapshot().attention>=18,"Committed stage progress reconciles shortages")
	# Separate real construction/production owner fixture with canonical
	# workstation and input ledger. No grant to the actual scene.
	p=Production.new(catalog);c=Construction.new()
	ck(c.configure(world,p,defs,0,2),"Independent recipe fixture")
	for key in {"river_pebble":6,"oak_branch":8,"oak_log":1000}:
		ck(p.credit_external(key,{"river_pebble":6,"oak_branch":8,"oak_log":1000}[key],"qa:recipe:"+key),"Labelled recipe inputs")
	for i in 2:ck(c.place("BLD-000133",0.0,40*float(i)/world.radius,0,["wood.basic"],true,"Stone Age").ok,"Real work yard")
	for day in range(1,12):c.advance_budget(day,1000)
	ck(c.is_operational("BUILD-00000001") and c.is_operational("BUILD-00000002"),"Both actual working stations complete")
	var started:=c.start_recipe("BUILD-00000001","split_oak_log",["wood.basic"],"Stone Age")
	ck(started.ok and p.set_workers(started.job_id,0),"Actual job paused by explicit fixture crew command")
	v=c.settlement_needs_snapshot()
	ck(v.production==1 and v.attention==1 and v.rows[0].title=="Production paused: no crew","Zero workers actual queued job")
	for i in 30:
		var next:=c.start_recipe("BUILD-00000002","split_oak_log",["wood.basic"],"Stone Age")
		ck(next.ok and c.cancel_recipe(next.job_id).ok,"Actual completed cancellation history fixture")
	ck(not p.workshop_jobs_view(24).rows.any(func(j):return j.id==started.job_id),"Old active job lies beyond recent history")
	ck(c.settlement_needs_snapshot().rows[0].id==started.job_id,"Needs query scans active jobs only, not recent history")
	var ui:=WorkshopPanel.new();root.add_child(ui)
	ck(ui.bind(c,p,func():return {"lat":0.0,"lon":0.0,"day":c.current_day(),"era":"Stone Age","techs":["wood.basic"]}),"Real workshop panel binds actual owner")
	state=same(c,p)
	ck(ui.focus_queue_item("job",started.job_id) and ui._active_tab==2 and ui.shown_state().job==started.job_id,"Exact old active job navigates into actual Craft controls")
	ck(ui._jobs.size()<=24 and same(c,p)==state,"No expanded history or resource mutation")
	ui.refresh();ck(ui.shown_state().job==started.job_id,"Old active job selection persists real refresh")
	ck(p.credit_external("green_firewood",Production.MAX_STOCK,"qa:output-cap") and p.set_workers(started.job_id,1),"Explicit capacity fixture")
	p.advance_budget(8,1000)
	v=c.settlement_needs_snapshot()
	ck(v.production==1 and v.rows[0].title=="Output stock limit reached" and p.audit().valid,"Real output-blocked job, reserved inputs conserved")
	ck(c.cancel_recipe(started.job_id).ok and c.settlement_needs_snapshot().production==0,"Cancelled job removed from live queue")
	ck(not ui.focus_queue_item("job",started.job_id),"No stale cancelled-job navigation")
	ui.queue_free();await frames()
func run()->void:
	await owner_checks()
	Input.use_accumulated_input=false
	root.size=Vector2i(960,600)
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.enable_development_fixture_before_tree()
	root.add_child(scene)
	ck(await wait_boundary(scene),"Actual independent world ready")
	if failures:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	scene._jump(-0.48476457217222,-2.10800875924686)
	ck(await wait_boundary(scene),"Actual suitable rain barrel site")
	scene.living.game_speed=0
	scene._toggle_workshop()
	var panel=scene.construction_panel
	ck(panel.select_building_definition(Water.BASIN_TYPE),"Select real rainwater catchment")
	var deadline:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline and (panel._place.disabled or not panel._review_matches(panel._site_context())):
		await create_timer(.05).timeout;panel.refresh()
	ck(not panel._place.disabled and panel._review_matches(panel._site_context()),"Real placement assessment without materials")
	if panel._place.disabled:scene.queue_free();quit(1);return
	panel._condition.button_pressed=true;panel._place.pressed.emit()
	var receipt:Array=scene.workshop.construction.list_instances()
	ck(receipt.size()==1 and receipt[0].status=="planned","Genuine planned catchment, no stock grant")
	if receipt.is_empty():scene.queue_free();quit(1);return
	var item_id:String=receipt[0].id
	panel.hide()
	var hud=scene.hud_layout
	var owner=scene.workshop.construction
	var prod=scene.workshop.production
	var before:=same(owner,prod)
	for physical in [Vector2i(640,320),Vector2i(960,600),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=physical;await frames()
		hud._refresh_needs();await frames()
		var deadline_ui:=Time.get_ticks_msec()+30000
		while not scene._settlement_needs_view().get("ok",false) and Time.get_ticks_msec()<deadline_ui:
			await create_timer(.05).timeout
		hud._refresh_needs();await frames()
		ck(hud._needs_button.text=="Needs 1","Actual live shortage badge")
		var btn:Rect2=hud._needs_button.get_global_rect()
		var physical_scale:=Geometry.screen_from_local(hud._needs_button)
		ck(btn.size.y*physical_scale.y.length()>=47.5 and btn.size.x*physical_scale.x.length()>=47.5,"Needs tap has at least 48 physical pixels")
		ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(1).encloses(btn),"Needs touch button inside visible viewport "+str(physical))
		for b in [hud._map_button,hud._status_button,hud._menu]:
			if is_instance_valid(b) and b.visible:ck(not btn.intersects(b.get_global_rect()),"No overlap with existing header control")
		await click(hud._needs_button)
		ck(hud._needs_dialog.visible and hud._needs_panel.rows.size()==1,"Actual physical click opens one genuine queue row "+str(physical))
		var modal:Control=hud._modal_cards[hud._needs_dialog]
		ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(1).encloses(modal.get_global_rect()),"Needs scroll modal bounded "+str(physical))
		if hud._needs_panel.rows.is_empty():quit(1);return
		var b:Button=hud._needs_panel.rows[0]
		var scale:=Geometry.screen_from_local(b)
		ck(b.size.y*scale.y.length()>=47.5 and b.size.x*scale.x.length()>=47.5,"Queue action has at least 48 physical pixels")
		hud._needs_panel._scroll.ensure_control_visible(b);await frames()
		await click(b)
		ck(not hud._needs_dialog.visible and panel.visible and panel._active_tab==1 and panel.shown_state().instance==item_id,"Real needs action navigates exact current project without placement")
		panel.hide();await frames()
	ck(same(owner,prod)==before,"All physical navigation leaves authority and stock unchanged")
	ck(not scene._open_needs_target("stale-owner","project",item_id),"Stale world owner links rejected")
	# Actual owner cancellation changes summary without dismissing shortage.
	ck(scene._workshop_command({"api":1,"action":"cancel","instance_id":item_id}).ok,"Real cancellation")
	hud._refresh_needs()
	ck(hud._needs_button.text=="Needs" and scene._settlement_needs_view().matches==0,"Committed cancellation automatically resolves badge")
	print("SETTLEMENT_NEEDS checks=",checks," failures=",failures)
	scene.queue_free();await frames();quit(1 if failures else 0)
