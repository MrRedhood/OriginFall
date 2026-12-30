extends "res://game/tests/verify_city_citizen_survival.gd"
const LEGACY="res://tests/fixtures/production_catalog_789.json"
const HOUSEHOLD="res://game/data/city_household_stock.json"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Reference=preload("res://game/scripts/recipe_reference_status.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const PROPAGULES:=["apple_seed","pear_seed","olive_cutting","avocado_seed","pistachio_seed","almond_seed","oil_palm_seed","cacao_seed","coffee_seed"]
const NEW_OUTPUTS:=["apple","pear","avocado","pistachio_nut","almond_nut"]
const READY_FRUIT:=["apple","pear","avocado"]
class OrchardFixture extends Ground:
	var revision:=14
	func flora_revision()->int:return revision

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
	var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(HOUSEHOLD))
	check(catalog.valid and prior.valid and catalog.accepts_save_digest(prior.digest),"Exact 789 intermediate catalog accepts old pending work")
	var household_release=Catalog.new("res://tests/fixtures/production_catalog_800.json")
	check(prior.resource_count()==2534 and prior.list_recipes().size()==789 and spec.recipes.size()==11 and household_release.resource_count()==2559 and household_release.list_recipes().size()==800 and catalog.accepts_save_digest(household_release.digest),"Exact historical eleven household recipes and fourteen orchard stock identities")
	for id in prior.resource_ids():check(catalog.resource(id)==prior.resource(id),"Exact previous resource "+id)
	for r in prior.list_recipes():check(catalog.recipe(r.id)==r,"Exact previous recipe "+r.id)
	var world:=VWorld.new();var session:=Session.new()
	check(world.configure_virtual(113311,1500000,5,13) and session.configure(world),"Actual revision13 construction owner")
	if not session.ready:quit(1);return
	var routes:=route_graph(prior,session.construction,13)
	check(routes.size()>=490,"Strict actual revision13 source and unblocked station closure")
	var source=Production.new(prior)
	for i in 2:
		var row:Dictionary=prior.recipe("prepare_adobe_mix" if i==0 else "cure_adobe_brick")
		for id in row.inputs:check(source.credit_external(id,int(row.inputs[id]),"fixture:prior:%d:%s"%[i,id]),"Finite prior adobe ingredients")
		check(source.start(row.id,"prior:"+str(i),row.workstation,[row.tech],1,row.era,"station:prior:"+str(i)),"Actual prior pending adobe work")
	check(not source.advance_budget(1,1).complete,"Prior partly applied hour retained")
	var migrated=Production.new(catalog)
	check(migrated.restore(JSON.parse_string(JSON.stringify(source.snapshot()))) and compare(migrated.snapshot())==compare(source.snapshot()),"Exact prior Adobe pending save preserved")
	check(advance_stock(source,60,1) and advance_stock(migrated,60,37) and compare(source.snapshot())==compare(migrated.snapshot()) and migrated.audit().valid,"Exact resumed work and resource conservation")
	var fixture:=OrchardFixture.new();var stock=Production.new(catalog);var owner=make(fixture,stock,0,2)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var sample:Dictionary={"world":fixture,"stock":stock,"owner":owner,"camp":camp,"survival":Survival.new(fixture,stock,owner,camp)}
	var units:=0
	for row in spec.recipes:
		var id:String=row.outputs.keys()[0];var r:Dictionary=catalog.recipe(row.id)
		check(r==row and not prior.has_resource(id) and not catalog.save_recipe_allowed(prior.digest,r.id) and not catalog.save_resource_allowed(prior.digest,id),"Exact new stock and old digest membership")
		check(not session.construction.definition(r.workstation).is_empty() and Reference.describe(r,session.construction).is_empty(),"Actual unblocked station "+str(r.workstation))
		check(r.inputs.keys().all(func(key):return routes.has(key)),"All actual material inputs reachable")
		check(id not in sample.survival._food_ids,"Household/apparel stock never edible")
		var item=Production.new(catalog)
		for ingredient in r.inputs:check(item.credit_external(ingredient,int(r.inputs[ingredient]),"fixture:"+ingredient),"Finite explicit audited input")
		check(not item.start(r.id,"no-tech",r.workstation,[],1,r.era,"station") and not item.start(r.id,"wrong-station","none",[r.tech],1,r.era,"station"),"Technology and station gates enforce")
		check(item.start(r.id,"work",r.workstation,[r.tech],int(r.max_workers),r.era,"station") and item.available(id)==0,"Paid job queues without instant stock")
		var forged:Dictionary=item.snapshot();forged.catalog_digest=prior.digest
		check(not Production.new(catalog).restore(forged),"Historical digest rejects new stock job")
		var hours:=maxi(int(r.min_hours),ceili(float(r.labor_hours)/float(r.max_workers)))
		check(advance_stock(item,hours,1) and item.job("work").status=="completed" and item.available(id)==int(r.outputs[id]) and item.audit().valid,"Exact finite object output")
		units+=item.available(id);check(stock.credit_external(id,item.available(id),"fixture:owned:"+id),"Explicit QA stock transfer")
	for id in PROPAGULES+NEW_OUTPUTS:
		check(catalog.has_resource(id) and not catalog.save_resource_allowed(prior.digest,id) and catalog.recipes_for_output(id).is_empty(),"Exact direct orchard stock without invented recipe "+id)
		check((id in sample.survival._food_ids)==(id in READY_FRUIT),"Only approved ripe fruit edible at rev14 "+id)
		check(stock.credit_external(id,10,"fixture:orchard:"+id),"Explicit finite owned orchard stock fixture")
	for id in ["cacao_pod","coffee_cherry","oil_palm_fruit"]:
		check(id not in sample.survival._food_ids and stock.credit_external(id,2,"fixture:commodity:"+id),"Raw commodity stock not edible")
	fixture.revision=13
	var previous_survival:=Survival.new(fixture,stock,owner,camp)
	for id in READY_FRUIT:check(id not in previous_survival._food_ids,"Prior revision does not treat future orchard output as automatically edible")
	fixture.revision=14
	var before:Dictionary=stock.inventory_snapshot()
	check(stock.credit_external("rainwater",30,"fixture:water"),"Finite ration water")
	var result:=tick(sample,1)
	check(result.food==30 and result.water==30 and stock.audit().valid,"Actual ready fruit ration without household/seed consumption")
	for id in spec.resources:check(stock.available(id)==int(before[id]),"Household stock untouched")
	for id in PROPAGULES+["pistachio_nut","almond_nut","cacao_pod","coffee_cherry","oil_palm_fruit"]:check(stock.available(id)==int(before[id]),"Nonfood orchard stock untouched")
	var receipt:Dictionary=stock.reservation("survival:763:1");var used:=0
	for id in receipt.requirements:
		if id in READY_FRUIT:used+=int(receipt.requirements[id])
	check(used==30 and receipt.status=="consumed","Thirty actual ripe orchard fruit units consumed")
	var restored:=Survival.new(fixture,stock,owner,camp)
	check(restored.restore(JSON.parse_string(JSON.stringify(sample.survival.snapshot())),1,JSON.parse_string(JSON.stringify(stock.snapshot()))),"Exact finished stock and ration history restored")
	print("CITY_HOUSEHOLD_ORCHARD_CATALOG_QA checks=",tested," failures=",failed," prior_routes=",routes.size()," objects=",units," ripe_rations=",used)
	quit(1 if failed else 0)
