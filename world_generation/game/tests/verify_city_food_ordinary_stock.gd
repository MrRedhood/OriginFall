extends "res://game/tests/verify_city_citizen_survival.gd"
const LEGACY="res://tests/fixtures/production_catalog_742.json"
const FOOD="res://game/data/city_food_stock_rev12.json"
const ORDINARY="res://game/data/city_ordinary_stock.json"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Reference=preload("res://game/scripts/recipe_reference_status.gd")
const ORCHARD:=["peach_pit","plum_pit","apricot_pit","cherry_pit","orange_seed","lemon_seed","lime_seed","pomegranate_seed","mango_seed"]

func advance_stock(stock,target:int,budget:int)->bool:
	for i in 10000:
		var r:Dictionary=stock.advance_budget(target,budget)
		if not r.get("ok",true):return false
		if r.complete:return true
	return false

func compare(raw:Dictionary)->Dictionary:
	var a:=raw.duplicate(true);a.erase("catalog_digest");return a

func route_graph(c,owner,revision:int)->Dictionary:
	var supply:=Supply.new(c)
	var routes:Dictionary={}
	for id in c.resource_ids():
		for row in supply.source_routes(id,revision,true):
			if row.kind!="opening_stock":routes[id]=str(row.kind);break
	var changed:=true
	while changed:
		changed=false
		for id in c.resource_ids():
			if routes.has(id):continue
			for r in c.recipes_for_output(id):
				if owner.definition(r.workstation).is_empty() or not Reference.describe(r,owner).is_empty():continue
				if r.inputs.keys().all(func(key):return routes.has(key)):
					routes[id]=str(r.id);changed=true;break
	return routes

