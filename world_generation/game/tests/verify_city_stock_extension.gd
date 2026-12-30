extends "res://game/tests/verify_city_citizen_survival.gd"
const LEGACY="res://tests/fixtures/production_catalog_683.json"
const DISHES="res://game/data/city_prepared_dishes_rev11.json"
const APPAREL="res://game/data/city_apparel_stock.json"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Reference=preload("res://game/scripts/recipe_reference_status.gd")
const PROPAGULES:=["cassava_stem_cutting","parsnip_seed","leek_seed","kale_seed","squash_seed","okra_seed","sugar_beet_seed","pineapple_crown","vetiver_slip"]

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

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();var prior=Catalog.new(LEGACY)
	var dishes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DISHES));var apparel:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(APPAREL))
	check(catalog.valid and prior.valid and catalog.accepts_save_digest(prior.digest),"Exact prior 683 release accepted")
	var stock_release=Catalog.new("res://tests/fixtures/production_catalog_742.json")
	check(prior.resource_count()==2410 and prior.list_recipes().size()==683 and dishes.recipes.size()==29 and apparel.recipes.size()==30 and stock_release.resource_count()==2478 and stock_release.list_recipes().size()==742 and catalog.accepts_save_digest(stock_release.digest),"Exact historical two reviewed recipe groups and nine additional propagules")
	for id in prior.resource_ids():check(catalog.resource(id)==prior.resource(id),"Exact prior resource "+id)
	for r in prior.list_recipes():check(catalog.recipe(r.id)==r,"Exact prior recipe "+r.id)
	var world:=VWorld.new();var session:=Session.new()
	check(world.configure_virtual(113311,1500000,3,12) and session.configure(world),"Actual complete revision12 V2 station owner")
	if not session.ready:quit(1);return
	# Only existing prior sources and genuine functioning construction stations
	# are admitted for DAG closure; no circular new stock grants.
	var routes:=route_graph(prior,session.construction,11)
	check(routes.size()>=341,"Actual revision11 source and station closure")
	var source=Production.new(prior)
	var previous:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/city_prepared_dishes.json"))
	var historical_rows:Array=[prior.recipe("herbal_care_supply_kit"),prior.recipe(previous.recipes[0].id)]
	for i in historical_rows.size():
		var row:Dictionary=historical_rows[i]
		for id in row.inputs:check(source.credit_external(id,int(row.inputs[id]),"fixture:prior:%d:%s"%[i,id]),"Finite predecessor recipe input")
		check(source.start(row.id,"prior:"+str(i),row.workstation,[row.tech],1,row.era,"station:prior:"+str(i)),"Real previous pending production")
	check(not source.advance_budget(1,1).complete,"Exact historical mid-hour receipt")
	var migrated=Production.new(catalog)
	check(migrated.restore(JSON.parse_string(JSON.stringify(source.snapshot()))) and compare(migrated.snapshot())==compare(source.snapshot()),"Exact 683 pending production migration")
	check(advance_stock(source,100,1) and advance_stock(migrated,100,37) and compare(migrated.snapshot())==compare(source.snapshot()) and migrated.audit().valid,"Exact resumed conservation under distinct work budgets")
	var sample=setup(20.0,{"rainwater":30})
	var produced_food:=0;var produced_apparel:=0
	for cohort in [dishes,apparel]:
		for row in cohort.recipes:
			var id:String=row.outputs.keys()[0];var r:Dictionary=catalog.recipe(row.id)
			var is_food:bool=dishes.resources.has(id)
			check(r==row and not prior.has_resource(id) and not catalog.save_recipe_allowed(prior.digest,r.id) and not catalog.save_resource_allowed(prior.digest,id),"Exact new recipe and digest membership")
			check(not session.construction.definition(r.workstation).is_empty() and Reference.describe(r,session.construction).is_empty(),"Genuine unblocked actual construction workstation "+str(r.workstation))
			check(r.inputs.keys().all(func(key):return routes.has(key)),"All defining input IDs have actual source/production route")
			check((id in sample.survival._food_ids)==is_food,"Only genuine prepared dishes are edible")
			var stock=Production.new(catalog)
			for ingredient in r.inputs:check(stock.credit_external(ingredient,int(r.inputs[ingredient]),"fixture:"+ingredient),"Explicit finite audited ingredient")
			check(not stock.start(r.id,"no-tech",r.workstation,[],1,r.era,"station") and not stock.start(r.id,"wrong-station","none",[r.tech],1,r.era,"station"),"Tech and station gates enforce")
			check(stock.start(r.id,"work",r.workstation,[r.tech],int(r.max_workers),r.era,"station") and stock.available(id)==0,"No instant stock")
			var forged:Dictionary=stock.snapshot();forged.catalog_digest=prior.digest
			check(not Production.new(catalog).restore(forged),"Prior digest rejects new pending job")
			var hours:=maxi(int(r.min_hours),ceili(float(r.labor_hours)/float(r.max_workers)))
			check(advance_stock(stock,hours,1) and stock.job("work").status=="completed" and stock.available(id)==int(r.outputs[id]) and stock.audit().valid,"Exact completed finite product and conservation")
			check(sample.stock.credit_external(id,stock.available(id),"fixture:owned:"+id),"Explicit QA-owned stock")
			if is_food:produced_food+=stock.available(id)
			else:produced_apparel+=stock.available(id)
	for id in PROPAGULES:
		check(catalog.has_resource(id) and not prior.has_resource(id) and not catalog.save_resource_allowed(prior.digest,id) and catalog.recipes_for_output(id).is_empty() and id not in sample.survival._food_ids,"Exact nonfood field propagation stock "+id)
		check(sample.stock.credit_external(id,2,"fixture:seed:"+id),"Finite owned propagation stock")
	var before:Dictionary=sample.stock.inventory_snapshot()
	var day:=tick(sample,1)
	check(day.food==30 and day.water==30 and sample.stock.audit().valid,"Real daily ration consumption from prepared food")
	for id in apparel.resources:check(sample.stock.available(id)==int(before[id]),"Apparel stock not consumed as food")
	for id in PROPAGULES:check(sample.stock.available(id)==int(before[id]),"Propagation stock not consumed as food")
	var receipt:Dictionary=sample.stock.reservation("survival:763:1");var food_units:=0
	for id in receipt.requirements:
		if dishes.resources.has(id):food_units+=int(receipt.requirements[id])
	check(food_units==30 and receipt.status=="consumed","Actual new dish ration receipt")
	var restored:=Survival.new(sample.world,sample.stock,sample.owner,sample.camp)
	check(restored.restore(JSON.parse_string(JSON.stringify(sample.survival.snapshot())),1,JSON.parse_string(JSON.stringify(sample.stock.snapshot()))),"Exact full new stock and survival replay")
	print("CITY_STOCK_EXTENSION_QA checks=",tested," failures=",failed," dishes=",dishes.recipes.size()," apparel=",apparel.recipes.size()," propagation=",PROPAGULES.size()," route_closure=",routes.size()," food_units=",produced_food," apparel_units=",produced_apparel)
	quit(1 if failed else 0)
