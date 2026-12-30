extends "res://game/tests/verify_city_citizen_survival.gd"
const LEGACY="res://tests/fixtures/production_catalog_787.json"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Reference=preload("res://game/scripts/recipe_reference_status.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const AdobePlans=preload("res://game/scripts/city_adobe_material_plans.gd")

func advance_stock(stock,target:int,budget:int)->bool:
	for i in 10000:
		var r:Dictionary=stock.advance_budget(target,budget)
		if not r.get("ok",true):return false
		if r.complete:return true
	return false

func compare(raw:Dictionary)->Dictionary:
	var a:=raw.duplicate(true);a.erase("catalog_digest");return a

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();var prior=Catalog.new(LEGACY)
	check(catalog.valid and prior.valid and catalog.accepts_save_digest(prior.digest),"Exact 787 historical catalog accepted")
	var adobe_release=Catalog.new("res://tests/fixtures/production_catalog_789.json")
	check(prior.resource_count()==2532 and prior.list_recipes().size()==787 and adobe_release.resource_count()==2534 and adobe_release.list_recipes().size()==789 and catalog.accepts_save_digest(adobe_release.digest),"Exact intermediate release has exactly two genuine adobe material resource and recipe additions")
	for id in prior.resource_ids():check(catalog.resource(id)==prior.resource(id),"Prior resource unchanged "+id)
	for r in prior.list_recipes():check(catalog.recipe(r.id)==r,"Prior recipe unchanged "+r.id)
	var old_food:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/city_food_stock_rev12.json"))
	var old_ordinary:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/city_ordinary_stock.json"))
	var source=Production.new(prior)
	var old_rows:Array=[old_food.recipes[0],old_ordinary.recipes[0]]
	for i in old_rows.size():
		var r:Dictionary=old_rows[i]
		for ingredient in r.inputs:check(source.credit_external(ingredient,int(r.inputs[ingredient]),"fixture:old:%d:%s"%[i,ingredient]),"Finite actual old ingredient")
		check(source.start(r.id,"prior:"+str(i),r.workstation,[r.tech],1,r.era,"station:prior:"+str(i)),"Real prior active work")
	check(not source.advance_budget(1,1).complete,"Prior partially processed hour")
	var migrated=Production.new(catalog)
	check(migrated.restore(JSON.parse_string(JSON.stringify(source.snapshot()))) and compare(migrated.snapshot())==compare(source.snapshot()),"Exact previous food/ordinary pending work restored")
	check(advance_stock(source,100,1) and advance_stock(migrated,100,37) and compare(migrated.snapshot())==compare(source.snapshot()) and migrated.audit().valid,"Exact resumed 787 state under different budgets")
	var world:=VWorld.new();var session:=Session.new()
	check(world.configure_virtual(99331,1500000,4,12) and session.configure(world),"Actual V2 construction owner")
	if not session.ready:quit(1);return
	var mix:Dictionary=catalog.recipe("prepare_adobe_mix");var brick:Dictionary=catalog.recipe("cure_adobe_brick")
	check(not mix.is_empty() and not brick.is_empty() and mix.workstation=="BLD-000251" and brick.workstation=="BLD-000271" and mix.tech=="masonry.adobe" and brick.tech==mix.tech and mix.era=="Neolithic" and brick.era==mix.era,"Exact reviewed two manufacturing stations and technology")
	check(not session.construction.definition(mix.workstation).is_empty() and Reference.describe(mix,session.construction).is_empty() and not session.construction.definition(brick.workstation).is_empty() and Reference.describe(brick,session.construction).is_empty(),"Actual defined unblocked construction stations")
	for id in ["BLD-000012","BLD-000015"]:
		var d:Dictionary=session.construction.definition(id);var plan:=AdobePlans.choice_for(d)
		var batches:=5 if id=="BLD-000012" else 10
		check(not plan.is_empty() and int(plan.chosen.get("adobe_brick",-1))==12*batches and int(plan.stage_index)==1,"Exact optional downstream brick plan for "+id)
		if not plan.is_empty():
			check(int(plan.original.get("alluvial_clay",0))<=10*batches and int(plan.original.get("river_sand",0))<=4*batches,"No hidden raw material reduction through conversion")
	var route_model:=Supply.new(prior)
	for id in mix.inputs:
		check(not route_model.source_routes(id,12,true).is_empty(),"Finite real source route for "+id)
	for id in ["adobe_mix","adobe_brick"]:
		check(catalog.has_resource(id) and not catalog.save_resource_allowed(prior.digest,id),"Historical digest forbids new adobe stock")
	check(not catalog.save_recipe_allowed(prior.digest,mix.id) and not catalog.save_recipe_allowed(prior.digest,brick.id),"Historical digest forbids new recipe jobs")
	var stock=Production.new(catalog)
	for id in mix.inputs:check(stock.credit_external(id,int(mix.inputs[id])*15,"fixture:owned:"+id),"Explicit finite raw stock for fifteen batches "+id)
	check(not stock.start(mix.id,"too_early",mix.workstation,[mix.tech],1,"Stone Age","mix") and not stock.start(mix.id,"no_tech",mix.workstation,[],1,mix.era,"mix"),"Era and construction research gate enforced")
	var hour:=0
	for i in 15:
		var m_id:="mix:"+str(i);var b_id:="brick:"+str(i)
		check(stock.start(mix.id,m_id,mix.workstation,[mix.tech],2,mix.era,"mix"),"Queue finite preparation "+str(i))
		var elapsed:=maxi(int(mix.min_hours),ceili(float(mix.labor_hours)/2.0));hour+=elapsed
		check(advance_stock(stock,hour,1) and stock.available("adobe_mix")==int(mix.outputs.adobe_mix),"Actual complete finite adobe mix")
		check(stock.start(brick.id,b_id,brick.workstation,[brick.tech],2,brick.era,"brick") and stock.available("adobe_mix")==0,"Reserve exactly one finished mix batch, no stock duplication")
		var current:=12*i
		check(stock.available("adobe_brick")==current,"No instantaneous bricks")
		elapsed=maxi(int(brick.min_hours),ceili(float(brick.labor_hours)/2.0))
		check(advance_stock(stock,hour+elapsed-1,37) and stock.available("adobe_brick")==current,"Curing minimum time cannot be skipped")
		hour+=elapsed
		check(advance_stock(stock,hour,1) and stock.available("adobe_brick")==12*(i+1) and stock.audit().valid,"Finite cured brick stock and exact receipt")
		if i==4:check(stock.available("adobe_brick")==60,"Exact five-batch first optional house plan")
		if i==9:check(stock.available("adobe_brick")==120,"Exact ten-batch second optional house plan")
	for id in mix.inputs:check(stock.available(id)==0,"All fifteen batch input stocks actually consumed")
	check(stock.available("adobe_brick")==180 and stock.available("adobe_mix")==0,"Only exact 180 finished units, no remaining intermediate")
	var peer=Production.new(catalog)
	check(peer.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))) and peer.snapshot()==stock.snapshot(),"Exact finished manufacturing receipt replay")
	var forged:Dictionary=stock.snapshot();forged.catalog_digest=prior.digest
	check(not Production.new(catalog).restore(forged),"Old catalog cannot claim later adobe work or stock")
	var sample=setup(20.0,{"rainwater":30,"adobe_mix":10,"adobe_brick":10})
	check("adobe_mix" not in sample.survival._food_ids and "adobe_brick" not in sample.survival._food_ids,"Construction stock is never edible")
	var day:=tick(sample,1)
	check(day.food==0 and sample.stock.available("adobe_mix")==10 and sample.stock.available("adobe_brick")==10,"Actual ration accounting leaves all construction stock alone")
	print("CITY_ADOBE_MATERIAL_CATALOG_QA checks=",tested," failures=",failed," completed_bricks=",stock.available("adobe_brick")," elapsed_hours=",hour)
	quit(1 if failed else 0)
