extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Training=preload("res://game/scripts/city_training_buildings.gd")
const Policy=preload("res://game/scripts/city_construction_upgrades.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var radius:=892062058.076
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
var errors:=0
var checks:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors+=1;printerr("FAIL "+label)
func advance(c,target:int,budget:int)->void:
	for i in 10000:
		var step:Dictionary=c.advance_budget(target,budget)
		if not step.ok:check(false,"advance valid");return
		if not step.pending:return
	check(false,"bounded advance completes")
# Isolated actual construction/salvage and job ledger. Other records are
# synthetic fixture acquisitions but admitted only through real stock APIs.
func _large_restore_benchmark(world,catalog,defs,stock,owner)->void:
	var ledger=Production.new(catalog)
	check(ledger.restore(stock.snapshot()),"Benchmark copies actual paid demolition stock")
	var c=Construction.new()
	check(c.configure(world,ledger,defs,0,3) and c.restore(owner.snapshot()),"Benchmark copies actual completed demolition history")
	var definition:Dictionary=c.definition("BLD-000133")
	for stage in definition.stages:
		for res in stage.materials:
			check(ledger.credit_external(res,int(stage.materials[res]),"fixture:big-workyard:"+str(res)+":"+str(checks)),"Paid finite workyard construction material")
	var plan:Dictionary=c.place("BLD-000133",0,100.0/world.radius,c.current_day(),["stone_tools","wood.basic"],true,"Stone Age")
	check(plan.ok,"Actual benchmark workyard planned")
	if not plan.ok:return
	advance(c,c.current_day()+20,1000)
	check(c.is_operational(plan.instance.id),"Actual benchmark workyard completed")
	if not c.is_operational(plan.instance.id):return
	check(ledger.credit_external("oak_log",100,"fixture:big-workyard:logs"),"Finite explicit workshop logs")
	var jobs:=0
	for i in 10000:
		var result:Dictionary=c.start_recipe(plan.instance.id,"split_oak_log",["wood.basic"],"Stone Age",1)
		if not result.ok or not c.cancel_recipe(result.job_id).ok:break
		jobs+=1
	check(jobs==10000,"All 10k genuine construction-owned jobs admitted and cancelled")
	var reservations:=0
	for i in 20000:
		var receipt:="fixture:construction-release:%05d"%i
		if not ledger.reserve_inputs({"oak_log":1},receipt) or not ledger.release_reservation(receipt):break
		reservations+=1
	var credits:=0
	var required:int=ledger.receipt_capacity_remaining()-10000
	for i in required:
		if not ledger.credit_external("oak_branch",1,"fixture:construction-credit:%05d"%i):break
		credits+=1
	check(reservations==20000 and credits==required and ledger.receipt_capacity_remaining()==10000 and ledger.audit().valid,"90k typed receipts, real job history and exact stock conservation")
	var state:Dictionary=c.snapshot()
	var counts:Dictionary=ledger.ledger_capacity_counts()
	var times:Array[int]=[]
	var initial_static:=OS.get_static_memory_usage()
	var peer=Construction.new()
	for i in 7:
		peer=Construction.new()
		check(peer.configure(world,ledger,defs,0,3),"Independent benchmark construction validator")
		var started:=Time.get_ticks_usec()
		var ok:bool=peer.restore(state)
		times.append(Time.get_ticks_usec()-started)
		check(ok and peer.snapshot()==state,"Exact construction, job and demolition state restored")
	times.sort()
	print("CONSTRUCTION_LEDGER_RESTORE_BENCHMARK receipts=",counts.receipts," jobs=",counts.jobs," demolition_receipts=",c.expected_demolition_external_ids().size()," restore_7_usec=",times," median_us=",times[3]," static_before_bytes=",initial_static," global_static_peak_bytes=",OS.get_static_memory_peak_usage()," owner_sha256=",JSON.stringify(state,"",true,true).sha256_text())
	check(ledger.ledger_capacity_counts()==counts and ledger.audit().valid,"Repeated full construction restores preserve stock")
	var bad:Dictionary=state.duplicate(true)
	bad.buildings[0].demolition.resources.clear()
	check(not peer.restore(bad) and peer.snapshot()==state,"Missing exact demolition refund rejected atomically")
	check(ledger.credit_external("oak_log",1,"demolition:BUILD-99999999:oak_log"),"Explicit orphan refund fixture")
	check(not peer.restore(state) and peer.snapshot()==state,"Unowned refund rejected atomically")

func _initialize()->void:call_deferred("run")
func run()->void:
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var world:=FixtureWorld.new()
	var catalog=Catalog.new()
	var stock=Production.new(catalog)
	var c=Construction.new()
	check(c.configure(world,stock,defs,0,3),"configured")
	var id:="BLD-000132"
	var techs:Array=["stone_tools","wood.basic","wood.drying",Policy.ORGANIZATION,Policy.MECHANIZATION,Policy.ADVANCED_EFFICIENCY]
	var base:Dictionary=c.definition(id)
	var effective:Dictionary=c.upgraded_placement_definition(id,0,0,techs,"cobble_timber_stand")
	check(effective.construction_efficiency.speed_pct==20 and effective.construction_efficiency.material_pct==10,"bounded speed / 10% material")
	check(c.construction_upgrade_effects([Policy.ORGANIZATION]).speed_pct==0,"no training building no specialist")
	check(Policy.speed([Policy.ORGANIZATION,Policy.MECHANIZATION],true)==20,"cap including qualified professional")
	check(effective.stages[0].materials.oak_log==18 and effective.stages[0].materials.cobble==6,"real alternative material, rounded up")
	for stage in effective.stages:
		for r in stage.materials:
			check(stock.credit_external(r,int(stage.materials[r])*2,"fixture:"+str(checks)+":"+r),"fixture stock")
	var a:Dictionary=c.place(id,0.0,0.0,0,techs,false,"Stone Age",0,"cobble_timber_stand")
	check(a.ok,"research-enabled placement "+str(a))
	if not a.ok:quit(1);return
	var placed:String=a.instance.id
	advance(c,1,1)
	check(c.get_instance(placed).stage_labor==9 and c.get_instance(placed).labor_remainder==60,"exact fractional 20% rate")
	check(stock.reservation("build:"+placed+":stage:0").requirements.oak_log==18,"actual material reservation discounted")
	var replay=Production.new(catalog)
	check(replay.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))),"paired stock restored")
	var c2=Construction.new()
	check(c2.configure(world,replay,defs,0,3),"replay configured")
	check(c2.restore(JSON.parse_string(JSON.stringify(c.snapshot()))),"upgraded stage plus remainder roundtrip")
	advance(c,2,1);advance(c2,2,1000)
	check(c.get_instance(placed).stage_labor==19 and c.get_instance(placed).labor_remainder==20,"fractional accumulation real")
	check(c.get_instance(placed)==c2.get_instance(placed),"budget-independent progression")
	advance(c,40,100)
	check(c.is_operational(placed),"actual construction complete")
	var zero:Dictionary=c.demolition_quote(placed,[])
	check(zero.ok and zero.resources.is_empty(),"starter no refund")
	for pair in [[Policy.SALVAGE,20],[Policy.RECOVERY,35],[Policy.RECYCLING,50]]:
		var quote:Dictionary=c.demolition_quote(placed,[pair[0]])
		check(quote.ok and quote.refund_pct==pair[1],"researched salvage rate %s"%pair[1])
	var before:Dictionary=stock.inventory_snapshot()
	var q:Dictionary=c.demolition_quote(placed,[Policy.RECYCLING])
	var demolished:Dictionary=c.demolish(placed,[Policy.RECYCLING])
	check(demolished.ok and not c.is_operational(placed) and c.instance_count()==0,"demolition removes functional footprint")
	for res in q.resources:check(stock.available(res)==int(before.get(res,0))+int(q.resources[res]),"exact credited salvage "+res)
	check(not c.demolish(placed,[Policy.RECYCLING]).ok and stock.audit().valid,"duplicate blocked and audited")
	check(c.expected_demolition_external_ids().size()==q.resources.size(),"cross-owner exact receipt IDs")
	var re=Production.new(catalog)
	check(re.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))),"demolition stock restore")
	var c3=Construction.new();check(c3.configure(world,re,defs,0,3),"demolition reconfigure")
	check(c3.restore(JSON.parse_string(JSON.stringify(c.snapshot()))),"demolition state restore")
	_large_restore_benchmark(world,catalog,defs,stock,c)
	var bad:Dictionary=c.snapshot()
	bad.buildings[0].demolition.resources.clear()
	check(not c3.restore(bad),"tampered refund rejected")
	var next:Dictionary=c.place(id,0,0,40,["stone_tools"])
	check(next.ok,"demolished footprint reusable")
	if next.ok:
		for stage in base.stages:
			for res in stage.materials:check(stock.credit_external(res,int(stage.materials[res]),"fixture:"+str(checks)+":"+res),"second fixture stock")
		advance(c,90,100)
		var no_refund_before:Dictionary=stock.inventory_snapshot()
		check(c.demolish(next.instance.id,[]).ok and stock.inventory_snapshot()==no_refund_before,"actual zero-refund starter demolition")
		check(stock.audit().valid,"zero-refund conservation")
	var ts=Production.new(catalog)
	var training=Construction.new()
	var expanded:=Training.expand(defs)
	check(training.configure(world,ts,expanded,0,3),"actual training catalog validated")
	var professional:Array=["stone_tools","wood.basic",Policy.ORGANIZATION]
	# All three actual compact workshop meshes have distinct honest schematic
	# cards through both UI routes; no cold authored geometry is loaded.
	var card_digests:Dictionary={}
	for training_id in Training.IDS:
		var td:Dictionary=training.definition(training_id)
		var mesh:=Training.mesh(training_id);var pic:=Training.picture(training_id)
		check(td.get("procedural_training",false) and td.pack_file=="" and mesh!=null and mesh.get_aabb().size.x<=td.site_width_m and mesh.get_aabb().size.z<=td.site_depth_m,"Exact compact training geometry "+training_id)
		check(pic!=null and pic.get_size()==Vector2(128,128) and Art.picture(training_id)==pic and Art.v1_picture(training_id)==pic and pic!=Art.icon("Craft"),"Actual dedicated workshop schematic through both card routes "+training_id)
		if pic!=null:card_digests[pic.get_image().get_data().hex_encode().sha256_text()]=true
	check(card_digests.size()==Training.IDS.size(),"Three distinct bounded workshop cards")
	var tr:Dictionary=training.definition("BLD-000864")
	for stage in tr.stages:
		for r in stage.materials:check(ts.credit_external(r,int(stage.materials[r]),"fixture:"+str(checks)+":"+r),"training finite inputs")
	var site:Dictionary=training.place(tr.id,0,0,0,professional,false,"Neolithic")
	check(site.ok,"actual carpentry training project")
	if site.ok:
		check(training.construction_upgrade_effects(professional).speed_pct==0,"unfinished training grants no bonus")
		advance(training,30,100)
		check(training.is_operational(site.instance.id),"training completed with paid work")
		check(training.construction_upgrade_effects(professional).speed_pct==5,"operational school grants specialist bonus")
		check(not training.demolish(site.instance.id,professional).ok,"training cannot be demolished while history relies on it")
		var other:Dictionary=training.place("BLD-000001",.0001,0,30,professional)
		check(other.ok and other.instance.construction_upgrade.speed_pct==5 and other.instance.construction_upgrade.training_source==site.instance.id,"new project's specialist origin proven")
		var saved_training:Dictionary=training.snapshot()
		var tc=Construction.new()
		check(tc.configure(world,ts,expanded,0,3) and tc.restore(JSON.parse_string(JSON.stringify(saved_training))),"training source roundtrip")
		if other.ok:
			saved_training.buildings[1].construction_upgrade.training_source="BUILD-00999999"
			check(not tc.restore(saved_training),"nonexistent training source rejected")
	print("CONSTRUCTION_UPGRADES_QA checks=%d failures=%d"%[checks,errors])
	quit(1 if errors else 0)
