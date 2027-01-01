extends "res://game/tests/verify_city_citizen_survival.gd"
const LEGACY="res://tests/fixtures/production_catalog_800.json"
const FOOD="res://game/data/city_orchard_processing.json"
const PROPS="res://game/data/city_textile_prop_stock.json"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Reference=preload("res://game/scripts/recipe_reference_status.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const PROPAGULES:=["hemp_seed","ramie_rhizome","chamomile_seed","basil_seed","oregano_seed"]

func advance_stock(stock,target:int,budget:int)->bool:
	for i in 10000:
		var r:Dictionary=stock.advance_budget(target,budget)
		if not r.get("ok",true):return false
		if r.complete:return true
	return false

func compare(raw:Dictionary)->Dictionary:
	var a:=raw.duplicate(true);a.erase("catalog_digest");return a

func routes_for(c,owner,revision:int)->Dictionary:
	var supply:=Supply.new(c);var routes:Dictionary={}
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

func perform(stock,id:String,serial:int,at:int,owner)->int:
	var row:Dictionary=catalog.recipe(id)
	check(not row.is_empty() and not owner.definition(row.workstation).is_empty() and Reference.describe(row,owner).is_empty(),"Actual unblocked chain workstation for "+id)
	if row.is_empty():return -1
	var job:="chain:"+str(serial);var duration:=maxi(int(row.min_hours),ceili(float(row.labor_hours)/float(row.max_workers)))
	check(stock.start(id,job,row.workstation,[row.tech],int(row.max_workers),row.era,"station:"+str(serial)),"Actual chain job accepted "+id)
	check(advance_stock(stock,at+duration,1) and stock.job(job).status=="completed" and stock.audit().valid,"Actual chain completed "+id)
	return at+duration

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();var prior=Catalog.new(LEGACY);var archived=Catalog.new("res://tests/fixtures/production_catalog_842.json")
	var food:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FOOD));var props:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PROPS))
	check(catalog.valid and prior.valid and catalog.accepts_save_digest(prior.digest),"Exact previous 800 catalog accepted")
	check(prior.resource_count()==2559 and prior.list_recipes().size()==800 and food.recipes.size()==36 and props.recipes.size()==6 and food.resources.size()==11 and props.resources.size()==6 and archived.valid and archived.resource_count()==2581 and archived.list_recipes().size()==842 and catalog.accepts_save_digest(archived.digest),"Exactly approved orchard processing, shop, textile and field stock additions in pinned 842 release")
	var later=Catalog.new("res://tests/fixtures/production_catalog_855.json")
	check(later.valid and later.digest=="b3894b159ebed372bee43085cc2d2f6202345199c6b165acd5a76c127794dc0f" and catalog.accepts_save_digest(later.digest),"Exact 855 construction-method release, admitted by current catalog")
	var expected_new:Array=["bloomery_wrought_iron_stock","civilian_kiln_potash_flux","civilian_kiln_small_glass_pane","civilian_yard_steel_beam","civilian_yard_steel_rebar","civilian_yard_steel_stock","primitive_pit_charcoal_stock","stonework_lime_mortar","stonework_pozzolanic_concrete","stonework_pumice_aggregate","stonework_slaked_lime","village_kiln_quicklime","village_kiln_roof_tile"]
	var added:Array=[]
	for row in later.list_recipes():
		if archived.recipe(row.id).is_empty():added.append(row.id)
	added.sort()
	var resource_additions:Array=[]
	for id in later.resource_ids():
		if not archived.has_resource(id):resource_additions.append(id)
	resource_additions.sort()
	check(later.resource_count()==archived.resource_count()+2 and resource_additions==["charcoal","wood_ash_potash"] and later.list_recipes().size()==archived.list_recipes().size()+expected_new.size() and added==expected_new,"Exactly thirteen approved 842 to 855 construction recipes plus charcoal and wood ash potash; no orchard changes")
	for id in later.resource_ids():check(catalog.resource(id)==later.resource(id) and catalog.save_resource_allowed(later.digest,id),"Exact retained approved 855 resource "+id)
	for row in later.list_recipes():check(catalog.recipe(row.id)==row and catalog.save_recipe_allowed(later.digest,row.id),"Exact retained approved 855 recipe "+row.id)
	for id in archived.resource_ids():check(catalog.resource(id)==archived.resource(id),"Exact archived 842 resource "+id)
	for row in archived.list_recipes():check(catalog.recipe(row.id)==row,"Exact archived 842 recipe "+row.id)
	for id in prior.resource_ids():check(catalog.resource(id)==prior.resource(id),"Exact prior resource "+id)
	for row in prior.list_recipes():check(catalog.recipe(row.id)==row,"Exact prior recipe "+row.id)
	var w:=VWorld.new();var session:=Session.new()
	check(w.configure_virtual(113311,1500000,5,14) and session.configure(w),"Actual revision14 V2 construction owner")
	if not session.ready:quit(1);return
	var prior_routes:=routes_for(prior,session.construction,14)
	check(prior_routes.size()>=518,"Strict actual V2 source and no-blocker station closure")
	check(Industry.supports_recipe("BLD-000042","shell_almond_nut") and Industry.supports_recipe("BLD-000042","shell_pistachio_nut"),"Exact shelling recipe allowlist at real Seed Sorting Hut")
	var source=Production.new(prior)
	var old_household:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/city_household_stock.json"))
	var prev_rows:Array=[old_household.recipes[0],prior.recipe("prepare_adobe_mix")]
	for i in prev_rows.size():
		var row:Dictionary=prev_rows[i]
		for id in row.inputs:check(source.credit_external(id,int(row.inputs[id]),"fixture:old:%d:%s"%[i,id]),"Actual finite earlier recipe stock")
		check(source.start(row.id,"prior:"+str(i),row.workstation,[row.tech],1,row.era,"station:prior:"+str(i)),"Actual previous pending recipe")
	check(not source.advance_budget(1,1).complete,"Exact prior mid-hour state")
	var resumed=Production.new(catalog)
	check(resumed.restore(JSON.parse_string(JSON.stringify(source.snapshot()))) and compare(resumed.snapshot())==compare(source.snapshot()),"Exact prior pending household/adobe receipts migrate")
	check(advance_stock(source,60,1) and advance_stock(resumed,60,37) and compare(source.snapshot())==compare(resumed.snapshot()) and resumed.audit().valid,"Exact 800 continuation under distinct budgets")
	var routes:=prior_routes.duplicate()
	var sample=setup(20.0,{"rainwater":30})
	var ready_units:=0;var prop_units:=0
	for cohort in [food,props]:
		for row in cohort.recipes:
			var r:Dictionary=catalog.recipe(row.id)
			check(r==row and not catalog.save_recipe_allowed(prior.digest,r.id),"Exact added or alternative ordered recipe")
			check(not session.construction.definition(r.workstation).is_empty() and Reference.describe(r,session.construction).is_empty(),"Genuine configured unblocked station "+str(r.workstation))
			check(r.inputs.keys().all(func(key):return routes.has(key)),"All exact material inputs have a real reachable source")
			var stock=Production.new(catalog)
			for id in r.inputs:check(stock.credit_external(id,int(r.inputs[id]),"fixture:"+id),"Finite audited actual input")
			check(not stock.start(r.id,"no-tech",r.workstation,[],1,r.era,"station") and not stock.start(r.id,"wrong-station","none",[r.tech],1,r.era,"station"),"Knowledge and station gate")
			check(stock.start(r.id,"work",r.workstation,[r.tech],int(r.max_workers),r.era,"station"),"Paid recipe queued")
			var forged:Dictionary=stock.snapshot();forged.catalog_digest=prior.digest
			check(not Production.new(catalog).restore(forged),"Historical digest rejects new active job")
			for id in r.outputs:check(stock.available(id)==0,"No immediate recipe output")
			var hours:=maxi(int(r.min_hours),ceili(float(r.labor_hours)/float(r.max_workers)))
			check(advance_stock(stock,hours,1) and stock.job("work").status=="completed" and stock.audit().valid,"Completed exact finite job")
			for id in r.outputs:
				check(stock.available(id)==int(r.outputs[id]),"Exact output units")
				routes[id]=str(r.id)
				if food.resources.has(id) or props.resources.has(id):
					check(not prior.has_resource(id) and not catalog.save_resource_allowed(prior.digest,id),"Old digest cannot claim new stock identity")
					check((id in sample.survival._food_ids)==(id in food.edible),"Only approved exact ready foods edible")
					check(sample.stock.credit_external(id,stock.available(id),"fixture:owned:"+id),"Explicit QA-owned new output")
					if id in food.edible:ready_units+=stock.available(id)
					elif props.resources.has(id):prop_units+=stock.available(id)
	# Existing cocoa and coffee chains now consume actual prior processing
	# outputs, not a fabricated cultivar or directly seeded intermediate.
	var cacao=Production.new(catalog)
	check(cacao.credit_external("cacao_pod",20,"fixture:pods") and cacao.credit_external("refined_sugar",4,"fixture:sugar"),"Finite actual cacao pod and sugar input")
	var hour:=perform(cacao,"open_cacao_pod_stock",1,0,session.construction)
	hour=perform(cacao,"open_cacao_pod_stock",2,hour,session.construction)
	check(cacao.available("cacao_bean")==12 and cacao.available("cacao_husk")==6,"Real bean and husk outputs")
	hour=perform(cacao,"fermented_cocoa_stock",3,hour,session.construction)
	hour=perform(cacao,"chocolate_fermented_cocoa",4,hour,session.construction)
	check(cacao.available("chocolate")==10 and cacao.available("cacao_bean")==2 and cacao.available("cacao_husk")==6 and cacao.audit().valid,"Real pod-to-chocolate chain conserved")
	var coffee=Production.new(catalog)
	check(coffee.credit_external("coffee_cherry",24,"fixture:cherries") and coffee.credit_external("river_freshwater",4,"fixture:water") and coffee.credit_external("dry_firewood",2,"fixture:fuel"),"Finite owned generic coffee fruits")
	hour=perform(coffee,"ferment_generic_coffee_cherry",1,0,session.construction)
	hour=perform(coffee,"ferment_generic_coffee_cherry",2,hour,session.construction)
	hour=perform(coffee,"roast_fermented_coffee",3,hour,session.construction)
	check(coffee.available("roasted_coffee")==8 and coffee.available("fermented_coffee_beans")==6 and coffee.available("arabica_coffee_bean")==0 and coffee.available("robusta_coffee_bean")==0 and coffee.audit().valid,"Generic fruit-to-roast chain, no invented cultivar")
	# Genuine olive press and alternate bread inputs feed an exact prepared dish.
	var kitchen=Production.new(catalog)
	var kitchen_inputs={"olive":10,"wheat_flour":8,"river_freshwater":3,"sourdough_starter":1,"dry_firewood":2,"tomato":7,"garlic":1}
	for id in kitchen_inputs:check(kitchen.credit_external(id,int(kitchen_inputs[id]),"fixture:kitchen:"+id),"Finite actual kitchen raw input")
	hour=perform(kitchen,"press_owned_olive",1,0,session.construction)
	hour=perform(kitchen,"leavened_bread_river_water",2,hour,session.construction)
	hour=perform(kitchen,"prepare_dish_salmorejo",3,hour,session.construction)
	check(kitchen.available("dish_salmorejo")==5 and kitchen.available("olive_oil")==2 and kitchen.available("leavened_bread")==7 and kitchen.audit().valid,"Actual olive oil and bread ingredient chain conserved")
	for id in PROPAGULES:
		check(catalog.has_resource(id) and not prior.has_resource(id) and not catalog.save_resource_allowed(prior.digest,id) and catalog.recipes_for_output(id).is_empty() and id not in sample.survival._food_ids,"Exact later field propagation not food")
		check(sample.stock.credit_external(id,2,"fixture:seed:"+id),"Finite explicit propagule")
	var before:Dictionary=sample.stock.inventory_snapshot()
	var result:=tick(sample,1)
	check(result.food==mini(30,ready_units) and result.water==30 and sample.stock.audit().valid,"Actual approved ready food rations")
	for id in props.resources:check(sample.stock.available(id)==int(before[id]),"Textile prop not a ration")
	for id in PROPAGULES+["olive_oil","palm_oil","dish_black_tea"]:check(sample.stock.available(id)==int(before[id]),"Nonfood ingredient/beverage/propagule untouched")
	var restored:=Survival.new(sample.world,sample.stock,sample.owner,sample.camp)
	check(restored.restore(JSON.parse_string(JSON.stringify(sample.survival.snapshot())),1,JSON.parse_string(JSON.stringify(sample.stock.snapshot()))),"Finished stock and exact ration receipt history restores")
	print("CITY_ORCHARD_PROCESSING_QA checks=",tested," failures=",failed," prior_routes=",prior_routes.size()," new_recipes=",food.recipes.size()+props.recipes.size()," ready_food_units=",ready_units," prop_units=",prop_units)
	quit(1 if failed else 0)
