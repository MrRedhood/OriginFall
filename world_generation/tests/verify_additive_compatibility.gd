extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const OLD="res://tests/fixtures/production_catalog_364.json"
const FIXTURE="res://tests/fixtures/production_364_progressed.json"
var failures:=0
func check(v:bool,msg:String)->void:
	if not v:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func advance(e:RefCounted,tick:int,budget:int)->void:
	var guard:=0
	while not e.advance_budget(tick,budget).complete:
		guard+=1
		if guard>1000:check(false,"Scheduler guard");return
func same(a:Dictionary,b:Dictionary)->bool:
	a=a.duplicate(true);b=b.duplicate(true)
	a.erase("catalog_digest");b.erase("catalog_digest")
	return JSON.stringify(a,"",true,true)==JSON.stringify(b,"",true,true)
func run()->void:
	var old=Catalog.new(OLD);var current=Catalog.new()
	check(old.valid and current.valid,"Both actual catalogs validate")
	if not old.valid or not current.valid:quit(1);return
	check(old.list_recipes().size()==364 and current.list_recipes().size()==457,"Exact baseline and expansion")
	check(current.accepts_save_digest(old.digest) and current.compatibility_errors.is_empty(),"Exact additive historical semantics: "+str(current.compatibility_errors))
	var e=Production.new(old)
	check(e.credit_external("oak_log",50,"source:oak") and e.credit_external("spring_water",10,"source:water"),"Old stock")
	check(e.reserve_inputs({"oak_log":3},"build:consumed") and e.consume_reservation("build:consumed"),"Old consumption")
	check(e.reserve_inputs({"spring_water":3},"build:released") and e.release_reservation("build:released"),"Old returned receipt")
	check(e.start("split_oak_log","done","BLD-000133",["wood.basic"],2,"Stone Age","station:0"),"Old completed job start")
	advance(e,2,1)
	check(e.job("done").status=="completed","Completed before migration")
	check(e.start("split_oak_log","active:1","BLD-000133",["wood.basic"],1,"Stone Age","station:1") and e.start("split_oak_log","active:2","BLD-000133",["wood.basic"],2,"Stone Age","station:2"),"Old pending jobs")
	check(not e.advance_budget(3,1).complete and e.is_tick_pending(),"Mid-hour state")
	var encoded:String=JSON.stringify(e.snapshot(),"",true,true)
	if "--write-fixture" in OS.get_cmdline_user_args():
		var f=FileAccess.open(FIXTURE,FileAccess.WRITE);f.store_string(encoded);f.close()
	check(FileAccess.get_file_as_string(FIXTURE)==encoded,"Actual old-generation fixture exact")
	var historic:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var resumed=Production.new(current)
	check(resumed.restore(historic),"Historic save restore: "+resumed.last_error)
	check(same(e.snapshot(),resumed.snapshot()) and resumed.snapshot().catalog_digest==current.digest,"Entire state unchanged except promoted digest")
	advance(e,9,1);advance(resumed,9,100)
	check(same(e.snapshot(),resumed.snapshot()) and e.audit().valid and resumed.audit().valid,"Exact continuation and conservation")
	var forged=historic.duplicate(true);forged.inventory["oak_log"]=999
	check(not resumed.restore(forged),"Forged historical stock rejected")
	forged=historic.duplicate(true);forged.catalog_digest="unrecognized"
	check(not resumed.restore(forged),"Unknown digest rejected")
	var added:Dictionary={}
	for r in current.list_recipes():
		if old.recipe(r.id).is_empty():added=r;break
	var n=Production.new(current)
	for id in added.inputs:check(n.credit_external(id,int(added.inputs[id]),"new:"+id),"New ingredient")
	check(n.start(added.id,"newjob",added.workstation,[added.tech],1,added.era,"newstation"),"New recipe job")
	forged=n.snapshot();forged.catalog_digest=old.digest
	check(not resumed.restore(forged),"Historical digest cannot contain new recipe jobs")
	var changed:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/production_catalog.json"))
	for r in changed.recipes:
		if r.id=="split_oak_log":r.min_hours+=1
	var f=FileAccess.open("user://production_altered_test.json",FileAccess.WRITE);f.store_string(JSON.stringify(changed,"",true,true));f.close()
	var altered=Catalog.new("user://production_altered_test.json")
	check(altered.valid and not altered.accepts_save_digest(old.digest),"Changed valid recipe rejects historical digest")
	check(not Production.new(altered).restore(historic),"No unsafe semantic migration")
	print("ADDITIVE_QA: old=",old.digest," current=",current.digest," preserved_state=",JSON.stringify(resumed.snapshot(),"",true,true).sha256_text()," failures=",failures)
	quit(1 if failures else 0)
