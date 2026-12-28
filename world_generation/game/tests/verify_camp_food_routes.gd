extends "res://game/tests/verify_stone_age_bootstrap.gd"
## Actual generated revision-2 flora, finite fruit/nut and tree receipts, one
## completed hearth, real elapsed preparation, guide links and exact save.
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const FRUIT={"PLT-000002":"wild_pear","PLT-000004":"blackberry","PLT-000005":"raspberry","PLT-000008":"wild_strawberry","PLT-000027":"hazelnut"}
const TARGETS={"wild_pear":6,"blackberry":10,"raspberry":6,"wild_strawberry":6,"hazelnut":4}
const DRIED="camp_dried_wild_forage"
const RATION="camp_fruit_nut_ration"
var actual_sources:Dictionary={}
func enough(s)->bool:
	for id in TARGETS:
		if s.production.available(id)<TARGETS[id]:return false
	return true
func collect_forage(w,e,s)->void:
	var seen:Dictionary={}
	var visited:=0
	for cell in range(w.environment.provinces.size()):
		if int(w.environment.provinces[cell]) not in [1,2,6,23,39]:continue
		var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
		var qs:Dictionary=w.sample(ll[0],ll[1],180)
		var eligible:Array[int]=w.habitat.supplemental_flora_eligible(qs,ll[0],w.flora_revision())
		if not eligible.any(func(n):
			var asset:="PLT-%06d"%n
			return FRUIT.has(asset) and s.production.available(FRUIT[asset])<TARGETS[FRUIT[asset]]):continue
		visited+=1
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1])
		for z in range(-2,3):
			for x in range(-2,3):
				for item in view.natural_instances(Vector2i(x,z),180):
					if not item.get("supplemental",false) or not FRUIT.has(item.asset) or seen.has(item.id):continue
					var resource:String=FRUIT[item.asset]
					if s.production.available(resource)>=TARGETS[resource]:continue
					seen[item.id]=true
					var old:int=s.production.available(resource)
					var far:Array=w.geodesic(item.lat,item.lon,250.0,0)
					ck(not s.gather_plant(e,item,"edible",far[0],far[1]).ok and s.production.available(resource)==old,"Actual remote forage source cannot credit "+resource)
					var result:Dictionary=s.gather_plant(e,item,"edible",item.lat,item.lon)
					if not result.ok:continue
					ck(result.resource_id==resource and result.units>0 and s.production.available(resource)==old+int(result.units),"Exact finite generated forage receipt "+resource)
					actual_sources[resource]=item
					if enough(s):return
		if visited>=256:return
func find_oak(w)->Dictionary:
	var tries:=0
	for cell in range(w.environment.provinces.size()):
		if int(w.environment.provinces[cell])!=6:continue
		var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
		var q:Dictionary=w.sample(ll[0],ll[1],180)
		if 26 not in w.habitat.flora_eligible(q.vegetation_pool,q,ll[0]):continue
		tries+=1
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1])
		for z in range(-1,2):
			for x in range(-1,2):
				for item in view.natural_instances(Vector2i(x,z),180):
					if item.asset=="PLT-000026":return item
		if tries>=80:break
	return {}