func linked_chain(producer:String,consumer:String,prior_routes:Dictionary)->void:
	var raw:Dictionary=catalog.recipe(producer);var dish:Dictionary=catalog.recipe(consumer)
	check(not raw.is_empty() and not dish.is_empty(),"Exact linked precursor and consumer")
	if raw.is_empty() or dish.is_empty():return
	var stock:=Production.new(catalog)
	var intermediate:String=raw.outputs.keys()[0]
	check(dish.inputs.has(intermediate) and int(dish.inputs[intermediate])<=int(raw.outputs[intermediate]),"One real precursor batch supplies consumer")
	for id in raw.inputs:check(prior_routes.has(id) and stock.credit_external(id,int(raw.inputs[id]),"fixture:precursor:"+id),"Finite upstream precursor ingredient")
	check(stock.start(raw.id,"precursor",raw.workstation,[raw.tech],int(raw.max_workers),raw.era,"station:precursor"),"Actual precursor recipe")
	var duration:=maxi(int(raw.min_hours),ceili(float(raw.labor_hours)/float(raw.max_workers)))
	check(advance_stock(stock,duration,1) and stock.available(intermediate)==int(raw.outputs[intermediate]),"Actual precursor stock ready")
	for id in dish.inputs:
		if id==intermediate:continue
		check(prior_routes.has(id) and stock.credit_external(id,int(dish.inputs[id]),"fixture:consumer:"+id),"Finite other consumer ingredient")
	check(stock.start(dish.id,"consumer",dish.workstation,[dish.tech],int(dish.max_workers),dish.era,"station:consumer"),"Real new consumer allocates exact prepared ingredient")
	duration+=maxi(int(dish.min_hours),ceili(float(dish.labor_hours)/float(dish.max_workers)))
	check(advance_stock(stock,duration,1) and stock.job("consumer").status=="completed" and stock.available(intermediate)==int(raw.outputs[intermediate])-int(dish.inputs[intermediate]) and stock.audit().valid,"Real ordered chain and no duplicated input")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();var prior=Catalog.new(LEGACY)
	var food:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FOOD));var ordinary:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ORDINARY))
	check(catalog.valid and prior.valid and catalog.accepts_save_digest(prior.digest),"Exact previous 742 release accepted")
	var food_release=Catalog.new("res://tests/fixtures/production_catalog_787.json")
	check(prior.resource_count()==2478 and prior.list_recipes().size()==742 and food.recipes.size()==33 and food.visuals.size()==32 and food.edible.size()==30 and ordinary.recipes.size()==12 and food_release.resource_count()==2532 and food_release.list_recipes().size()==787 and catalog.accepts_save_digest(food_release.digest),"Exactly approved historical food/ordinary/orchard additions")
	for id in prior.resource_ids():check(catalog.resource(id)==prior.resource(id),"Prior resource preserved "+id)
	for row in prior.list_recipes():check(catalog.recipe(row.id)==row,"Prior recipe unchanged "+row.id)
	var world:=VWorld.new();var session:=Session.new()
	check(world.configure_virtual(554433,1500000,4,12) and session.configure(world),"Actual V2 rev12 construction owner")
	if not session.ready:quit(1);return
	var prior_routes:=route_graph(prior,session.construction,12)
	check(prior_routes.size()>=434,"Strict actual prior source and unblocked station closure")
	var previous_food:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/city_prepared_dishes_rev11.json"))
	var previous_apparel:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/city_apparel_stock.json"))
	var source=Production.new(prior)
	var previous_rows:Array=[previous_food.recipes[0],previous_apparel.recipes[0]]
	for i in previous_rows.size():
		var r:Dictionary=previous_rows[i]
		for id in r.inputs:check(source.credit_external(id,int(r.inputs[id]),"fixture:prior:%d:%s"%[i,id]),"Finite prior ingredient")
		check(source.start(r.id,"prior:"+str(i),r.workstation,[r.tech],1,r.era,"station:prior:"+str(i)),"Actual 742 pending recipe")
	check(not source.advance_budget(1,1).complete,"Prior partially applied hour")
	var migrated=Production.new(catalog)
	check(migrated.restore(JSON.parse_string(JSON.stringify(source.snapshot()))) and compare(migrated.snapshot())==compare(source.snapshot()),"Exact prior pending food/apparel restored")
	check(advance_stock(source,100,1) and advance_stock(migrated,100,37) and compare(migrated.snapshot())==compare(source.snapshot()) and migrated.audit().valid,"Exact resumed 742 work under distinct budgets")
	# Test actual startup routes, then add each new output only after verifying
	# the matching recipe and prior prerequisites. No assumed new input grants.
	var routes:=prior_routes.duplicate()
	var sample=setup(20.0,{"rainwater":30})
	var food_units:=0;var ordinary_units:=0
	for cohort in [food,ordinary]:
		for row in cohort.recipes:
			var r:Dictionary=catalog.recipe(row.id);var id:String=r.outputs.keys()[0]
			var edible:bool=id in food.edible
			check(r==row and not prior.has_resource(id) and not catalog.save_recipe_allowed(prior.digest,r.id) and not catalog.save_resource_allowed(prior.digest,id),"Exact new recipe, old digest cannot claim it")
			check(not session.construction.definition(r.workstation).is_empty() and Reference.describe(r,session.construction).is_empty(),"Actual station without blockers "+str(r.workstation))
			check(r.inputs.keys().all(func(key):return routes.has(key)),"All exact inputs reachable through real ordered route")
			check((id in sample.survival._food_ids)==edible,"Explicit edible game stock only")
			var stock=Production.new(catalog)
			for ingredient in r.inputs:check(stock.credit_external(ingredient,int(r.inputs[ingredient]),"fixture:"+ingredient),"Finite audited fixture ingredient")
			check(not stock.start(r.id,"no-tech",r.workstation,[],1,r.era,"station") and not stock.start(r.id,"wrong-station","none",[r.tech],1,r.era,"station"),"Knowledge and exact station enforced")
			check(stock.start(r.id,"work",r.workstation,[r.tech],int(r.max_workers),r.era,"station") and stock.available(id)==0,"Paid recipe queues with no instant output")
			var forged:Dictionary=stock.snapshot();forged.catalog_digest=prior.digest
			check(not Production.new(catalog).restore(forged),"Historical digest rejects new job")
			var hours:=maxi(int(r.min_hours),ceili(float(r.labor_hours)/float(r.max_workers)))
			check(advance_stock(stock,hours,1) and stock.job("work").status=="completed" and stock.available(id)==int(r.outputs[id]) and stock.audit().valid,"Exact finite completed output")
			routes[id]=str(r.id)
			check(sample.stock.credit_external(id,stock.available(id),"fixture:owned:"+id),"Explicit QA owned prepared stock")
			if edible:food_units+=stock.available(id)
			elif ordinary.resources.has(id):ordinary_units+=stock.available(id)
	# Exact ordered inter-recipe chains using real precursor outputs rather
	# than injecting the new ingredient resource as a fixture.
	for name in ["dish_puttu","dish_idiyappam","dish_patishapta","dish_modak"]:
		linked_chain("prepare_rice_flour","prepare_"+name,prior_routes)
	linked_chain("prepare_wheat_fresh_noodles","prepare_wheat_dry_noodles",prior_routes)
	linked_chain("prepare_wheat_fresh_noodles","prepare_dish_northeastern_thukpa",prior_routes)
	for id in ORCHARD:
		check(catalog.has_resource(id) and not prior.has_resource(id) and not catalog.save_resource_allowed(prior.digest,id) and catalog.recipes_for_output(id).is_empty() and id not in sample.survival._food_ids,"Exact orchard propagule, no instant seed recipe or ration")
		check(sample.stock.credit_external(id,2,"fixture:seed:"+id),"Finite orchard seed stock")
	var before:Dictionary=sample.stock.inventory_snapshot()
	var day:=tick(sample,1)
	check(day.food==30 and day.water==30 and sample.stock.audit().valid,"Actual independent survival consumes only ready food")
	for id in ordinary.resources:check(sample.stock.available(id)==int(before[id]),"Ordinary stock untouched by survival")
	for id in ORCHARD+["rice_flour","wheat_fresh_noodles","wheat_dry_noodles"]:check(sample.stock.available(id)==int(before[id]),"Raw ingredient/propagule untouched by survival")
	var receipt:Dictionary=sample.stock.reservation("survival:763:1");var used:=0
	for id in receipt.requirements:
		if id in food.edible:used+=int(receipt.requirements[id])
	check(used==30 and receipt.status=="consumed","Exact new ready food ration receipt")
	var restored:=Survival.new(sample.world,sample.stock,sample.owner,sample.camp)
	check(restored.restore(JSON.parse_string(JSON.stringify(sample.survival.snapshot())),1,JSON.parse_string(JSON.stringify(sample.stock.snapshot()))),"Exact new stock and ration history restored")
	print("CITY_FOOD_ORDINARY_STOCK_QA checks=",tested," failures=",failed," food_recipes=",food.recipes.size()," ordinary_recipes=",ordinary.recipes.size()," orchard=",ORCHARD.size()," prior_routes=",prior_routes.size()," ready_food_units=",food_units," ordinary_units=",ordinary_units)
	quit(1 if failed else 0)
