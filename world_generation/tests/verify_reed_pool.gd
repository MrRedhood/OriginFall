extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
var checks:=0
var failures:=0
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func cmd(request:String,source:String,n:int)->Dictionary:return {"api":1,"action":"gather_loose","request_id":request,"source_id":source,"quantity":n}
func actual_reeds(w)->Array[Dictionary]:
	var out:Array[Dictionary]=[];var seen:Dictionary={};var attempts:=0
	for cell in range(w.environment.provinces.size()):
		if int(w.environment.provinces[cell]) not in [21,22,23,24,25,36]:continue
		var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
		var sample:Dictionary=w.sample(ll[0],ll[1],180)
		if sample.water!="none" or not 171 in w.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,ll[0]):continue
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1]);attempts+=1
		for z in range(-1,2):
			for x in range(-1,2):
				for item in view.natural_instances(Vector2i(x,z),180):
					if item.asset!="PLT-000171" or seen.has(item.id):continue
					seen[item.id]=true;out.append(item)
					if out.size()>=8:return out
		if attempts>=64:break
	return out
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference atlas")
	var plants=Plants.new(w.world_seed);var e=Ecology.new();ck(e.initialize(w,plants,null,true),"Actual ecology")
	var c=Catalog.new();var stock=Stock.new(c);var loose=Loose.new(e,stock);ck(loose.valid and stock.inventory_snapshot().is_empty(),"No initial inventory")
	var reeds:=actual_reeds(w);ck(reeds.size()>=4,"Actual seeded wetland reeds")
	if reeds.size()<4:quit(1);return
	for reed in reeds:ck(e.register_plant(reed,true),"Materialized exact seeded reeds "+reed.id)
	var first:Dictionary=reeds[0];var fiber:Dictionary=loose._branch_definition(first.id,"common_reed_fiber",e.plant_locations);var culm:Dictionary=loose._branch_definition(first.id,"common_reed_culm",e.plant_locations);var whole:Dictionary=loose._branch_definition(first.id,"common_reed",e.plant_locations)
	ck(fiber.capacity==culm.capacity and culm.capacity==whole.capacity and loose._pool_id(culm.id)==fiber.id and loose._pool_id(whole.id)==fiber.id,"Shared exact legacy capacity")
	var discovered:Array=loose.discover(first.lat,first.lon,"Stone Age",true)
	ck(discovered.any(func(x):return x.id==fiber.id) and discovered.any(func(x):return x.id==culm.id) and discovered.any(func(x):return x.id==whole.id),"All three actual UI choices")
	var f:Dictionary=loose.gather(cmd("old-fiber",fiber.id,2),first.lat,first.lon,"Stone Age",true)
	ck(f.ok and f.pool_id==fiber.id and stock.available("common_reed_fiber")==2,"Actual finite legacy fiber credit")
	# A schema1 progressed save held only the legacy fiber pool and receipt.
	var prior:=loose.snapshot();prior.schema=1;prior.receipts["old-fiber"].erase("pool_id")
	var legacy=Loose.new(e,stock);ck(legacy.restore(JSON.parse_string(JSON.stringify(prior))),"Progressed schema1 preserves consumed fiber stock")
	ck(legacy.snapshot().schema==Loose.SCHEMA and legacy.receipts["old-fiber"].pool_id==fiber.id and legacy.quote(culm.id,first.lat,first.lon,"Stone Age",true).available==fiber.capacity-2,"Migration reconstructs exact canonical pool; no fresh culm supply")
	# Previous schema2 also migrates exactly, with no newly allocated stock.
	var schema2:Dictionary=legacy.snapshot();schema2.schema=2
	var second_ancestor=Loose.new(e,stock)
	ck(second_ancestor.restore(JSON.parse_string(JSON.stringify(schema2))) and second_ancestor.snapshot()==legacy.snapshot(),"Previous progressed schema2 exact additive migration")
	loose=legacy
	var left:int=fiber.capacity-2
	var x:Dictionary=loose.gather(cmd("new-culm",culm.id,left),first.lat,first.lon,"Stone Age",true)
	ck(x.ok and x.resource_id=="common_reed_culm" and x.pool_id==fiber.id,"Actual culm transfer from remaining shared body")
	ck(loose.sites.size()==1 and loose.renewable_ids.size()==1 and loose.sites[fiber.id].remaining==0 and loose.sites[fiber.id].consumed==fiber.capacity,"Only one finite stock owner and renewable schedule")
	for d in [fiber,culm,whole]:ck(not loose.quote(d.id,first.lat,first.lon,"Stone Age",true).ready,"All exhausted after mixed choice")
	ck(loose.gather(cmd("new-culm",culm.id,left),first.lat,first.lon,"Stone Age",true).replayed and not loose.gather(cmd("new-culm",whole.id,left),first.lat,first.lon,"Stone Age",true).ok,"Exact replay and changed choice refused")
	var good:Dictionary=loose.snapshot();var fs:Dictionary=good.duplicate(true);fs.receipts["new-culm"].pool_id=culm.id
	ck(not loose.validate_snapshot(fs,stock.snapshot(),e.snapshot()),"Forged per-choice pool rejected")
	fs=good.duplicate(true);fs.schema=1
	for id in fs.receipts:fs.receipts[id].erase("pool_id")
	ck(not loose.validate_snapshot(fs,stock.snapshot(),e.snapshot()),"Schema1 cannot masquerade as newer aliased history")
	fs=good.duplicate(true);fs.sites[culm.id]=fs.sites[fiber.id].duplicate(true)
	ck(not loose.validate_snapshot(fs,stock.snapshot(),e.snapshot()),"Duplicate stock site rejected")
	for i in range(1,reeds.size()):
		var reed:Dictionary=reeds[i];var d:Dictionary=loose._branch_definition(reed.id,"common_reed_culm",e.plant_locations)
		if stock.available("common_reed_culm")<10:
			var units:=mini(int(d.capacity),10-stock.available("common_reed_culm"));ck(loose.gather(cmd("culm-"+str(i),d.id,units),reed.lat,reed.lon,"Stone Age",true).ok,"Additional actual reed harvest")
		elif stock.available("common_reed")==0:
			var d2:Dictionary=loose._branch_definition(reed.id,"common_reed",e.plant_locations)
			ck(loose.gather(cmd("whole-"+str(i),d2.id,1),reed.lat,reed.lon,"Stone Age",true).ok,"Whole reed choice uses same aboveground pool")
	ck(stock.available("common_reed_culm")==10 and stock.available("common_reed_fiber")==2 and stock.available("common_reed")==1,"Actual exact thatch recipe inputs gathered, no fixture resource grant")
	var stocksave=JSON.parse_string(JSON.stringify(stock.snapshot()));var lifesave=e.snapshot();var loosesave=JSON.parse_string(JSON.stringify(loose.snapshot()))
	var p2=Plants.new(w.world_seed);var e2=Ecology.new();e2.initialize(w,p2,null,true);var st2=Stock.new(c)
	ck(e2.restore(lifesave) and st2.restore(stocksave),"Exact owners restore")
	var l2=Loose.new(e2,st2);ck(l2.restore(loosesave) and l2.snapshot()==loose.snapshot(),"Exact shared lane save and receipts")
	# Fixture supplies only the explicit station entitlement, never materials.
	ck(stock.start("reed_thatch_handbundle","reed-test","BLD-000031",["fiber.prepare"],2,"Stone Age","fixture:eligible-hearth"),"Actual canonical recipe reserves real gathered inputs")
	ck(stock.available("common_reed_thatch")==0,"No instant output")
	while not stock.advance_budget(3,1).complete:pass
	ck(stock.available("common_reed_thatch")==10 and stock.available("common_reed_culm")==0 and stock.available("common_reed_fiber")==0 and stock.available("common_reed")==1 and stock.audit().valid,"Actual elapsed 3h and 10 thatch, conservation")
	print("REED POOL QA checks=",checks," failures=",failures," first=",first.id," legacy_capacity=",fiber.capacity," actual_reed_sources=",reeds.size()," real_thatch=",stock.available("common_reed_thatch"))
	quit(1 if failures else 0)
