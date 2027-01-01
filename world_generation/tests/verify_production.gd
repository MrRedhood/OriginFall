extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
var failures:=0
func check(v:bool,msg:String)->void:
	if not v:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func advance(e:RefCounted,tick:int,budget:int)->void:
	var guard:=0
	while not e.advance_budget(tick,budget).complete:
		guard+=1
		if guard>100000:check(false,"scheduler did not complete");return
func run()->void:
	var data=Catalog.new()
	check(data.valid,"Catalog validation: "+str(data.errors))
	if not data.valid:quit(1);return
	var prior952=Catalog.new("res://tests/fixtures/production_catalog_952.json")
	check(prior952.valid and prior952.digest=="17513d27c4ba396ff8134fef4262f8b120b357ae5118d64db037bee487259496" and prior952.resource_ids().size()==2652 and prior952.list_recipes().size()==952 and data.accepts_save_digest(prior952.digest),"Exact 952 predecessor catalog and compatibility")
	check(data.resource_ids().size()==2729 and data.list_recipes().size()==1072,"Exact latest 2729 canonical resource IDs and 1072 authored recipes")
	check(data.recipes_for_output("flatbread").size()==18,"Output query")
	check(data.list_recipes("Stone Age","BLD-000133").size()==20,"Era/station query")
	check(data.list_recipes("Industrial","PBL-000018").size()==11 and data.workstation("PBL-000157").name=="Electronic circuit board assembly factory","Checked priority industrial station query")
	check(data.resource("oak_log").name=="Oak log" and data.resource("oak_log").has("uses"),"Exact metadata")
	check(data.dependency_report().cycles.is_empty(),"No cycles")
	# Key-count validation follows the actual approved registry. Verify a
	# dense legitimate test fixture with one finite unit of every resource.
	var dense=Production.new(data)
	var dense_ok:=true
	for rid in data.resource_ids():
		dense_ok=dense_ok and dense.credit_external(rid,1,"dense:"+rid)
	check(dense_ok and dense.inventory_snapshot().size()==data.resource_count(),"All approved stock keys supported")
	var dense_peer=Production.new(data)
	check(dense_peer.restore(dense.snapshot()) and dense_peer.snapshot()==dense.snapshot() and dense_peer.audit().valid,"Dense approved resource registry save restore")
	var copy=data.recipe("brick_from_clay");copy.inputs.clear()
	check(not data.recipe("brick_from_clay").inputs.is_empty(),"Read-only view")
	# Presentation escrow is derived from actual immutable owner receipts,
	# including transfers and loss. It never changes what's available.
	var held_owner=Production.new(data)
	check(held_owner.credit_external("oak_log",20,"test:held-log") and held_owner.reserve_inputs({"oak_log":10},"cache:qa:lot1"),"Actual available stock moved into local hold")
	check(held_owner.available("oak_log")==10 and held_owner.reserved_stock_snapshot()=={"oak_log":10} and held_owner.audit().valid,"Held stock separate from available")
	var held_copy:Dictionary=held_owner.reserved_stock_snapshot()
	held_copy.oak_log=999
	check(held_owner.reserved_stock_snapshot()=={"oak_log":10},"Held presentation cannot mutate owner")
	check(held_owner.relocate_local_cargo("cache:qa:lot1","haul:cargo:qa") and held_owner.reserved_stock_snapshot()=={"oak_log":10},"Moving actual local cargo has no duplicate hold")
	check(held_owner.settle_regional_cargo("haul:cargo:qa","cache:qa:lot2","haul:loss:qa",2) and held_owner.reserved_stock_snapshot()=={"oak_log":8} and held_owner.available("oak_log")==10 and held_owner.audit().valid,"Actual regional loss removes only lost held quantity")
	check(held_owner.credit_external_reserved("rainwater",4,"utility:rain:1:manual:1","raw-water-tank:1:1") and held_owner.reserved_stock_snapshot()=={"oak_log":8,"rainwater":4} and held_owner.available("rainwater")==0,"Atomic rainwater acquisition is held, not available")
	var held_peer=Production.new(data)
	check(held_peer.restore(JSON.parse_string(JSON.stringify(held_owner.snapshot()))) and held_peer.reserved_stock_snapshot()==held_owner.reserved_stock_snapshot() and held_peer.audit()==held_owner.audit(),"Validated restore derives all current holds, no new schema")
	var held_bad:Dictionary=held_owner.snapshot();held_bad.inventory.oak_log+=1
	check(not held_peer.restore(held_bad) and held_peer.reserved_stock_snapshot()==held_owner.reserved_stock_snapshot(),"Rejected restore preserves live held projection")
	check(held_owner.release_reservation("cache:qa:lot2") and held_owner.available("oak_log")==18 and held_owner.reserved_stock_snapshot()=={"rainwater":4},"Actual released cargo becomes available once")
	check(held_owner.consume_reservation("raw-water-tank:1:1") and held_owner.reserved_stock_snapshot().is_empty() and held_owner.audit().valid,"Consumed held stock does not appear as spendable")
	var e=Production.new(data)
	check(e.inventory_snapshot().is_empty(),"No free stock")
	check(e.credit_external("oak_log",30,"src:forest:1"),"Accepted external stock")
	check(not e.credit_external("oak_log",30,"src:forest:1"),"No duplicate transfer")
	check(not e.credit_external("fake_resource",30,"src:fake"),"Unknown resource")
	check(not e.reserve_inputs({"oak_log":31},"build:hut:stage:0"),"Atomic missing requirement")
	check(e.available("oak_log")==30,"No partial debit")
	check(e.reserve_inputs({"oak_log":5},"build:hut:stage:0"),"Construction escrow")
	check(e.available("oak_log")==25 and e.reservation("build:hut:stage:0").status=="reserved","Held stock")
	check(e.release_reservation("build:hut:stage:0"),"Return escrow")
	check(not e.release_reservation("build:hut:stage:0"),"No duplicate release")
	check(e.available("oak_log")==30,"Conserved")
	check(e.reserve_inputs({"oak_log":3},"build:hut:stage:1") and e.consume_reservation("build:hut:stage:1"),"Construction consumption")
	check(not e.consume_reservation("build:hut:stage:1") and e.available("oak_log")==27,"No double spend")
	check(not e.start("split_oak_log","job:1","BLD-000133",[]),"Missing tech")
	check(not e.start("split_oak_log","job:1","BLD-000134",["wood.basic"]),"Wrong station")
	check(e.start("split_oak_log","job:1","BLD-000133",["wood.basic"],1,"Stone Age","hut:split:1"),"Accepted job")
	check(e.station_busy("hut:split:1") and e.available("oak_log")==17,"Station lock and stock reserved")
	check(not e.consume_reservation("production:job:1"),"Internal escrow protected")
	check(not e.start("split_oak_log","job:duplicate","BLD-000133",["wood.basic"],1,"Stone Age","hut:split:1"),"One job/station")
	check(e.start("split_oak_log","job:2","BLD-000133",["wood.basic"],2,"Stone Age","hut:split:2"),"Separate station works")
	check(e.advance_budget(1,1).complete==false and e.is_tick_pending(),"Bounded partial hour")
	check(not e.cancel("job:1"),"No mutation midtick")
	var snapshot=JSON.parse_string(JSON.stringify(e.snapshot()))
	var resumed=Production.new(data)
	check(resumed.restore(snapshot),"Exact partial save: "+resumed.last_error)
	advance(e,1,1);advance(resumed,1,100)
	check(e.snapshot()==resumed.snapshot(),"Equivalent budget completion")
	check(e.available("green_firewood")==0,"No instant output")
	advance(e,2,2);advance(resumed,2,100)
	check(e.job("job:2").status=="completed" and e.job("job:1").status=="running","Labor and min time enforced")
	check(e.available("green_firewood")==8,"One completed output")
	check(e.set_workers("job:1",0),"Pause")
	advance(e,3,2)
	check(e.available("green_firewood")==8,"Paused no extra stock")
	check(e.set_workers("job:1",1),"Resume")
	advance(e,4,2)
	check(e.available("green_firewood")==16 and e.job("job:1").status=="completed","Second output exactly once")
	check(not e.station_busy("hut:split:1"),"Unlock")
	check(e.credit_external("green_firewood",4,"src:forest:2"),"Explicit imported source")
	check(e.start("dry_firewood","job:3","BLD-000132",["wood.drying"],1,"Stone Age","hut:dry"),"Production chain")
	var held=e.available("green_firewood")
	check(e.cancel("job:3") and e.available("green_firewood")==held+10,"Cancelled job returns exact escrow")
	check(not e.cancel("job:3"),"Cancel idempotent")
	check(e.audit().valid and e.audit().completed_jobs==2 and e.audit().recipe_stock_loss_units==4,"Typed conservation")
	var good=JSON.parse_string(JSON.stringify(e.snapshot()))
	var saved=Production.new(data)
	check(saved.restore(good) and saved.snapshot()==e.snapshot(),"Complete save replay: "+saved.last_error)
	var forged=good.duplicate(true);forged.inventory["green_firewood"]=999
	check(not e.restore(forged) and e.snapshot()==saved.snapshot(),"Atomic forged stock rejection")
	forged=good.duplicate(true);forged.jobs["job:1"].status="cancelled"
	check(not e.restore(forged),"Mismatched escrow rejected")
	forged=good.duplicate(true);forged.reservations["production:orphan"]={"status":"reserved","requirements":{"oak_log":1},"hour":4}
	check(not e.restore(forged),"Orphan receipt rejected")
	check(not e.execute_command({"api":99,"action":"start"}).ok,"Versioned command")
	check(not e.execute_command({"api":1,"action":"credit_external"}).ok,"No player stock grant")
	var full=Production.new(data)
	check(full.credit_external("oak_log",10,"src:1") and full.credit_external("green_firewood",1000000000,"src:2"),"Capacity fixture")
	check(full.start("split_oak_log","j","BLD-000133",["wood.basic"],2),"Job with full output depot")
	advance(full,2,1)
	check(full.job("j").status=="blocked_output" and full.reservation("production:j").status=="reserved","Overflow safely blocked")
	check(full.reserve_inputs({"green_firewood":8},"building:stage") and full.consume_reservation("building:stage"),"Free space via valid consumption")
	advance(full,3,1)
	check(full.job("j").status=="completed" and full.available("green_firewood")==1000000000 and full.audit().valid,"Blocked output resumes")
	# Exhaust all recipe paths with finite, explicit synthetic upstream seed stock.
	var executed:=0
	var eras:Dictionary={}
	for r in data.list_recipes():
		var fixture=Production.new(data)
		var receipt_no:=0
		for id in r.inputs:
			receipt_no+=1
			check(fixture.credit_external(id,int(r.inputs[id]),"test:source:"+str(receipt_no)),"Fixture receipt "+r.id)
		check(fixture.start(r.id,"one",r.workstation,[r.tech],int(r.max_workers),r.era,"test:station"),"Recipe start "+r.id)
		var hours:=maxi(int(r.min_hours),ceili(float(r.labor_hours)/float(r.max_workers)))
		advance(fixture,hours,1)
		check(fixture.job("one").status=="completed","Recipe completion "+r.id)
		for id in r.outputs:
			check(fixture.available(id)==int(r.outputs[id]),"Exact output "+r.id+" / "+id)
		check(fixture.audit().valid,"Reconciliation "+r.id)
		executed+=1;eras[r.era]=int(eras.get(r.era,0))+1
	check(executed==data.list_recipes().size() and eras.size()==11,"All recipe reference fixtures and 11 eras exercised")
	var chain=Production.new(data)
	check(chain.credit_external("bread_wheat",20,"farm:harvest:1"),"Chain wheat")
	check(chain.credit_external("spring_water",10,"well:bucket:1"),"Chain water")
	check(chain.credit_external("oak_log",20,"forest:stock:1"),"Chain wood")
	check(chain.start("split_oak_log","split1","BLD-000133",["wood.basic"],2,"Stone Age","splitter1"),"Chain source logs")
	advance(chain,2,10)
	check(chain.start("split_oak_log","split2","BLD-000133",["wood.basic"],2,"Stone Age","splitter1"),"Chain second logs")
	advance(chain,4,10)
	check(chain.start("dry_firewood","dry","BLD-000132",["wood.drying"],2,"Stone Age","dryer"),"Chain drying")
	check(chain.start("mill_bread_wheat","mill","BLD-000075",["food.mill"],2,"Neolithic","mill"),"Chain milling")
	advance(chain,28,10)
	check(chain.start("flatbread_wheat_flour","bake","BLD-000078",["food.baking"],2,"Neolithic","oven"),"Chain baking from produced stock")
	advance(chain,31,10)
	check(chain.available("flatbread")==9 and chain.audit().valid,"Integrated wood/wheat to bread chain")
	print("EXHAUSTIVE_RECIPE_FIXTURES: ",executed," by era ",eras)
	var empty=Production.new(data)
	var result=empty.advance_budget(100,3)
	check(result.clock==3 and result.work==3 and not result.complete,"Empty clock bounded")
	print("PRODUCTION_QA: ",data.resource_ids().size()," canonical resources; ",data.list_recipes().size()," recipes, ",data.dependency_report().unique_products," products, 0 dependency cycles; era/tech/station, finite stock, external receipts, construction escrow, bounded labor, pause/cancel, blocked capacity, deterministic partial save and corruption checks.")
	quit(1 if failures else 0)
