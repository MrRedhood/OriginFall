extends "res://game/tests/verify_city_citizen_survival.gd"
const OLD="res://tests/fixtures/production_catalog_652.json"
const SPEC="res://game/data/city_prepared_dishes.json"

func advance_stock(stock,target:int,budget:int)->bool:
	var attempts:=0
	while attempts<10000:
		var r:Dictionary=stock.advance_budget(target,budget)
		if not r.get("ok",true):return false
		if r.complete:return true
		attempts+=1
	return false

func without_digest(raw:Dictionary)->Dictionary:
	var result:=raw.duplicate(true);result.erase("catalog_digest");return result

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new()
	var old=Catalog.new(OLD)
	var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SPEC if FileAccess.file_exists(SPEC) else "res://tests/fixtures/city_prepared_dishes.json"))
	check(catalog.valid and old.valid and catalog.accepts_save_digest(old.digest) and catalog.compatibility_errors.is_empty(),"Exact immutable predecessor accepted")
	var dish_release=Catalog.new("res://tests/fixtures/production_catalog_682.json")
	check(dish_release.valid and dish_release.resource_count()==2370+spec.resources.size() and dish_release.list_recipes().size()==652+spec.recipes.size()+int(spec.recipes.any(func(r):return r.inputs.has("sourdough_starter")))+int(spec.recipes.any(func(r):return r.inputs.has("teff_flour"))),"Archived release has exactly the reviewed dishes")
	var vegetable_release=Catalog.new("res://tests/fixtures/production_catalog_683.json")
	check(catalog.accepts_save_digest(dish_release.digest) and catalog.accepts_save_digest(vegetable_release.digest) and vegetable_release.resource_count()==dish_release.resource_count()+12 and vegetable_release.list_recipes().size()==dish_release.list_recipes().size()+1,"Next archived catalog preserves exact dish release with approved additions")
	for id in old.resource_ids():check(old.resource(id)==catalog.resource(id),"Preserved old resource "+id)
	for row in old.list_recipes():check(old.recipe(row.id)==catalog.recipe(row.id),"Preserved old recipe "+row.id)
	# Exact previous-generation work (including 652-only recipe) in mid-hour.
	var source=Production.new(old)
	var former:Array=["city_dry_stock_tremella","city_dry_stock_wood_ear"]
	for i in former.size():
		var row:Dictionary=old.recipe(former[i])
		check(not row.is_empty(),"Real 652-only predecessor recipe")
		for id in row.inputs:check(source.credit_external(id,int(row.inputs[id]),"fixture:old:%d:%s"%[i,id]),"Finite historical ingredient")
		check(source.start(row.id,"old:"+str(i),row.workstation,[row.tech],1,row.era,"old:station:"+str(i)),"Historical pending recipe")
	check(not source.advance_budget(1,1).complete and source.is_tick_pending(),"Exact historical partially applied hour")
	var historic:Dictionary=JSON.parse_string(JSON.stringify(source.snapshot()))
	var resumed=Production.new(catalog)
	check(resumed.restore(historic) and without_digest(source.snapshot())==without_digest(resumed.snapshot()),"652 pending restore without lost state")
	check(advance_stock(source,25,1) and advance_stock(resumed,25,100),"Complete actual historical work under distinct budgets")
	check(without_digest(source.snapshot())==without_digest(resumed.snapshot()) and resumed.audit().valid,"Exact 652 continued stock and receipts")
	# The two reviewed prerequisite bridges must actually feed named dishes.
	for bridge_id in ["sourdough_starter_river_water","mill_teff_farm_stock"]:
		var bridge:Dictionary=catalog.recipe(bridge_id)
		if bridge.is_empty():continue
		var output:String=bridge.outputs.keys()[0]
		var dish:Dictionary={}
		for row in spec.recipes:
			if row.inputs.has(output):dish=row;break
		check(not dish.is_empty(),"Bridge has an exact reviewed consumer "+bridge_id)
		if dish.is_empty():continue
		var chain=Production.new(catalog)
		for ingredient in bridge.inputs:check(chain.credit_external(ingredient,int(bridge.inputs[ingredient]),"source:bridge:"+ingredient),"Finite bridge input "+ingredient)
		check(chain.start(bridge.id,"prepare_bridge",bridge.workstation,[bridge.tech],int(bridge.max_workers),bridge.era,"station:bridge"),"Real bridge processing")
		var duration:=maxi(int(bridge.min_hours),ceili(float(bridge.labor_hours)/float(bridge.max_workers)))
		check(advance_stock(chain,duration,1) and chain.available(output)==int(bridge.outputs[output]),"Real bridge output exact")
		for ingredient in dish.inputs:
			if ingredient==output:
				check(chain.available(output)>=int(dish.inputs[output]),"Sufficient actual processed bridge stock")
				continue
			check(chain.credit_external(ingredient,int(dish.inputs[ingredient]),"source:dish:"+ingredient),"Other finite approved ingredient "+ingredient)
		check(chain.start(dish.id,"prepare_dish",dish.workstation,[dish.tech],int(dish.max_workers),dish.era,"station:dish"),"Actual processed stock consumed by named dish")
		duration+=maxi(int(dish.min_hours),ceili(float(dish.labor_hours)/float(dish.max_workers)))
		check(advance_stock(chain,duration,1) and chain.job("prepare_dish").status=="completed" and chain.audit().valid,"Exact bridge-to-prepared-food chain conserved")
	var sample=setup(20.0,{"rainwater":30})
	var dish_count:=0
	var produced_units:=0
	for row in spec.recipes:
		var r:Dictionary=catalog.recipe(row.id)
		check(r==row,"Exact approved recipe row")
		var id:String=r.outputs.keys()[0]
		check(id in sample.survival._food_ids,"New exact dish recognized as food "+id)
		check(not old.has_resource(id) and not catalog.save_resource_allowed(old.digest,id) and not catalog.save_recipe_allowed(old.digest,r.id),"652 digest cannot claim a newly added dish")
		var s=Production.new(catalog)
		for ingredient in r.inputs:check(s.credit_external(ingredient,int(r.inputs[ingredient]),"test:dish:"+ingredient),"Actual finite ingredient "+ingredient)
		check(not s.start(r.id,"missing-tech",r.workstation,[],1,r.era,"station"),"Technology gate")
		check(not s.start(r.id,"wrong-site","nonexistent_station",[r.tech],1,r.era,"station"),"Exact station gate")
		check(s.start(r.id,"cook",r.workstation,[r.tech],int(r.max_workers),r.era,"station"),"Exact recipe queued")
		check(s.available(id)==0,"No instant dish stock")
		var before:Dictionary=s.snapshot()
		before.catalog_digest=old.digest
		check(not Production.new(catalog).restore(before),"Old digest rejects new pending recipe")
		var hours:=maxi(int(r.min_hours),ceili(float(r.labor_hours)/float(r.max_workers)))
		check(advance_stock(s,hours,1),"Actual dish preparation finishes")
		check(s.job("cook").status=="completed" and s.available(id)==int(r.outputs[id]) and s.audit().valid,"Exact finite dish output and conservation")
		# Each exact dish is tested as an approved stock resource, not a visual.
		check(sample.stock.credit_external(id,s.available(id),"fixture:owned-dish:"+id),"Explicit QA food receipt")
		produced_units+=s.available(id);dish_count+=1
	var day:=tick(sample,1)
	check(day.food==mini(30,produced_units) and day.water==30 and sample.stock.audit().valid,"Actual daily consumption of reviewed dish stock")
	var receipt:Dictionary=sample.stock.reservation("survival:763:1")
	var used:=0
	for id in receipt.requirements:
		if id in spec.resources:used+=int(receipt.requirements[id])
	check(used==day.food and receipt.status=="consumed","Prepared food genuinely consumed, no generic recipe or fictitious meal")
	var stock_raw:Dictionary=JSON.parse_string(JSON.stringify(sample.stock.snapshot()))
	var loaded:=Survival.new(sample.world,sample.stock,sample.owner,sample.camp)
	check(loaded.restore(JSON.parse_string(JSON.stringify(sample.survival.snapshot())),1,stock_raw),"Exact edible ration history restores")
	print("CITY_PREPARED_DISH_QA checks=",tested," failures=",failed," dishes=",dish_count," produced_units=",produced_units," consumed=",used)
	quit(1 if failed else 0)
