extends "res://game/tests/verify_city_citizen_survival.gd"
const LEGACY="res://tests/fixtures/production_catalog_682.json"
const SEED_ROWS:={"carrot_seed":"carrot","turnip_seed":"turnip","beetroot_seed":"beetroot","radish_seed":"radish","onion_seed":"onion","cabbage_seed":"cabbage","lettuce_seed":"lettuce","cucumber_seed":"cucumber","pumpkin_seed":"pumpkin","tomato_seed":"tomato","eggplant_seed":"eggplant","spinach_seed":"spinach"}

func advance_stock(stock,target:int,budget:int)->bool:
	for i in 10000:
		var result:Dictionary=stock.advance_budget(target,budget)
		if not result.get("ok",true):return false
		if result.complete:return true
	return false

func comparable(raw:Dictionary)->Dictionary:
	var value:=raw.duplicate(true);value.erase("catalog_digest");return value

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();var prior=Catalog.new(LEGACY)
	check(catalog.valid and prior.valid and catalog.accepts_save_digest(prior.digest),"Exact 682 ancestor accepted")
	var vegetable_release=Catalog.new("res://tests/fixtures/production_catalog_683.json")
	check(prior.resource_count()==2398 and prior.list_recipes().size()==682 and vegetable_release.valid and vegetable_release.resource_count()==2410 and vegetable_release.list_recipes().size()==683 and catalog.accepts_save_digest(vegetable_release.digest),"Archived release has exactly twelve additive seed stock identities and one care kit")
	for id in prior.resource_ids():check(catalog.resource(id)==prior.resource(id),"Prior resource preserved "+id)
	for recipe in prior.list_recipes():check(catalog.recipe(recipe.id)==recipe,"Prior recipe preserved "+recipe.id)
	var dishes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/city_prepared_dishes.json"))
	var source=Production.new(prior)
	for i in 2:
		var row:Dictionary=dishes.recipes[i]
		for id in row.inputs:check(source.credit_external(id,int(row.inputs[id]),"fixture:prior:%d:%s"%[i,id]),"Explicit finite prior ingredients")
		check(source.start(row.id,"prior:"+str(i),row.workstation,[row.tech],1,row.era,"station:"+str(i)),"Real pending 682 dish")
	check(not source.advance_budget(1,1).complete,"Mid-hour exact 682 predecessor")
	var migrated=Production.new(catalog)
	check(migrated.restore(JSON.parse_string(JSON.stringify(source.snapshot()))) and comparable(migrated.snapshot())==comparable(source.snapshot()),"Exact old pending work and receipt membership restored")
	check(advance_stock(source,100,1) and advance_stock(migrated,100,37),"Prior jobs complete under distinct work budgets")
	check(comparable(source.snapshot())==comparable(migrated.snapshot()) and migrated.audit().valid,"Exact continuation and stock conservation")
	# One approved care supply recipe, abstract game stock only.
	var kit:Dictionary=catalog.recipe("herbal_care_supply_kit")
	check(not kit.is_empty() and prior.recipe(kit.id).is_empty() and not catalog.save_recipe_allowed(prior.digest,kit.id),"Prior digest cannot contain new care supply production")
	check(kit.era=="Medieval" and kit.workstation=="BLD-000841" and kit.tech=="medical.herbal_supply" and kit.inputs.size()==2 and int(kit.inputs.get("plantain_leaf",-1))==4 and int(kit.inputs.get("linen_cloth",-1))==2 and kit.outputs.size()==1 and int(kit.outputs.get("herbal_poultice",-1))==4,"Exact approved care kit contract")
	var care=Production.new(catalog)
	for id in kit.inputs:check(care.credit_external(id,int(kit.inputs[id]),"fixture:care:"+id),"Finite care inputs")
	check(not care.start(kit.id,"early",kit.workstation,[kit.tech],1,"Classical","station:care") and not care.start(kit.id,"unresearched",kit.workstation,[],1,kit.era,"station:care"),"Era and technology gates cannot be bypassed")
	check(care.start(kit.id,"care",kit.workstation,[kit.tech],2,kit.era,"station:care") and care.available("herbal_poultice")==0,"Future care stock only after real work")
	var forged:Dictionary=care.snapshot();forged.catalog_digest=prior.digest
	check(not Production.new(catalog).restore(forged),"Old digest rejects new pending manufacture")
	check(advance_stock(care,4,1) and care.available("herbal_poultice")==4 and care.audit().valid,"Exact care stock output and conserved abstract input units")
	var sample=setup(20.0,{"rainwater":30})
	for seed in SEED_ROWS:
		var crop:String=SEED_ROWS[seed];var meta:Dictionary=catalog.resource(seed)
		check(not prior.has_resource(seed) and not catalog.save_resource_allowed(prior.digest,seed),"Old digest cannot own later seed "+seed)
		check(meta.id==seed and meta.era=="Neolithic" and meta.category=="Crop-specific resources" and catalog.resource(crop)==prior.resource(crop),"Exact seed and crop identities")
		check(catalog.recipes_for_output(seed).is_empty(),"No manufactured or placeholder seed recipe")
		check(seed not in sample.survival._food_ids,"Seed must not enter food ration")
		check(sample.stock.credit_external(seed,3,"fixture:finite-seed:"+seed),"Explicit fixture-owned seed stock")
	var wrong:Dictionary=sample.stock.snapshot();wrong.catalog_digest=prior.digest
	check(not Production.new(catalog).restore(wrong),"Reject fabricated seed ownership in historical digest")
	var before:Dictionary=sample.stock.inventory_snapshot()
	var day:=tick(sample,1)
	check(day.food==0 and day.water==30,"Survival consumes water but never these propagules")
	for seed in SEED_ROWS:check(sample.stock.available(seed)==int(before[seed]),"Owned seed stock unchanged by hunger")
	check(sample.stock.audit().valid and Production.new(catalog).restore(JSON.parse_string(JSON.stringify(sample.stock.snapshot()))),"Finite seed ledger validates and restores")
	print("CITY_VEGETABLE_SEED_CATALOG_QA checks=",tested," failures=",failed," seeds=",SEED_ROWS.size()," resources=",catalog.resource_count())
	quit(1 if failed else 0)
