extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const OLD="res://tests/fixtures/production_catalog_364.json"
const PREVIOUS="res://tests/fixtures/production_catalog_457.json"
const EXACT_461="res://tests/fixtures/production_catalog_461.json"
const EXACT_464="res://tests/fixtures/production_catalog_464.json"
const EXACT_476="res://tests/fixtures/production_catalog_476.json"
const EXACT_484="res://tests/fixtures/production_catalog_484.json"
const EXACT_490="res://tests/fixtures/production_catalog_490.json"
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
	var old=Catalog.new(OLD);var previous=Catalog.new(PREVIOUS);var latest_ancestor=Catalog.new(EXACT_461);var prior464=Catalog.new(EXACT_464);var prior476=Catalog.new(EXACT_476);var prior484=Catalog.new(EXACT_484);var current=Catalog.new()
	var prior952=Catalog.new("res://tests/fixtures/production_catalog_952.json")
	check(old.valid and previous.valid and latest_ancestor.valid and prior464.valid and prior476.valid and prior484.valid and prior952.valid and current.valid,"Both actual catalogs validate")
	if not old.valid or not current.valid:quit(1);return
	check(old.list_recipes().size()==364 and previous.list_recipes().size()==457 and latest_ancestor.list_recipes().size()==461 and prior464.list_recipes().size()==464 and prior476.list_recipes().size()==476 and prior484.list_recipes().size()==484 and prior952.list_recipes().size()==952 and prior952.resource_ids().size()==2652 and prior952.digest=="17513d27c4ba396ff8134fef4262f8b120b357ae5118d64db037bee487259496" and current.list_recipes().size()==1072 and current.resource_ids().size()==2729,"Exact baseline and expansion")
	check(current.accepts_save_digest(old.digest) and current.accepts_save_digest(previous.digest) and current.accepts_save_digest(latest_ancestor.digest) and current.accepts_save_digest(prior464.digest) and current.accepts_save_digest(prior476.digest) and current.accepts_save_digest(prior484.digest) and current.accepts_save_digest(prior952.digest) and current.compatibility_errors.is_empty(),"Exact additive historical semantics: "+str(current.compatibility_errors))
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
	# Genuine previous catalog job absent from 364, with completed and pending work.
	var recent=Production.new(previous)
	check(recent.credit_external("common_reed_culm",30,"actual457:finite") and recent.credit_external("common_reed_fiber",4,"actual457:fiber"),"Previous finite recipe inputs")
	check(recent.start("reed_thatch_handbundle","recent:done","BLD-000031",["fiber.prepare"],2,"Stone Age","station:a"),"Previous added recipe exists")
	advance(recent,3,1)
	check(recent.job("recent:done").status=="completed","Previous completed state")
	check(recent.start("reed_thatch_handbundle","recent:pending","BLD-000031",["fiber.prepare"],1,"Stone Age","station:a") and recent.start("reed_fiber_from_culm","recent:pending2","BLD-000031",["fiber.prepare"],1,"Stone Age","station:b"),"Previous pending stations")
	check(not recent.advance_budget(4,1).complete,"Previous partial calendar")
	var exact_previous:Dictionary=JSON.parse_string(JSON.stringify(recent.snapshot(),"",true,true))
	var migrated=Production.new(current)
	check(migrated.restore(exact_previous) and same(recent.snapshot(),migrated.snapshot()),"Exact 457 progressed migration")
	advance(recent,8,1);advance(migrated,8,100)
	check(same(recent.snapshot(),migrated.snapshot()) and migrated.audit().valid,"Exact 457 resumed continuation")
	var added_now=Production.new(current)
	check(added_now.credit_external("common_reed",10,"new:whole_reed") and added_now.start("reed_fiber_from_whole_reed","new:job","BLD-000031",["fiber.prepare"],2,"Stone Age","new:station"),"New current recipe job")
	forged=added_now.snapshot();forged.catalog_digest=previous.digest
	check(not migrated.restore(forged),"457 digest cannot contain new 461 recipe")
	# Authentic exact 461 predecessor with pending 461-only jobs and a
	# partially applied hour, resumed under the new catalog without loss.
	var source461=Production.new(latest_ancestor)
	check(source461.credit_external("common_reed",20,"actual461:reed") and source461.credit_external("willow_twig",10,"actual461:twig"),"Exact 461 finite predecessor input")
	check(source461.start("reed_fiber_from_whole_reed","461:done","BLD-000031",["fiber.prepare"],2,"Stone Age","station:r"),"461-only completed recipe")
	advance(source461,3,1)
	check(source461.job("461:done").status=="completed","461-only actual completed")
	check(source461.start("reed_fiber_from_whole_reed","461:pending","BLD-000031",["fiber.prepare"],1,"Stone Age","station:r") and source461.start("split_willow_twig","461:pending2","BLD-000133",["wood.basic"],1,"Stone Age","station:t"),"461-only pending jobs")
	check(not source461.advance_budget(4,1).complete,"461 partially applied hour")
	var snap461:Dictionary=JSON.parse_string(JSON.stringify(source461.snapshot(),"",true,true))
	var dest461=Production.new(current)
	check(dest461.restore(snap461) and same(source461.snapshot(),dest461.snapshot()),"Exact 461 progressed migration")
	advance(source461,8,1);advance(dest461,8,100)
	check(same(source461.snapshot(),dest461.snapshot()) and dest461.audit().valid,"Exact 461 continuation and conservation")
	var current_only=Production.new(current)
	check(current_only.credit_external("fir_log",10,"new:fir") and current_only.start("split_fir_log","new:firjob","BLD-000133",["wood.basic"],1,"Stone Age","new:yard"),"Actual 464-only recipe")
	var forged461:Dictionary=current_only.snapshot();forged461.catalog_digest=latest_ancestor.digest
	check(not dest461.restore(forged461),"461 digest cannot contain 464-only job")
	# Exact Core21 464 catalog job; test true mid-hour migration plus a forged new recipe.
	var source464=Production.new(prior464)
	check(source464.credit_external("fir_log",20,"actual464:fir") and source464.credit_external("larch_log",10,"actual464:larch"),"Exact 464 finite predecessor stock")
	check(source464.start("split_fir_log","464:done","BLD-000133",["wood.basic"],2,"Stone Age","station:fir"),"464-only completed recipe")
	advance(source464,2,1)
	check(source464.job("464:done").status=="completed","Actual 464 predecessor job")
	check(source464.start("split_fir_log","464:pending","BLD-000133",["wood.basic"],1,"Stone Age","station:fir") and source464.start("split_larch_log","464:pending2","BLD-000133",["wood.basic"],1,"Stone Age","station:larch"),"464-only pending jobs")
	check(not source464.advance_budget(3,1).complete,"464 partial hour")
	var snap464:Dictionary=JSON.parse_string(JSON.stringify(source464.snapshot(),"",true,true))
	var dest464=Production.new(current)
	check(dest464.restore(snap464) and same(source464.snapshot(),dest464.snapshot()),"Exact 464 partial migration")
	advance(source464,8,1);advance(dest464,8,100)
	check(same(source464.snapshot(),dest464.snapshot()) and dest464.audit().valid,"Exact 464 resumed continuation")
	var new_only=Production.new(current)
	check(new_only.credit_external("common_reed",10,"new:reeds") and new_only.start("sort_whole_reed_culms","476:new","BLD-000031",["fiber.prepare"],1,"Stone Age","station:hearth"),"Actual new recipe absent from 464")
	var forged464:Dictionary=new_only.snapshot();forged464.catalog_digest=prior464.digest
	check(not dest464.restore(forged464),"464 digest cannot contain 476-only recipe")
	# Exact 476 ancestor: actual completed + partial pending jobs, then
	# deterministic continuation through the new 484 catalog.
	var source476=Production.new(prior476)
	check(source476.credit_external("common_reed",20,"476:reeds") and source476.credit_external("pumice",10,"476:volcanic"),"Exact 476 ancestor finite stock")
	check(source476.start("sort_whole_reed_culms","476:done","BLD-000031",["fiber.prepare"],1,"Stone Age","station:hearth"),"476-specific actual completed work")
	advance(source476,5,1)
	check(source476.job("476:done").status=="completed","476 actual completed job")
	check(source476.start("sort_whole_reed_culms","476:pending","BLD-000031",["fiber.prepare"],1,"Stone Age","station:hearth") and source476.start("hand_sort_pumice_gravel","476:pending2","BLD-000031",["stone.aggregate"],1,"Stone Age","station:second"),"476-specific pending work")
	check(not source476.advance_budget(6,1).complete,"476 scheduler genuinely partial")
	var snap476:Dictionary=JSON.parse_string(JSON.stringify(source476.snapshot(),"",true,true))
	var dest476=Production.new(current)
	check(dest476.restore(snap476) and same(source476.snapshot(),dest476.snapshot()),"Exact 476 partial save migration")
	advance(source476,20,1);advance(dest476,20,100)
	check(same(source476.snapshot(),dest476.snapshot()) and dest476.audit().valid,"Exact deterministic continuation of 476 partial work")
	var new484=Production.new(current)
	check(new484.credit_external("river_pebble",10,"484:pebbles") and new484.start("starter_hand_grade_river_gravel","484:new","BLD-000031",["stone.aggregate"],1,"Stone Age","station:hearth"),"484-specific actual recipe")
	var forged476:Dictionary=new484.snapshot();forged476.catalog_digest=prior476.digest
	check(not dest476.restore(forged476),"476 digest cannot contain 484-only job")
	# Exact 484 starting snapshot now adds two new resource IDs. Preserve
	# every old resource definition and an actual pending partial-hour job.
	var source484=Production.new(prior484)
	check(source484.credit_external("river_pebble",20,"484:pebbles") and source484.credit_external("oak_branch",5,"484:branches"),"Exact 484 real finite recipe inputs")
	check(source484.start("starter_hand_grade_river_gravel","484:completed","BLD-000031",["stone.aggregate"],1,"Stone Age","station:h1"),"484-only job runs")
	advance(source484,12,1)
	check(source484.job("484:completed").status=="completed","Exact 484 completed job")
	check(source484.start("starter_hand_grade_river_gravel","484:pending","BLD-000031",["stone.aggregate"],1,"Stone Age","station:h1") and source484.start("starter_hand_split_oak_branch","484:pending2","BLD-000031",["wood.basic"],1,"Stone Age","station:h2"),"484-only pending jobs")
	check(not source484.advance_budget(13,1).complete,"484 actual partial hour")
	var snap484:Dictionary=JSON.parse_string(JSON.stringify(source484.snapshot(),"",true,true))
	var dest484=Production.new(current)
	check(dest484.restore(snap484) and same(source484.snapshot(),dest484.snapshot()),"Exact 484 resource subset and partial save migration")
	advance(source484,24,1);advance(dest484,24,100)
	check(same(source484.snapshot(),dest484.snapshot()) and dest484.audit().valid,"Exact 484 resumable deterministic continuation")
	for ancestor in [old,previous,latest_ancestor,prior464,prior476,prior484]:
		check(current.save_resource_allowed(ancestor.digest,"hazelnut") and not current.save_resource_allowed(ancestor.digest,"camp_dried_wild_forage") and not current.save_resource_allowed(ancestor.digest,"camp_fruit_nut_ration"),"Old digest exact resource subset "+ancestor.digest)
	var prior490=Catalog.new(EXACT_490)
	check(prior490.valid and prior490.list_recipes().size()==490 and current.accepts_save_digest(prior490.digest),"Exact authored 490 predecessor accepted")
	var source490=Production.new(prior490)
	check(source490.credit_external("wild_pear",6,"490:pear") and source490.credit_external("dry_firewood",1,"490:fuel") and source490.start("camp_dry_wild_pear","490:pending","BLD-000031",["food.hearth"],1,"Stone Age","station:hearth"),"490 prior recipe pending")
	advance(source490,24,1)
	var snap490:Dictionary=JSON.parse_string(JSON.stringify(source490.snapshot(),"",true,true))
	var dest490=Production.new(current)
	check(dest490.restore(snap490) and same(source490.snapshot(),dest490.snapshot()),"490 exact pending save migration")
	advance(source490,49,1);advance(dest490,49,100)
	check(same(source490.snapshot(),dest490.snapshot()) and dest490.audit().valid,"490 exact deterministic continuation")
	var fresh500=Production.new(current)
	check(fresh500.credit_external("blueberry",6,"500:fruit") and fresh500.credit_external("dry_firewood",1,"500:fuel") and fresh500.start("camp_dry_blueberry","500:new","BLD-000031",["food.hearth"],1,"Stone Age","station:hearth"),"500 new recipe pending")
	var forged490:Dictionary=fresh500.snapshot();forged490.catalog_digest=prior490.digest
	check(not dest490.restore(forged490),"490 digest cannot claim 500-only recipe")
	var new490=Production.new(current)
	check(new490.credit_external("wild_pear",6,"490:pear") and new490.credit_external("dry_firewood",1,"490:fuel") and new490.start("camp_dry_wild_pear","490:new","BLD-000031",["food.hearth"],1,"Stone Age","station:hearth"),"490 actual new recipe")
	var forged484:Dictionary=new490.snapshot();forged484.catalog_digest=prior484.digest
	check(not dest484.restore(forged484),"484 digest rejects 490-only pending recipe")
	# Generic trusted external-credit API is fixture-only here; a real old
	# save may not claim an ID introduced in the new catalog, even if conserved.
	var raw=Production.new(current)
	check(raw.credit_external("camp_dried_wild_forage",3,"490:new:resource"),"Actual validated current resource for adversarial save fixture")
	var old_stock:Dictionary=raw.snapshot();old_stock.catalog_digest=prior484.digest
	check(not dest484.restore(old_stock),"Old digest rejects new canonical inventory resource")
	check(raw.reserve_inputs({"camp_dried_wild_forage":3},"fixture:held") and raw.consume_reservation("fixture:held"),"Fixture new stock consumed, old save inventory now empty")
	var old_external:Dictionary=raw.snapshot();old_external.catalog_digest=prior484.digest
	check(not dest484.restore(old_external),"Old digest rejects new resource hidden only in consumed external receipt")
	var old_released:Dictionary=Production.new(prior484).snapshot()
	old_released.reservations["fixture:released"]={"status":"released","requirements":{"camp_fruit_nut_ration":1},"hour":0}
	check(not dest484.restore(old_released),"Old digest rejects new resource hidden in released non-recipe reservation")
	# Changing only truly added metadata keeps older subsets valid; changing
	# a single historical resource's definition invalidates all old digests.
	var subset_changed:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/production_catalog.json"))
	subset_changed.resources.camp_dried_wild_forage.uses="new definition changed for QA"
	var subset_file=FileAccess.open("user://food_resource_subset_test.json",FileAccess.WRITE);subset_file.store_string(JSON.stringify(subset_changed,"",true,true));subset_file.close()
	var subset_catalog=Catalog.new("user://food_resource_subset_test.json")
	check(subset_catalog.valid and subset_catalog.accepts_save_digest(prior484.digest) and not subset_catalog.accepts_save_digest(prior490.digest),"Metadata added in 490 remains outside pre-490 subsets but protected by 490")
	subset_changed.resources.wild_pear.uses="old definition changed for QA"
	subset_file=FileAccess.open("user://food_resource_subset_changed_old_test.json",FileAccess.WRITE);subset_file.store_string(JSON.stringify(subset_changed,"",true,true));subset_file.close()
	var historical_changed=Catalog.new("user://food_resource_subset_changed_old_test.json")
	check(historical_changed.valid and not historical_changed.accepts_save_digest(prior484.digest) and not historical_changed.accepts_save_digest(old.digest),"Changed historical resource metadata rejects ancestor")
	var changed:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/production_catalog.json"))
	for r in changed.recipes:
		if r.id=="split_oak_log":r.min_hours+=1
	var f=FileAccess.open("user://production_altered_test.json",FileAccess.WRITE);f.store_string(JSON.stringify(changed,"",true,true));f.close()
	var altered=Catalog.new("user://production_altered_test.json")
	check(altered.valid and not altered.accepts_save_digest(old.digest) and not altered.accepts_save_digest(previous.digest) and not altered.accepts_save_digest(latest_ancestor.digest) and not altered.accepts_save_digest(prior464.digest) and not altered.accepts_save_digest(prior476.digest) and not altered.accepts_save_digest(prior484.digest),"Changed valid recipe rejects historical digest")
	check(not Production.new(altered).restore(historic),"No unsafe semantic migration")
	print("ADDITIVE_QA: old=",old.digest," current=",current.digest," preserved_state=",JSON.stringify(resumed.snapshot(),"",true,true).sha256_text()," failures=",failures)
	quit(1 if failures else 0)