func run_job(e,s,hearth:String,rid:String,guide,day_span:int,mid_save:bool=false)->Dictionary:
	var day:int=s.construction.current_day()
	var def:Dictionary=s.catalog.recipe(rid)
	ck(not def.is_empty() and def.era=="Stone Age" and def.workstation=="BLD-000031","Exact early food/fuel recipe "+rid)
	var before:Dictionary={}
	for id in def.inputs:before[id]=int(s.production.available(id))
	for id in def.outputs:before[id]=int(s.production.available(id))
	ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid),"Actual World Guide exact recipe "+rid)
	ck(guide.detail.text.contains("Communal Fire Hearth") and guide.station_choices.item_count>0 and guide.station_choices.get_selected_metadata()==hearth,"Guide links actual completed station "+rid)
	for id in def.inputs:ck(guide.detail.text.contains(s.catalog.resource(id).name+" × "+str(int(def.inputs[id]))),"Guide exact input "+id)
	for id in def.outputs:ck(guide.detail.text.contains(s.catalog.resource(id).name+" × "+str(int(def.outputs[id]))),"Guide exact output "+id)
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":rid,"workers":1},day)
	ck(job.ok,"Actual ordinary player production "+rid)
	if not job.ok:print(job);return {}
	for id in def.inputs:ck(s.production.available(id)==int(before[id])-int(def.inputs[id]),"Exact reservation "+id)
	for id in def.outputs:ck(s.production.available(id)==before[id],"No instant output "+id)
	ck(not s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":rid,"workers":1},day).ok,"Occupied station cannot double-spend")
	if day_span>1:
		day_to(e,s,day+1)
		ck(s.production.job(job.job_id).status!="completed","Elapsed first game day cannot complete "+rid)
		for id in def.outputs:ck(s.production.available(id)==before[id],"Actual slow processing no premature output")
	if mid_save:
		var saved:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
		var resumed:Dictionary=s.load_snapshot(saved)
		ck(not resumed.is_empty(),"Actual combined save before food completes")
		if resumed.is_empty():return {}
		e=resumed.ecology;guide.bind_workshop(s.construction,s.production,func():return s.context(0,0))
	day_to(e,s,day+day_span)
	ck(s.production.job(job.job_id).status=="completed","Actual elapsed completion "+rid)
	for id in def.inputs:ck(s.production.available(id)==int(before[id])-int(def.inputs[id]),"Inputs consumed once "+id)
	for id in def.outputs:ck(s.production.available(id)==int(before[id])+int(def.outputs[id]),"Actual exact output "+id)
	return {"ecology":e,"loss":int(def.loss_units)}
func run()->void:
	var w=World.new()
	ck(w.new_world(1234567,2) and w.flora_revision()==2 and not w.reference_mode,"Actual generated revision2 world with verified supplementary forage habitats")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual normal ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Independent normal verified source owners")
	s.set_site_async_generation(false)
	ck(s.production.inventory_snapshot().is_empty() and s.catalog.resource(DRIED).era=="Stone Age" and s.catalog.resource(RATION).era=="Stone Age","No initial food stock, exact new IDs")
	ck(s.catalog.resource("dried_fruit").era=="Neolithic" and s.catalog.resource("smoked_meat").era=="Neolithic","Existing historically locked products unchanged")
	collect_forage(w,e,s)
	ck(enough(s) and actual_sources.size()==5,"All real generated edible inputs obtained")
	if not enough(s):print("FORAGE_SEARCH_STOCK ",s.production.inventory_snapshot());quit(1);return
	var oak:=find_oak(w);ck(not oak.is_empty(),"Actual generated oak source for fuel")
	if oak.is_empty():quit(1);return
	var harvest:Dictionary=s.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(harvest.ok and harvest.units>=20 and s.production.available("oak_log")==harvest.units,"Actual finite whole-tree fuel feedstock")
	ck(not s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"No duplicated trunk harvest")
	harvest_rivers(w,s)
	ck(s.production.available("river_pebble")>=15 and s.production.available("alluvial_clay")>=3,"Actual bank materials supply hearth")
	var site:=vacant(w,s,oak,"BLD-000031",0)
	ck(not site.is_empty(),"Actual surveyed/clear hearth site")
	if site.is_empty() or failures>0:quit(1);return
	var constructed:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000031","lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	ck(constructed.ok,"Player plans hearth")
	if not constructed.ok:quit(1);return
	var hearth:String=constructed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":hearth,"workers":2},0).ok,"Finite assigned hearth crew")
	day_to(e,s,3);ck(s.construction.is_operational(hearth),"Actual elapsed hearth construction")
	var guide:=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(0,0));await process_frame;guide.open_guide()
	# Two newly verified hand-splits then existing 36h slow drying; no fuel
	# source is manufactured without raw input or an actual completed station.
	var loss:=0
	for rid in ["starter_hand_split_oak_log","starter_hand_split_oak_log","dry_firewood_hearth_small"]:
		var run:=run_job(e,s,hearth,rid,guide,2 if rid=="dry_firewood_hearth_small" else 1)
		if run.is_empty():quit(1);return
		e=run.ecology;loss+=int(run.loss)
	ck(s.production.available("dry_firewood")==5 and s.production.available(DRIED)==0 and s.production.available(RATION)==0,"Actual finite fuel ready; no prepared food yet")
	var blocked:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"dry_wild_pear","era":"Neolithic","techs":["food.preserve"],"workers":1},s.construction.current_day())
	ck(not blocked.ok and s.production.available("dried_fruit")==0,"Old Neolithic dry-fruit output remains locked")
	for fruit in ["wild_pear","blackberry","raspberry","wild_strawberry"]:
		var run:=run_job(e,s,hearth,"camp_dry_"+fruit,guide,2,fruit=="wild_pear" or fruit=="wild_strawberry")
		if run.is_empty():quit(1);return
		e=run.ecology;loss+=int(run.loss)
	ck(s.production.available(DRIED)==12 and s.production.available("dry_firewood")==1 and s.production.available("dried_fruit")==0,"Four actual prepared fruit branches, Neolithic stock never created")
	for rid in ["camp_prepare_dried_fruit_nut_ration","camp_prepare_fresh_fruit_nut_ration"]:
		var run:=run_job(e,s,hearth,rid,guide,1,rid=="camp_prepare_dried_fruit_nut_ration")
		if run.is_empty():quit(1);return
		e=run.ecology;loss+=int(run.loss)
	ck(s.production.available(DRIED)==9 and s.production.available(RATION)==8 and s.production.available("dry_firewood")==0,"Actual resulting ration and finite intermediate stock")
	ck(s.production.available("dried_fruit")==0 and s.production.audit().valid and s.production.audit().recipe_stock_loss_units==loss,"Exact food chain losses and old product separation")
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction
	for asset in FRUIT:
		var resource:String=FRUIT[asset];var p:Dictionary=profiles.inspect(asset)
		var rid:String="camp_prepare_dried_fruit_nut_ration" if resource=="hazelnut" else "camp_dry_"+resource
		ck(p.linked_resources.any(func(line):return str(line).ends_with("("+resource+")")) and s.catalog.recipe(rid).name in p.used_in,"Actual source profile links exact food recipe "+asset)
	var art:Dictionary=profiles.inspect("PFS-000072")
	ck(art.resource_id=="dried_fruit" and art.linked_resources.any(func(line):return str(line).ends_with("("+DRIED+")")) and art.recipes.any(func(line):return str(line).contains("Camp-dried wild pear")) and art.description.contains("visual reuse"),"Verified shared dried-fruit stock art explicitly links new distinct resource without overwriting old identity")
	var visuals:=Visuals.new();var old_icon:=visuals.resource_icon("dried_fruit") as AtlasTexture;var new_icon:=visuals.resource_icon(DRIED) as AtlasTexture
	ck(old_icon!=null and new_icon!=null and old_icon.region==new_icon.region and visuals.resource_visual(DRIED).visual_reuse_of=="dried_fruit","Exact existing imported atlas is explicit shared appearance")
	ck(guide.find_reference(DRIED)>0 and guide.select_reference(DRIED) and guide.icon.visible and guide.detail.text.contains("Intermediate game food stock"),"Actual resource guide exposes new stock, full context and shared icon")
	ck(guide.find_reference(RATION)>0 and guide.select_reference(RATION) and guide.detail.text.contains("No implemented nutrition"),"Actual distinct ration guide, no nutrition guarantee")
	var ration_visual:Dictionary=visuals.resource_visual(RATION)
	# Asset production may later add the exact ration visual. The resource
	# definition remains stable when dedicated art arrives, preserving saves.
	if ration_visual.is_empty():ck(not guide.icon.visible,"No fabricated ration icon if unbound")
	else:ck(guide.icon.visible and guide.icon.texture!=null and not str(ration_visual.get("asset_id","")).is_empty(),"Actual separately verified dedicated ration icon")
	for receipt in s.production.snapshot().external:ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"Every external receipt from actual generated world")
	var peer=Session.new();ck(peer.configure(w) and not peer.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))).is_empty(),"Actual final combined food save restore")
	ck(peer.production.snapshot()==s.production.snapshot() and peer.production.audit().valid and peer.construction.snapshot()==s.construction.snapshot(),"Exact final prepared stock and owner state restored")
	print("CAMP_FOOD_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," new_recipes=6 food_resources=2 loss=",loss," stock=",s.production.inventory_snapshot())
	guide.queue_free();peer.close_site_clearance();s.close_site_clearance();await process_frame;quit(1 if failures else 0)
