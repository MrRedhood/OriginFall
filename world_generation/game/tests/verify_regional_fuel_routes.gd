extends "res://game/tests/verify_stone_age_bootstrap.gd"
## Real reference geography, finite fir/larch/breadfruit timber and ordinary
## manual station. No fixture stock, operator era grant or alternate owner.
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Targets={"PLT-000157":"fir_log","PLT-000159":"larch_log","PLT-000021":"breadfruit_tree_log"}
func find_regional_trees(w)->Dictionary:
	var found:Dictionary={}
	var tries:=0
	for i in range(w.environment.provinces.size()):
		if int(w.environment.provinces[i]) not in [5,7]:continue
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:Dictionary=w.sample(ll[0],ll[1],180)
		if sample.water!="none":continue
		var eligible:Array[int]=w.habitat.flora_eligible(sample.vegetation_pool,sample,ll[0])
		if not eligible.any(func(n):return Targets.has("PLT-%06d"%n) and not found.has("PLT-%06d"%n)):continue
		tries+=1
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1])
		for z in range(-1,2):
			for x in range(-1,2):
				for item in view.natural_instances(Vector2i(x,z),180):
					if Targets.has(item.asset) and not found.has(item.asset):found[item.asset]=item
		if found.size()==Targets.size() or tries>=128:break
	return found
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference geography")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Real ordinary manual workshop")
	ck(s.production.inventory_snapshot().is_empty(),"Zero initial stock")
	var trees:=find_regional_trees(w)
	ck(trees.size()==Targets.size(),"Exact native fir, larch and breadfruit sources occur")
	if trees.size()!=Targets.size():print(trees.keys());quit(1);return
	var baseline:Dictionary={}
	for asset in Targets:
		var tree:Dictionary=trees[asset];var resource:String=Targets[asset]
		var sample:Dictionary=w.sample(tree.lat,tree.lon,180)
		ck(int(sample.landform_id)==(5 if asset=="PLT-000021" else 7),"Actual regional habitat "+asset)
		var distant:Array[float]=w.geodesic(tree.lat,tree.lon,500.0,0.0)
		ck(not s.gather_plant(e,tree,"wood",distant[0],distant[1]).ok,"Remote source inaccessible")
		var receipt:Dictionary=s.gather_plant(e,tree,"wood",tree.lat,tree.lon)
		ck(receipt.ok and receipt.resource_id==resource and receipt.units>=10 and s.production.available(resource)==receipt.units,"Real mapped finite source "+resource)
		if not receipt.ok:quit(1);return
		baseline[resource]=int(receipt.units)
		ck(not s.gather_plant(e,tree,"wood",tree.lat,tree.lon).ok and s.production.available(resource)==baseline[resource],"No duplicate whole-tree harvest")
		print("REGIONAL_SOURCE ",asset," ",tree.id," ",resource," ",receipt.units)
	harvest_rivers(w,s)
	var oak:=plant_at(w,50718072,40507732,"PLT-000026");ck(not oak.is_empty() and e.register_plant(oak,true),"Actual oak for construction")
	if oak.is_empty():quit(1);return
	var branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	ck(s.gather_loose(branch.id,oak.lat,oak.lon,0).ok and s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Actual finite building inputs")
	var yard:=vacant(w,s,{"lat":-0.48476457217222,"lon":-2.10800875924686},"BLD-000133",0)
	ck(not yard.is_empty(),"Actual suitable empty yard site")
	if yard.is_empty():quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000133","lat":yard.lat,"lon":yard.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual yard construction")
	if not placed.ok:quit(1);return
	var inst:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":1},0).ok,"Finite construction workforce")
	day_to(e,s,8)
	ck(s.construction.is_operational(inst),"Elapsed actual constructed station")
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.construction_catalog=s.construction;await process_frame
	var completed:=0
	for asset in Targets:
		var raw:String=Targets[asset];var rid:="split_"+raw
		var recipe:Dictionary=s.catalog.recipe(rid)
		ck(recipe.inputs.size()==1 and int(recipe.inputs.get(raw,-1))==10 and recipe.outputs.size()==1 and int(recipe.outputs.get("green_firewood",-1))==8 and int(recipe.loss_units)==2 and recipe.era==Session.ERA,"Exact additive recipe "+rid)
		ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid) and guide.detail.text.contains(s.catalog.resource(raw).name+" × 10") and guide.detail.text.contains("Green firewood × 8") and guide.detail.text.contains("Accounted loss: 2") and guide.detail.text.contains("Primitive Wood Splitting Yard"),"Actual selectable in-game recipe instructions")
		var day:int=s.construction.current_day()
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":1},day)
		ck(job.ok and s.production.available(raw)==baseline[raw]-10 and s.production.available("green_firewood")==completed*8,"Exact input reservation, no instant output")
		if not job.ok:print(job);quit(1);return
		var rejected:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":1},day)
		ck(not rejected.ok and s.production.available(raw)==baseline[raw]-10,"Same occupied station cannot double-start")
		var pending:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
		var restored:Dictionary=s.load_snapshot(pending)
		ck(not restored.is_empty(),"Pending job combined save round-trip")
		if restored.is_empty():quit(1);return
		e=restored.ecology;guide.construction_catalog=s.construction
		day_to(e,s,day+1);completed+=1
		ck(s.production.job(job.job_id).status=="completed" and s.production.available(raw)==baseline[raw]-10 and s.production.available("green_firewood")==completed*8,"Exactly one elapsed conserved completion")
	ck(s.production.audit().valid and s.production.audit().recipe_stock_loss_units==6,"Exact total material ledger and 6 abstract loss units")
	for receipt in s.production.snapshot().external:
		ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"Only actual world owner receipts")
	day_to(e,s,s.construction.current_day()+1)
	ck(s.production.available("green_firewood")==24,"No repeated completed job output")
	print("REGIONAL_FUEL_QA checks=",checks," failures=",failures," baseline=",baseline," inventory=",s.production.inventory_snapshot()," loss=",s.production.audit().recipe_stock_loss_units)
	guide.queue_free();await process_frame;s.close_site_clearance();quit(1 if failures else 0)
