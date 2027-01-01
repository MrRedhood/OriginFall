extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var radius:=892062058.076
	var fresh_distance:=100.0
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":fresh_distance,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		return sqrt(pow(a-c,2)+pow(b-d,2))*radius
var checks:=0
var fails:=0
var defs:Dictionary
var prior:Dictionary
var report:Dictionary
var catalog
var world
func check(condition:bool,label:String)->void:
	checks+=1
	if not condition:fails+=1;printerr("FAIL "+label)
	else:print("PASS "+label)
func _initialize()->void:call_deferred("run")
func read(path:String)->Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
func new_construction(p,records:Dictionary):
	var c=Construction.new()
	check(c.configure(world,p,records,0,8),"configured "+str(records.records.size())+" exact definitions")
	return c
func advance(c,target:int,budget:int)->bool:
	for _i in range(50000):
		var r:Dictionary=c.advance_calendar(target,budget)
		if not r.ok:printerr(r);return false
		if not r.pending:return true
	return false
func credit_build(p,d:Dictionary)->void:
	var stock:Dictionary={}
	for stage in d.stages:
		for k in stage.materials:stock[k]=int(stock.get(k,0))+int(stage.materials[k])
	for k in stock:check(p.credit_external(k,stock[k],"fixture:"+d.id+":"+str(k)),"stage stock "+str(k))
func build(c,p,id:String,lat:float)->String:
	var d:Dictionary=c.definition(id)
	credit_build(p,d)
	var rec:Dictionary=c.place(id,lat,0,c.current_day(),d.techs,false,d.era)
	check(rec.ok,"valid terrestrial construction placement "+id)
	if not rec.ok:return ""
	var inst:String=rec.instance.id
	check(c.set_crew(inst,8).ok,"allocate finite worker pool")
	var hours:=0
	for stage in d.stages:hours+=int(stage.labor_hours)
	# Account for independent stage boundary rounding; no instantaneous construction.
	var days:int=int(ceil(float(hours)/64.0))+d.stages.size()+1
	check(advance(c,c.current_day()+days,200),"bounded construction calendar for "+id)
	check(c.is_operational(inst),"complete structurally operational "+id)
	for idx in d.stages.size():
		check(p.reservation("build:"+inst+":stage:"+str(idx)).status=="consumed","finite completed-stage receipt "+id+"/"+str(idx))
	return inst
