extends "res://game/tests/verify_construction.gd"
const Metal=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const TECH:="metal.civilian_steel"
const STOCK:="civilian_yard_steel_stock"
const BEAM:="civilian_yard_steel_beam"
const REBAR:="civilian_yard_steel_rebar"
const GLASS_TECH:="material.civilian_hand_glass"
const FLUX:="civilian_kiln_potash_flux"
const PANE:="civilian_kiln_small_glass_pane"

func build_site(owner,stock,id:String,offset:float)->String:
	var d:Dictionary=owner.definition(id)
	add_materials(stock,d,"steel_fixture:"+id)
	var result:Dictionary=owner.place(id,offset/world.radius,0,owner.current_day(),d.techs,true,d.era)
	if not result.ok:check(false,"Real paid site placement "+id+" "+str(result));return ""
	var instance:String=result.instance.id
	check(owner.set_crew(instance,8).ok and advance(owner,owner.current_day()+10,64,true) and owner.is_operational(instance),"Actual paid construction and crew "+id)
	for i in d.stages.size():check(stock.reservation("build:"+instance+":stage:"+str(i)).status=="consumed","Exact paid stage "+id)
	check(int(owner.get_instance(instance).crew)==0,"Actual shared crew freed automatically on completion")
	return instance

func batch(owner,stock,instance:String,recipe:String,techs:Array,era:String)->bool:
	var spec:Dictionary=stock.recipe(recipe)
	var before:Dictionary={}
	for id in spec.outputs:before[id]=stock.available(id)
	var q:Dictionary=owner.start_recipe(instance,recipe,techs,era,2)
	if not q.ok:check(false,"Actual staffed job "+recipe+" "+str(q));return false
	check(spec.outputs.keys().all(func(id):return stock.available(id)==before[id]),"No immediate output "+recipe)
	check(stock.reservation("production:"+q.job_id).status=="reserved","Exact finite input escrow "+recipe)
	var done:bool=advance(owner,owner.current_day()+2,2,true)
	check(done and stock.job(q.job_id).status=="completed" and spec.outputs.keys().all(func(id):return stock.available(id)==int(before[id])+int(spec.outputs[id])),"Actual completed staffed recipe "+recipe)
	return done

var world:=FixtureWorld.new()
func run()->void:
	catalog=Catalog.new();check(catalog.valid and catalog.compatibility_errors.is_empty(),"Exact additive catalog valid")
	def_data=Metal.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,8)
	var pit:=build_site(owner,stock,Metal.PIT,0)
	var bloom:=build_site(owner,stock,Metal.BLOOM,60)
	if pit.is_empty() or bloom.is_empty():quit(1);return
	# Explicit finite QA feedstock: real previously proven natural magnetite
	# and existing owned dry firewood. No downstream steel or iron credited.
	check(stock.credit_external("dry_firewood",60,"fixture:steel:dry_fuel") and stock.credit_external("river_magnetite_sand",40,"fixture:steel:river_ore"),"Finite primitive source stock in isolated QA ledger")
	for n in 6:
		if not batch(owner,stock,pit,Metal.PIT_RECIPE,["fuel.charcoal"],"Neolithic"):quit(1);return
	for n in 4:
		if not batch(owner,stock,bloom,Metal.BLOOM_RECIPE,["metal.bloomery"],"Iron Age"):quit(1);return
	check(stock.available("wrought_iron")==16 and stock.available("charcoal")==8 and stock.available("carbon_steel")==0,"Only actual finite early iron, no injected steel")
	check(not owner.recipe_quote(bloom,STOCK,[],"Industrial",2).ready and not owner.recipe_quote(bloom,STOCK,[TECH],"Iron Age",2).ready and not owner.recipe_quote(pit,STOCK,[TECH],"Industrial",2).ready,"Exact research, minimum era and station gates")
	for n in 2:
		if not batch(owner,stock,bloom,STOCK,[TECH],"Industrial"):quit(1);return
	check(stock.available("carbon_steel")==10 and stock.available("wrought_iron")==4 and stock.available("charcoal")==4,"Finite intermediate stock conserved")
	for recipe in [BEAM,REBAR]:
		if not batch(owner,stock,bloom,recipe,[TECH],"Industrial"):quit(1);return
	check(stock.available("structural_steel_beam")==4 and stock.available("steel_rebar")==4 and stock.available("carbon_steel")==0 and stock.audit().valid,"Exact two construction commodities and exhausted intermediate")
	# The original paid refractory clay/brick handcraft chamber is a
	# separate physical site. The advanced pane is not industrial float glass.
	var kiln:=build_site(owner,stock,"BLD-000040",120)
	if kiln.is_empty():quit(1);return
	for kv in [["dry_firewood",10],["limestone",10],["river_sand",6],["river_freshwater",2],["fireclay",2]]:
		check(stock.credit_external(kv[0],kv[1],"fixture:small_glass:"+kv[0]),"Finite already proven raw source "+kv[0])
	check(not owner.recipe_quote(kiln,FLUX,[],"Industrial",2).ready and not owner.recipe_quote(kiln,FLUX,[GLASS_TECH],"Classical",2).ready and not owner.recipe_quote(bloom,FLUX,[GLASS_TECH],"Industrial",2).ready,"Exact Industrial glass research, era and handcraft site")
	if not batch(owner,stock,kiln,"village_kiln_quicklime",["masonry.mortar"],"Classical"):quit(1);return
	if not batch(owner,stock,kiln,FLUX,[GLASS_TECH],"Industrial"):quit(1);return
	check(stock.available("quicklime")==8 and stock.available("wood_ash_potash")==2 and stock.available("glass_pane")==0,"Actual owned lime and new wood ash flux prior to pane production")
	if not batch(owner,stock,kiln,PANE,[GLASS_TECH],"Industrial"):quit(1);return
	check(stock.available("glass_pane")==4 and stock.available("wood_ash_potash")==0 and stock.available("charcoal")==1 and stock.available("float_glass")==0 and stock.available("sodium_carbonate")==0 and stock.audit().valid,"Four exact abstract small panes, finite fuel and flux used, no float glass or sodium carbonate")
	var copy:=Production.new(catalog);var restored=make(world,copy,0,8)
	check(copy.restore(stock.snapshot()) and restored.restore(owner.snapshot()) and copy.snapshot()==stock.snapshot() and restored.snapshot()==owner.snapshot(),"Exact completed paid production and sites restore")
	var old=Catalog.new("res://tests/fixtures/production_catalog_850.json")
	var forged:Dictionary=stock.snapshot();forged.catalog_digest=old.digest
	check(catalog.accepts_save_digest(old.digest) and not catalog.save_recipe_allowed(old.digest,STOCK) and not catalog.save_resource_allowed(old.digest,"wood_ash_potash") and not Production.new(catalog).restore(forged),"Exact 850 historical prefix cannot forge new job receipts")
	print("CIVILIAN_STEEL_CHAIN_QA checks=",tested," failures=",failed," steel_beams=",stock.available("structural_steel_beam")," rebar=",stock.available("steel_rebar")," small_panes=",stock.available("glass_pane"))
	quit(1 if failed else 0)
