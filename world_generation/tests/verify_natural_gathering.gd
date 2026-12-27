extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Gather=preload("res://game/scripts/natural_gathering.gd")
var errors:=0
func ck(v:bool,m:String)->void:
	if not v:errors+=1;push_error(m)
func _initialize()->void:call_deferred("run")
func command(id:String,source:String,kind:String,units:int)->Dictionary:
	return {"api":1,"action":"gather_plant","request_id":id,"source_id":source,"kind":kind,"quantity":units}
func run()->void:
	var w=World.new()
	print("GATHER_QA starting atlas")
	if not w.load_atlas():push_error("Atlas failed");quit(1);return
	print("GATHER_QA atlas loaded")
	var p=Plants.new(w.world_seed);var e=Ecology.new()
	if not e.initialize(w,p,null,true):push_error("Ecology failed");quit(1);return
	var catalog=Catalog.new();var stock=Stock.new(catalog)
	var bridge=Gather.new(e,stock)
	ck(bridge.valid and bridge.bindings.size()==110,"Exact canonical gather binding validation")
	ck(stock.inventory_snapshot().is_empty(),"No artificial starting supplies")
	# Find actual deterministic wild-fruit and woodland timber candidates.
	var fruit:Dictionary={};var tree:Dictionary={}
	var tries:=0
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i] not in [6,42,44,5,4]:continue
		var c:=Vector2i(i%World.WIDTH,i/World.WIDTH)
		var pos:Array=w.center(c)
		var sample:Dictionary=w.sample(pos[0],pos[1],180)
		if sample.water!="none":continue
		var eligible:Array=w.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,pos[0])
		var suitable:=false
		for idx in eligible:
			var asset:="PLT-%06d"%int(idx)
			var lanes:Dictionary=bridge.bindings.get(asset,{}).get("lanes",{})
			if (fruit.is_empty() and lanes.has("edible")) or (tree.is_empty() and lanes.has("wood")):suitable=true;break
		if not suitable:continue
		var view=w.render_snapshot();view.set_anchor(pos[0],pos[1])
		for z in range(-1,1):
			for x in range(-1,1):
				for item in view.natural_instances(Vector2i(x,z),180):
					var lanes:Dictionary=bridge.bindings.get(item.asset,{}).get("lanes",{})
					if fruit.is_empty() and lanes.has("edible") and catalog.era_allows("Stone Age",catalog.resource(lanes.edible).era):fruit=item
					if tree.is_empty() and lanes.has("wood") and catalog.era_allows("Stone Age",catalog.resource(lanes.wood).era):tree=item
		tries+=1
		if not fruit.is_empty() and not tree.is_empty():break
		if tries>=80:break
	print("GATHER_QA candidate search tries ",tries," fruit ",fruit.get("asset","")," wood ",tree.get("asset",""))
	ck(not fruit.is_empty() and not tree.is_empty(),"Actual generated mapped edible and timber")
	if fruit.is_empty() or tree.is_empty():quit(1);return
	var fruit_resource:String=bridge.bindings[fruit.asset].lanes.edible
	var wood_resource:String=bridge.bindings[tree.asset].lanes.wood
	var bad=fruit.duplicate();bad.id="PLANT:"+str(w.world_seed)+":0:0"
	ck(not bridge.register_candidate(bad,fruit.lat,fruit.lon,true),"Forged procedural identity refused")
	ck(not bridge.register_candidate(fruit,fruit.lat,fruit.lon,false),"Unpermitted selection refused")
	ck(bridge.register_candidate(fruit,fruit.lat,fruit.lon,true),"Actual fruit source materialized")
	ck(bridge.register_candidate(tree,tree.lat,tree.lon,true),"Actual oak source materialized")
	var q=bridge.quote(fruit.id,"edible",fruit.lat,fruit.lon,"Stone Age",true)
	ck(q.ready and q.resource_id==fruit_resource and q.available>0,"Mapped exact fruit stock")
	var before=p.view(fruit.id)
	var rejected=p.transfer_stock(fruit.id,"edible",2,func(_units:int)->bool:return false)
	ck(rejected==0 and p.view(fruit.id)==before,"Rejected sink exact source-row rollback")
	var far=w.geodesic(fruit.lat,fruit.lon,500,0)
	ck(not bridge.gather(command("far",fruit.id,"edible",1),far[0],far[1],"Stone Age",true).ok,"Distance gate")
	ck(not bridge.gather(command("noaccess",fruit.id,"edible",1),fruit.lat,fruit.lon,"Stone Age",false).ok,"Permission gate")
	ck(not bridge.quote(fruit.id,"invalid",fruit.lat,fruit.lon,"Stone Age",true).ready,"Unknown exact stock lane")
	var rec=bridge.gather(command("fruit1",fruit.id,"edible",5),fruit.lat,fruit.lon,"Stone Age",true)
	ck(rec.ok and rec.resource_id==fruit_resource and stock.available(fruit_resource)==5 and p.view(fruit.id).edible==int(before.edible)-5,"Exact finite debit plus canonical credit")
	var replay=bridge.gather(command("fruit1",fruit.id,"edible",5),fruit.lat,fruit.lon,"Stone Age",true)
	ck(replay.ok and replay.replayed and stock.available(fruit_resource)==5 and p.view(fruit.id).edible==int(before.edible)-5,"Idempotent accepted replay")
	ck(not bridge.gather(command("fruit1",fruit.id,"edible",6),fruit.lat,fruit.lon,"Stone Age",true).ok,"Conflicting replay rejected")
	ck(bridge.register_candidate(fruit,fruit.lat,fruit.lon,true) and p.view(fruit.id).edible==int(before.edible)-5,"Revisit never refills")
	var wood_quote=bridge.quote(tree.id,"wood",tree.lat,tree.lon,"Stone Age",true)
	ck(wood_quote.ready and wood_quote.resource_id==wood_resource and wood_quote.whole,"Exact oak wood mapping")
	ck(not bridge.gather(command("partialwood",tree.id,"wood",1),tree.lat,tree.lon,"Stone Age",true).ok,"Partial tree cut denied")
	var wood_units:int=wood_quote.available
	var wood=bridge.gather(command("wood1",tree.id,"wood",wood_units),tree.lat,tree.lon,"Stone Age",true)
	ck(wood.ok and stock.available(wood_resource)==wood_units and p.view(tree.id).stage=="felled" and e.wood_harvested==wood_units,"Finite whole-tree transfer plus authoritative counter")
	ck(not bridge.gather(command("wood2",tree.id,"wood",wood_units),tree.lat,tree.lon,"Stone Age",true).ok,"Tree cannot double fell")
	ck(not bridge.quote("DEP-00001","wood",tree.lat,tree.lon,"Stone Age",true).ready,"Unvalidated geology explicitly blocked")
	ck(not bridge.quote("WATER-1","edible",tree.lat,tree.lon,"Stone Age",true).ready,"Unvalidated water explicitly blocked")
	# Explicitly synthetic crop fixture, not placed in canonical world distribution.
	var crop_id="PLANT:"+str(w.world_seed)+":test:crop"
	ck(p.register_initial(crop_id,"PLT-000070"),"Synthetic wheat source for seed receipt test")
	e.plant_locations[crop_id]={"lat":fruit.lat,"lon":fruit.lon,"asset":"PLT-000070","tile":e.plant_locations[fruit.id].tile}
	e.patches[e.plant_locations[crop_id].tile].plant_ids.append(crop_id)
	var seed=bridge.gather(command("seed1",crop_id,"seed",1),fruit.lat,fruit.lon,"Neolithic",true)
	ck(seed.ok and stock.available("bread_wheat")==1 and p.view(crop_id).seeds==0,"Seed stock independent and finite")
	ck(not bridge.gather(command("seed2",crop_id,"seed",1),fruit.lat,fruit.lon,"Neolithic",true).ok,"No repeat seed harvest")
	ck(stock.audit().valid,"Typed destination conservation")
	var g_save=JSON.parse_string(JSON.stringify(bridge.snapshot()))
	var l_save=e.snapshot()
	var s_save=JSON.parse_string(JSON.stringify(stock.snapshot()))
	ck(bridge.validate_snapshot(g_save,s_save,l_save),"Combined receipt preflight")
	var forged=g_save.duplicate(true);forged.receipts["fruit1"].units=999
	ck(not bridge.validate_snapshot(forged,s_save,l_save),"Forged receipt rejected")
	var missing=g_save.duplicate(true);missing.receipts.erase("wood1")
	ck(not bridge.validate_snapshot(missing,s_save,l_save),"Orphan gather external receipt rejected")
	var p2=Plants.new(w.world_seed);var e2=Ecology.new();e2.initialize(w,p2,null,true)
	var stock2=Stock.new(catalog);ck(stock2.restore(s_save) and e2.restore(l_save),"Owners independently restore")
	var bridge2=Gather.new(e2,stock2)
	ck(bridge2.restore(g_save),"Combined gathering state restored")
	var after_replay=bridge2.gather(command("wood1",tree.id,"wood",wood_units),tree.lat,tree.lon,"Stone Age",true)
	ck(after_replay.ok and after_replay.replayed and stock2.available(wood_resource)==wood_units and e2.wood_harvested==wood_units,"Post-load accepted replay can't debit")
	# Capacity refusal fixture is explicitly synthetic upstream stock.
	ck(stock2.credit_external(fruit_resource,stock2.MAX_STOCK-stock2.available(fruit_resource),"fixture:capacity"),"Capacity fixture")
	var old_stock=p2.view(fruit.id).edible
	ck(not bridge2.gather(command("cap",fruit.id,"edible",1),fruit.lat,fruit.lon,"Stone Age",true).ok and p2.view(fruit.id).edible==old_stock,"Capacity refusal no source loss")
	print("GATHER_QA: actual generated ",fruit.asset," ",fruit.id," transferred 5 ",fruit_resource,"; ",tree.asset," ",tree.id," transferred ",wood_units," ",wood_resource,"; canonical wheat seed fixture; rollback/replay/save/gates. failures=",errors)
	quit(1 if errors else 0)
