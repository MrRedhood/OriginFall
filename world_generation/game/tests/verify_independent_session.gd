extends SceneTree
const Session=preload("res://game/scripts/independent_session.gd")
var fail:=0
var tested:=0
func check(v:bool,label:String)->void:
	tested+=1
	if not v:fail+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();scene.enable_development_fixture_before_tree();root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline and not scene.living.ready_for_life:await create_timer(.1).timeout
	check(scene.living.ready_for_life and scene.workshop.ready,"Actual scene workshop/life initialized")
	if not scene.workshop.ready or not scene.living.ready_for_life:scene.queue_free();quit(1);return
	check(scene.workshop.production.inventory_snapshot().is_empty(),"No synthetic starting stock in actual game preview")
	var gather_end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<gather_end and (scene.chunks.size()<25 or scene.workshop.gathering==null):await create_timer(.1).timeout
	scene._queue_nearest_tree()
	var receipt_end:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<receipt_end and not scene.pending_gather.is_empty():await create_timer(.05).timeout
	check(scene.workshop.gathering!=null and scene.workshop.gathering.receipts.size()==1 and not scene.workshop.production.inventory_snapshot().is_empty(),"Actual player tree harvest credits finite inventory")
	if scene.workshop.gathering.receipts.size()==1:print("ACTUAL HARVEST ",scene.workshop.gathering.receipts.values()[0])
	scene.pending_discovery=true
	var gather_ui_end:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<gather_ui_end and scene.pending_discovery:await create_timer(.05).timeout
	check(scene.gather_panel.visible and not scene.gather_panel.rows.is_empty(),"Actual nearby source discovery panel opens")
	if not scene.gather_panel.rows.is_empty():
		scene.gather_panel._select(0)
		var selected:String=scene.gather_panel.selected_id
		scene.gather_panel.collect_requested.emit(selected)
		var loose_end:=Time.get_ticks_msec()+20000
		while Time.get_ticks_msec()<loose_end and not scene.pending_loose.is_empty():await create_timer(.05).timeout
		check(scene.workshop.loose.receipts.size()==1,"Actual loose source UI commits one finite receipt")
		if scene.workshop.loose.receipts.size()==1:print("ACTUAL LOOSE ",scene.workshop.loose.receipts.values()[0])
	scene.gather_panel.hide()


	scene._toggle_recipe_book()
	check(scene.recipe_book.visible,"Actual recipe guide opens")
	check(scene.recipe_book.find_reference("oak log")>0 and scene.recipe_book.select_reference("oak_log"),"Catalog resource page selectable")
	check(scene.recipe_book.detail.text.contains("Temperate") and scene.recipe_book.detail.text.contains("Uses"),"Exact source/use shown")
	check(scene.recipe_book.find_reference("flatbread",true)>0,"Search actual validated recipes")
	scene.recipe_book.hide()
	# Pause the normal real-time clock while asserting a specific day-0
	# placement. A pending genuine ecology tick must still finish normally.
	scene.living.game_speed=0.0
	var boundary_deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<boundary_deadline and (not scene.living._at_boundary() or not scene.workshop.synchronized(scene._current_game_day())):
		await create_timer(.03).timeout
	check(scene.living._at_boundary() and scene.workshop.synchronized(scene._current_game_day()),"Actual site assessment begins at safe simulation boundary")
	scene._toggle_workshop()
	check(scene.construction_panel.visible,"Actual build/craft overlay")
	var stock_hash:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	check(scene.construction_panel.select_stock("maple_log"),"Actual gathered maple stock selectable")
	scene.construction_panel._stock_reference.emit_signal("pressed")
	check(scene.recipe_book.visible and not scene.construction_panel.visible and scene.recipe_book.selected_id=="maple_log" and scene.recipe_book.detail.text.contains("Uses"),"Actual stock button opens exact canonical resource guide")
	check(stock_hash==JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"Stock reference creates or consumes nothing")
	scene._toggle_workshop()
	var c=scene.workshop.construction
	var context:Dictionary=scene._workshop_context()
	var site:Dictionary={}
	# The finite tree just harvested is an actual candidate. Wait for the
	# same asynchronous survey used by the player; never bypass its gate.
	var candidates:Array=[]
	if scene.workshop.gathering.receipts.size()==1:
		var receipt:Dictionary=scene.workshop.gathering.receipts.values()[0]
		var loc:Dictionary=scene.living.ecology.plant_locations.get(receipt.source_id,{})
		if not loc.is_empty():candidates.append([loc.lat,loc.lon])
	for x in range(-8,9):
		for z in range(-8,9):candidates.append(scene.world.geodesic(scene.world.anchor_lat,scene.world.anchor_lon,x*12.0,z*12.0))
	for ll in candidates:
		var q:Dictionary=c.assess("BLD-000001",ll[0],ll[1],0,Session.TECHS,Session.ERA)
		var survey_deadline:=Time.get_ticks_msec()+3000
		while q.get("reason")=="site_clearance_unavailable" and (str(q.get("vegetation",{}).get("reason","")).begins_with("Preparing") or q.get("vegetation",{}).get("reason")=="Wait for authoritative plant state and game calendar") and Time.get_ticks_msec()<survey_deadline:
			await create_timer(.03).timeout
			q=c.assess("BLD-000001",ll[0],ll[1],0,Session.TECHS,Session.ERA)
		if q.get("ok",false) and q.get("result")!="prohibited":site={"lat":ll[0],"lon":ll[1]};break
	check(not site.is_empty(),"Real atlas supports a shelter placement")
	if site.is_empty():scene.queue_free();quit(1);return
	var d:Dictionary=c.definition("BLD-000001")
	var req:Dictionary={}
	for stage in d.stages:
		for id in stage.materials:req[id]=int(req.get(id,0))+int(stage.materials[id])
	# Explicit test-only stock receipt; never a player/UI grant.
	for id in req:check(scene.workshop.production.credit_external(id,req[id],"fixture:"+id),"Fixture "+id)
	var placed:Dictionary=scene.workshop.command({"api":1,"action":"place","definition_id":"BLD-000001","lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	check(placed.get("ok",false),"Actual placement accepted via versioned command")
	if not placed.get("ok",false):print(placed);scene.queue_free();quit(1);return
	var build_id:String=placed.instance.id
	check(scene.workshop.command({"api":1,"action":"set_crew","instance_id":build_id,"workers":2},0).get("ok",false),"Assigned development crew")
	scene.living.request_days(4)
	var end:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<end and (scene.living.calendar_target>0 or scene.workshop.construction.current_day()<4):await create_timer(.08).timeout
	check(scene.workshop.construction.current_day()>=4 and scene.workshop.production.clock>=96,"Shared game calendar")
	check(scene.workshop.construction.get_instance(build_id).status=="complete","Real staged shelter completed")
	check(scene.workshop.production.audit().get("valid",false),"Conserved stock")
	end=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<end and scene.building_presenter.view_snapshot().meshes.is_empty():await create_timer(.08).timeout
	check(scene.building_presenter.view_snapshot().meshes.has(build_id),"Actual exterior loaded and displayed")
	var path="user://originfall_independent_test.json"
	check(scene.workshop.save(scene.living.ecology,path),"Combined atomic save")
	var good:Dictionary=scene.workshop.snapshot(scene.living.ecology)
	var broken:Dictionary=good.duplicate(true);broken.production.clock=-1
	var prior=scene.workshop.production
	check(scene.workshop.load_snapshot(broken).is_empty() and scene.workshop.production==prior,"Invalid save rejected without swapping owner")
	var restored:Dictionary=scene.workshop.restore_file(path)
	check(not restored.is_empty() and scene.living.apply_independent_restore(restored),"Validated combined restore")
	check(scene.workshop.construction.get_instance(build_id).status=="complete" and scene.workshop.production.audit().get("valid",false),"Building and stock preserved")
	check(scene.workshop.gathering.receipts.size()==1 and scene.workshop.gather_serial==1,"Natural source receipt survives combined save/load")
	check(scene.workshop.loose.clock==scene.workshop.construction.current_day() and scene.workshop.loose.receipts.size()==1,"Loose-source daily advancement and combined receipt preserved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("INDEPENDENT QA tests=",tested," failed=",fail," day=",scene.workshop.construction.current_day()," construction=",build_id)
	scene.queue_free();await process_frame;await process_frame;quit(1 if fail else 0)