func run()->void:
	defs=read("res://game/data/building_definitions.json")
	prior=read("res://game/tests/building_definitions_predecessor_49.json")
	report=read("res://game/data/station_expansion_report.json")
	catalog=Catalog.new();world=FixtureWorld.new()
	check(catalog.valid,"valid production catalog")
	check(prior.records.size()==49 and defs.records.slice(0,49)==prior.records,"49 predecessor rows unchanged exactly")
	check(defs.records.size()==95 and report.recipe_station_coverage==505 and report.total_recipes==522 and catalog.list_recipes().size()==1072 and catalog.resource_ids().size()==2729 and report.actual_station_types==73 and report.early_workplace_extension_count==2 and report.early_workplace_recipe_coverage==12 and report.river_workplace_recipe_coverage==1 and report.river_workplace_extension_count==1 and report.runtime_station_coverage==518,"46 terrestrial additions and 505/522 raw station recipes plus 12 forest and 1 river extension recipes")
	var prod=Production.new(catalog);var c=new_construction(prod,defs)
	var unique:Dictionary={}
	for d in defs.records:
		check(not unique.has(d.id),"unique definition "+str(d.id));unique[d.id]=true
	for d in report.future_unplaceable_stations:
		check(c.definition(d.id).is_empty() and not c.place(d.id,0,0,0,[]).ok,"off-world/unsealed station stays unavailable "+str(d.id))
	var water_def:Dictionary=c.definition("BLD-000661")
	world.fresh_distance=5000.0
	check(not c.assess("BLD-000661",0,0,0,water_def.techs,"Industrial").ok,"river treatment placement refuses distant freshwater")
	world.fresh_distance=100.0
	check(c.assess("BLD-000661",0,0,0,water_def.techs,"Industrial").ok,"river treatment placement accepts near freshwater only")
	var mill:=build(c,prod,"BLD-000311",0.0)
	if mill.is_empty():quit(1);return
	var techs:Array=c.definition("BLD-000311").techs
	check(not c.recipe_quote(mill,"mill_einkorn_wheat_grain",techs,"Bronze Age").ready,"eligible mill has no free feedstock")
	check(prod.credit_external("einkorn_wheat_grain",10,"fixture:grain"),"credit finite grain")
	check(c.recipe_quote(mill,"mill_einkorn_wheat_grain",techs,"Bronze Age").ready,"actual exact constructed station recipe eligible")
	var job:Dictionary=c.start_recipe(mill,"mill_einkorn_wheat_grain",techs,"Bronze Age")
	check(job.ok and prod.available("einkorn_wheat_grain")==0,"recipe input escrow and actual job")
	check(advance(c,c.current_day()+1,200),"run production for one day")
	check(prod.job(job.job_id).status=="completed" and prod.available("einkorn_wheat_flour")==8 and prod.available("einkorn_wheat_bran")==1,"real conserved 8 flour + 1 bran output")
	var saw:=build(c,prod,"BLD-000139",0.0001)
	if saw.is_empty():quit(1);return
	check(prod.credit_external("oak_log",10,"fixture:log"),"credit exact sawmill feedstock")
	var saw_tech:Array=c.definition("BLD-000139").techs
	var quote:Dictionary=c.recipe_quote(saw,"plank_oak_log",saw_tech,"Industrial")
	check(not quote.ready and "Electricity" in str(quote.reasons),"constructed electric sawmill requires actual electricity")
	var saw_job:Dictionary=c.start_recipe(saw,"plank_oak_log",saw_tech,"Industrial")
	check(not saw_job.ok and prod.available("oak_log")==10 and prod.available("oak_plank")==0,"blocked powered recipe cannot debit or create resources")
	check(prod.audit().valid,"combined actual ledger conserved")
	var p_save:Dictionary=JSON.parse_string(JSON.stringify(prod.snapshot()))
	var c_save:Dictionary=JSON.parse_string(JSON.stringify(c.snapshot()))
	var p2=Production.new(catalog);check(p2.restore(p_save),"actual expanded production save restores")
	var c2=new_construction(p2,defs)
	check(c2.restore(c_save),"expanded construction save restores")
	check(JSON.stringify(c2.snapshot())==JSON.stringify(c.snapshot()),"expanded exact restore")
	# Actual construction owner tests future-eligible preservation routes. This
	# controlled fixture intentionally supplies finite stock/era, not player unlocks.
	var preservation_stock=Production.new(catalog);var preservation=new_construction(preservation_stock,defs)
	var dryer:=build(preservation,preservation_stock,"BLD-000116",0.0002)
	check(not dryer.is_empty(),"Construct actual herbal drying house for new preservation routes")
	if dryer.is_empty():quit(1);return
	for resource in ["crabapple","rose_hip"]:
		check(preservation_stock.credit_external(resource,10,"fixture:finite:"+resource),"Explicit future fixture stock "+resource)
	for recipe in ["dry_crabapple","dry_rose_hip"]:
		var raw:String=catalog.recipe(recipe).inputs.keys()[0]
		check(not preservation.recipe_quote(dryer,recipe,["stone_tools","food.preserve"],"Stone Age",2).ready,"Stone Age cannot bypass canonical Neolithic era "+recipe)
		check(not preservation.recipe_quote(dryer,recipe,["stone_tools"],"Neolithic",2).ready,"Knowledge gate remains "+recipe)
		var preservation_job:Dictionary=preservation.start_recipe(dryer,recipe,["stone_tools","food.preserve"],"Neolithic",2)
		check(preservation_job.ok and preservation_stock.available(raw)==0,"Authorized owner finite escrow "+recipe)
		check(advance(preservation,preservation.current_day()+1,200) and preservation_stock.job(preservation_job.job_id).status=="completed","Elapsed Neolithic work "+recipe)
	check(preservation_stock.available("dried_fruit")==10 and preservation_stock.audit().valid and preservation_stock.audit().recipe_stock_loss_units==10,"Both future fruit routes conserve abstract stocks")
	# Original predecessor mid-construction save migration with actual retained reservation.
	var old_catalog=Catalog.new("res://tests/fixtures/production_catalog_364.json")
	check(old_catalog.valid and old_catalog.digest!=catalog.digest,"genuine 364-recipe predecessor catalog loaded")
	var op=Production.new(old_catalog);var oc=new_construction(op,prior)
	credit_build(op,oc.definition("BLD-000133"))
	var old_rec:Dictionary=oc.place("BLD-000133",0.0,0.0,0,[],false,"Stone Age")
	check(old_rec.ok,"predecessor placement")
	check(advance(oc,1,100),"predecessor first day")
	var op_save:Dictionary=JSON.parse_string(JSON.stringify(op.snapshot()))
	var legacy_snapshot:Dictionary=oc.snapshot()
	legacy_snapshot.schema_version=1
	legacy_snapshot.world_seed=world.world_seed
	for row in legacy_snapshot.buildings:row.erase("orientation_deg")
	var oc_save:Dictionary=JSON.parse_string(JSON.stringify(legacy_snapshot))
	check(str(oc_save.catalog_fingerprint)!=str(c_save.catalog_fingerprint),"actual distinct predecessor fingerprint")
	var mp=Production.new(catalog);check(mp.restore(op_save),"predecessor stock restore")
	var mc=new_construction(mp,defs)
	check(mc.restore(oc_save),"append-only exact predecessor hash accepted")
	check(mc.get_instance(old_rec.instance.id)==oc.get_instance(old_rec.instance.id),"migrated identity and stage state preserved")
	check(advance(mc,10,200) and advance(oc,10,1),"migrated and original continue")
	var migrated_stock:Dictionary=mp.snapshot();var original_stock:Dictionary=op.snapshot()
	migrated_stock.erase("catalog_digest");original_stock.erase("catalog_digest")
	check(mc.get_instance(old_rec.instance.id)==oc.get_instance(old_rec.instance.id) and mp.audit().valid and JSON.stringify(migrated_stock)==JSON.stringify(original_stock),"no changed old mechanics, equal actual ledger after catalog upgrade")
	check(mc.snapshot().catalog_fingerprint==c_save.catalog_fingerprint,"next save uses new fingerprint")
	# Forged old fingerprint cannot authorize a new definition.
	var forged:=c_save.duplicate(true);forged.catalog_fingerprint=oc_save.catalog_fingerprint
	check(not c2.restore(forged),"new-definition records cannot masquerade as predecessor")
	var modified:=defs.duplicate(true);modified.records[0].notes="changed old row"
	var mp2=Production.new(catalog);check(mp2.restore(op_save),"fixture stock restore again")
	var mc2=new_construction(mp2,modified)
	check(not mc2.restore(oc_save),"changed prior row invalidates reconstructed fingerprint")
	var malformed:=defs.duplicate(true);malformed.compatible_prefix_counts=[49,49]
	var invalid=Construction.new();check(not invalid.configure(world,Production.new(catalog),malformed,0,8),"malformed repeated prefix declaration rejected")
	# Version-3 exact signed decimal seed check on both full 64-bit extremes.
	for seed_text in ["9223372036854775807","-9223372036854775808"]:
		world.world_seed=seed_text.to_int()
		var sp=Production.new(catalog);var sc=new_construction(sp,defs)
		var exact:Dictionary=JSON.parse_string(JSON.stringify(sc.snapshot()))
		check(exact.schema_version==3 and exact.world_seed==seed_text,"exact JSON signed 64-bit seed "+seed_text)
		var restore_seed=new_construction(Production.new(catalog),defs)
		check(restore_seed.restore(exact),"exact seed world restored")
		var ambiguous:=exact.duplicate(true);ambiguous.schema_version=1;ambiguous.world_seed=float(world.world_seed)
		check(not restore_seed.restore(ambiguous),"ambiguous numeric legacy seed rejected")
		var wrong:=exact.duplicate(true);wrong.world_seed="763"
		check(not restore_seed.restore(wrong),"wrong exact signed seed rejected")
		var malformed_seed:=exact.duplicate(true);malformed_seed.world_seed="0"+seed_text
		check(not restore_seed.restore(malformed_seed),"noncanonical decimal seed rejected")
		var numeric_v2:=exact.duplicate(true);numeric_v2.world_seed=world.world_seed
		check(not restore_seed.restore(numeric_v2),"v3 seed must be exact decimal string")
	world.world_seed=9007199254740991
	var boundary=new_construction(Production.new(catalog),defs)
	var old_boundary:Dictionary=boundary.snapshot();old_boundary.schema_version=1;old_boundary.world_seed=9007199254740991
	check(boundary.restore(JSON.parse_string(JSON.stringify(old_boundary))),"largest safe legacy JSON integer accepted")
	world.world_seed=9007199254740992
	var ambiguous_boundary=new_construction(Production.new(catalog),defs)
	var legacy_unsafe:Dictionary=ambiguous_boundary.snapshot();legacy_unsafe.schema_version=1;legacy_unsafe.world_seed=9007199254740992
	check(not ambiguous_boundary.restore(JSON.parse_string(JSON.stringify(legacy_unsafe))),"first unsafe legacy integer rejected")
	print("STATION_EXPANSION_CHECKS ",checks," FAILURES ",fails)
	quit(0 if fails==0 else 1)
