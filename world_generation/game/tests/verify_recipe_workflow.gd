extends SceneTree
const Workflow=preload("res://game/scripts/recipe_workflow.gd")
const Catalog=preload("res://production_catalog.gd")
var checks:=0
var failed:=0
func check(value:bool,message:String)->void:
	checks+=1
	if not value:
		failed+=1;push_error(message)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var catalog=Catalog.new()
	var workflow=Workflow.new();workflow.bind(catalog)
	check(catalog.valid,"Actual production catalog validates")
	check(workflow.search("").size()==catalog.list_recipes().size(),"No catalog omissions in index")
	var count:=0
	for station in workflow.stations():
		var rows=workflow.search("","",station.id);count+=rows.size()
		for row in rows:check(row.station==station.id,"Exact workstation grouping")
	check(count==catalog.list_recipes().size(),"Workplace groups partition recipes")
	count=0
	for era in workflow.eras():
		var rows=workflow.search("",era);count+=rows.size()
		for row in rows:check(row.era==era,"Exact era grouping")
	check(count==catalog.list_recipes().size(),"Era groups partition recipes")
	var results=workflow.search("oak log firewood","Stone Age","BLD-000133")
	check(results.any(func(r):return r.id=="split_oak_log"),"Multi-token input/output search")
	check(workflow.search("unobtainium_xyz").is_empty(),"No accidental matches")
	var scene=load("res://planet_preview.tscn").instantiate();scene.enable_development_fixture_before_tree();root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline and not scene.living.ready_for_life:await create_timer(.1).timeout
	check(scene.living.ready_for_life and scene.workshop.ready,"Real scene initializes")
	if not scene.living.ready_for_life or not scene.workshop.ready:
		scene.queue_free();quit(1);return
	scene.living.game_speed=0.0
	var before:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	scene._toggle_recipe_book()
	check(scene.recipe_book.find_reference("oak log firewood",true)>0,"Real recipe panel searches by input and output")
	check(scene.recipe_book.select_reference("split_oak_log"),"Exact indexed recipe chosen")
	check(scene.recipe_book.detail.text.contains("0 / 10 available"),"Real empty inventory shortage shown")
	check(scene.recipe_book.detail.text.contains("No completed operational matching workplace"),"Absent construction blocks recipe")
	check(scene.recipe_book.gather_choices.get_selected_metadata()=="oak_log","Missing material linked")
	check(before==JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"Recipe browsing produces no stock")
	scene.recipe_book.gather_button.pressed.emit()
	deadline=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline and scene.pending_discovery:await create_timer(.05).timeout
	check(scene.gather_panel.visible and not scene.recipe_book.visible,"Guide opens actual nearby discovery")
	check(scene.gather_panel.resource_filter.get_selected_metadata()=="oak_log","Exact requested material retained")
	check(scene.gather_panel.shown.is_empty(),"Unreachable tree logs not falsely offered as loose sources")
	scene.gather_panel.resource_filter.select(0);scene.gather_panel._filter()
	check(not scene.gather_panel.shown.is_empty(),"Actual nearby loose sources present")
	if not scene.gather_panel.shown.is_empty():
		scene.gather_panel._select(0)
		var id:String=scene.gather_panel.selected_id
		var selected:Dictionary=scene.gather_panel.shown[0]
		scene.gather_panel.collect.pressed.emit();scene.gather_panel.collect.pressed.emit()
		check(scene.pending_loose==id and scene.gather_panel.collect.disabled,"Repeated request disabled while queued")
		deadline=Time.get_ticks_msec()+30000
		while Time.get_ticks_msec()<deadline and not scene.pending_loose.is_empty():await create_timer(.05).timeout
		check(scene.workshop.loose.receipts.size()==1,"Exactly one authoritative transfer receipt")
		check(scene.workshop.production.available(selected.resource_id)>0 and scene.workshop.production.available(selected.resource_id)<=mini(10,int(selected.available)),"Finite collection uses real owner quantity")
		check(scene.workshop.production.audit().get("valid",false),"Production inventory audit preserved")
	# Isolated explicit development fixture for the fulfilled workplace case.
	# It cannot change the real scene ledger; its scenario stock is labelled.
	var fixture_stock=preload("res://production_engine.gd").new(catalog)
	var fixture_build=preload("res://game/scripts/building_construction.gd").new()
	var definition:Dictionary=scene.workshop.construction.definition("BLD-000133")
	check(fixture_build.configure(scene.world,fixture_stock,{"schema_version":1,"records":[definition]},0,2),"Isolated actual workplace authority initializes")
	for resource in {"river_pebble":3,"oak_log":20,"oak_branch":4}:
		check(fixture_stock.credit_external(resource,{"river_pebble":3,"oak_log":20,"oak_branch":4}[resource],"qa:"+resource),"Labelled fixture construction supplies")
	var site:Dictionary={}
	for x in range(-8,9):
		for z in range(-8,9):
			var ll:Array=scene.world.geodesic(scene.world.anchor_lat,scene.world.anchor_lon,x*12.0,z*12.0)
			var quote:Dictionary=fixture_build.assess("BLD-000133",ll[0],ll[1],0,["wood.basic"],"Stone Age")
			if quote.ok and quote.result!="prohibited":site={"lat":ll[0],"lon":ll[1]};break
		if not site.is_empty():break
	check(not site.is_empty(),"Real terrain supports primitive workplace fixture")
	if not site.is_empty():
		var placed:Dictionary=fixture_build.place("BLD-000133",site.lat,site.lon,0,["wood.basic"],true,"Stone Age")
		check(placed.ok,"Actual building placement")
		if placed.ok:
			var instance_id:String=placed.instance.id
			for day in range(1,15):
				var result:Dictionary=fixture_build.advance_budget(day,1000)
				check(result.ok,"Actual fixture construction advancement")
				if fixture_build.is_operational(instance_id):break
			var before_start:String=JSON.stringify(fixture_stock.snapshot()).sha256_text()
			var ready:Dictionary=workflow.readiness("split_oak_log",fixture_build,fixture_stock,{"era":"Stone Age","techs":["wood.basic"]})
			check(ready.instances.size()==1 and ready.instances[0].id==instance_id and ready.instances[0].ready,"Exact completed workplace and materials permit job")
			check(before_start==JSON.stringify(fixture_stock.snapshot()).sha256_text(),"Readiness creates no job or stock")
			var started:Dictionary=fixture_build.start_recipe(instance_id,"split_oak_log",["wood.basic"],"Stone Age")
			check(started.ok,"Actual authority accepts selected workplace recipe")
			var again:Dictionary=workflow.readiness("split_oak_log",fixture_build,fixture_stock,{"era":"Stone Age","techs":["wood.basic"]})
			check(not again.instances[0].ready and again.shortages.has("oak_log"),"Reserved stock blocks duplicate production")
			check(fixture_stock.audit().valid,"Fixture reservation conservation")
	scene.queue_free();await process_frame
	print("RECIPE WORKFLOW: %d checks, %d failures"%[checks,failed])
	quit(0 if failed==0 else 1)
