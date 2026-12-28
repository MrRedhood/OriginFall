extends SceneTree
const Session=preload("res://game/scripts/independent_session.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
var checks:=0
var failures:=0
func ck(v:bool,m:String)->void:
	checks+=1
	if not v:failures+=1;push_error(m)
func _initialize()->void:call_deferred("run")
func wait_boundary(scene)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		if scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.workshop.site_clearance!=null:
			return true
		await create_timer(.05).timeout
	return false
func advance(scene,days:int)->bool:
	var target:int=scene._current_game_day()+days
	scene.living.request_days(days)
	var end:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<end:
		if scene._current_game_day()>=target and scene.living.calendar_target==0 and scene.workshop.synchronized(scene._current_game_day()):return true
		await create_timer(.05).timeout
	return false
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.enable_development_fixture_before_tree();root.add_child(scene)
	ck(await wait_boundary(scene),"Actual reference preview and utility owner ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(scene.workshop.production.inventory_snapshot().is_empty(),"No initial fixture stock until explicit QA credit")
	# Actual flat clear rainy site found by previous real geography tests.
	scene._jump(-0.48476457217222,-2.10800875924686)
	await process_frame
	ck(await wait_boundary(scene),"Actual site focus authority ready")
	scene.living.game_speed=0
	if not scene.construction_panel.visible:scene._toggle_workshop()
	var panel=scene.construction_panel
	ck(panel.select_building_definition(Water.BASIN_TYPE),"Real construction panel catchment selected")
	var req:Dictionary={}
	for stage in scene.workshop.construction.definition(Water.BASIN_TYPE).stages:
		for id in stage.materials:req[id]=int(req.get(id,0))+int(stage.materials[id])
	for id in req:ck(scene.workshop.production.credit_external(id,req[id],"fixture:water-ui:"+id),"Explicit finite fixture "+id)
	# Planning can be enabled before materials exist. Explicit fixture credit
	# invalidates the previous displayed shortage quote, so review it again as
	# a player must; merely checking the enabled flag races automatic refresh.
	panel.refresh()
	var end:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and (panel._place.disabled or not panel._review_matches(panel._site_context())):
		await create_timer(.05).timeout;panel.refresh()
	ck(panel._review_matches(panel._site_context()),"Actual displayed quote includes newly credited finite fixture stock")
	ck(not panel._place.disabled,"Actual clearance/technology/site allows catchment")
	if panel._place.disabled:print(panel._site_label.text);scene.queue_free();quit(1);return
	panel._condition.button_pressed=true
	panel._place.pressed.emit()
	var rows:Array=scene.workshop.construction.list_instances()
	ck(rows.size()==1 and rows[0].definition_id==Water.BASIN_TYPE and rows[0].status=="planned","Actual UI places planned catchment")
	if rows.is_empty():scene.queue_free();quit(1);return
	var id:String=rows[0].id
	ck(await advance(scene,8),"Actual ecology and workshop calendar labor")
	ck(scene.workshop.construction.is_operational(id) and scene.workshop.water_service.basins.has(id),"Completed actual catchment registered")
	var attempts:=0
	while scene.workshop.water_service.basins.get(id,{}).get("remaining",0)<=0 and attempts<6:
		ck(await advance(scene,8),"Actual weather/calendar rain accumulation")
		attempts+=1
	ck(scene.workshop.water_service.basins.get(id,{}).get("remaining",0)>0,"Actual positive local rainfall stock")
	if not scene.workshop.water_service.basins.has(id):scene.queue_free();quit(1);return
	panel.refresh()
	ck(panel.select_building_instance(id) and panel._water_label.text.contains("Raw rainwater is not potable") and panel._collect_water.visible and not panel._collect_water.disabled,"Actual selected completed basin displays available raw water")
	var before:int=scene.workshop.water_service.basins[id].remaining
	var stock:int=scene.workshop.production.available("rainwater")
	panel._collect_water.pressed.emit()
	var quantity:=mini(10,before)
	ck(scene.workshop.production.available("rainwater")==stock+quantity and scene.workshop.water_service.basins[id].remaining==before-quantity and scene.workshop.production.available("potable_water")==0,"Actual root dispatcher click exact finite raw stock")
	ck(panel.shown_state().ok and scene.workshop.water_service.summary().conserved,"Actual UI success and conserved ledger")
	var geo:Array=scene.world.geodesic(-0.48476457217222,-2.10800875924686,500,0)
	scene._jump(geo[0],geo[1]);await process_frame
	ck(await wait_boundary(scene),"Actual remote focus ready")
	var prior:int=scene.workshop.production.available("rainwater")
	var rejected:Dictionary=scene._workshop_command({"api":1,"action":"collect_rainwater","instance_id":id,"lat":-0.48476457217222,"lon":-2.10800875924686,"units":999})
	ck(not rejected.ok and scene.workshop.production.available("rainwater")==prior,"Real root dispatcher ignores spoofed submitted coordinates")
	print("REAL_RAINWATER_UI checks=",checks," failures=",failures," collected=",quantity," day=",scene._current_game_day()," summary=",scene.workshop.water_service.summary())
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
