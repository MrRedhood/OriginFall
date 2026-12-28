extends "res://game/tests/verify_stone_age_bootstrap.gd"
## New small-batch Stone Age recipes with actual terrain, source receipts,
## constructed station, live World Guide and independent ownership. No fixtures.
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Paths=preload("res://game/scripts/pedestrian_path_catalog.gd")
const BANK_NEED={"river_pebble":51,"alluvial_clay":11}
const RECIPES=[
	"starter_hand_split_oak_log","starter_hand_split_oak_branch",
	"starter_hand_split_willow_branch","starter_hand_split_willow_twig",
	"starter_hand_split_bamboo_culm","starter_small_reed_fiber",
	"starter_small_reed_thatch","starter_hand_grade_river_gravel"
]
func harvest_bank(w,s)->void:
	var seen:Dictionary={};var visits:=0
	for river in w.features.rivers:
		for cell in river.path:
			var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH));visits+=1
			for z in range(-2,3):
				for x in range(-2,3):
					var p:Array=w.geodesic(ll[0],ll[1],x*32,z*32)
					var ix:Array=s.loose._site_indices(p[0],p[1]);var d:Dictionary=s.loose._site_definition(ix[0],ix[1]);var id:String=d.get("resource_id","")
					if not BANK_NEED.has(id) or seen.has(d.id) or s.production.available(id)>=BANK_NEED[id]:continue
					seen[d.id]=true
					while s.production.available(id)<BANK_NEED[id]:
						var receipt:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
						if not receipt.ok:break
						ck(receipt.units>0 and receipt.resource_id==id,"Real bounded bank receipt "+id)
					if s.production.available("river_pebble")>=BANK_NEED.river_pebble and s.production.available("alluvial_clay")>=BANK_NEED.alluvial_clay:return
			if visits>=12000:return
func flora_near(w,anchor:Dictionary,asset:String)->Array[Dictionary]:
	var view=w.render_snapshot();view.set_anchor(anchor.lat,anchor.lon)
	var out:Array[Dictionary]=[]
	for z in range(-2,3):
		for x in range(-2,3):
			for item in view.natural_instances(Vector2i(x,z),180):
				if item.asset==asset:out.append(item)
	return out
func collect_list(w,e,s,pairs:Array,asset:String,resource:String,target:int)->void:
	for p in pairs:
		if s.production.available(resource)>=target:return
		var item:=plant_at(w,p[0],p[1],asset)
		if item.is_empty():continue
		var receipt:Dictionary=s.gather_selected_loose(e,item,resource,item.lat,item.lon)
		if receipt.ok:
			ck(receipt.resource_id==resource and receipt.units>0,"Actual selected finite "+resource)
			ck(not s.gather_selected_loose(e,item,resource,item.lat,item.lon).ok,"No repeat receipt from exhausted "+resource)
func place(s,definition:String,at:Dictionary,crew:int)->String:
	var result:Dictionary=s.command({"api":1,"action":"place","definition_id":definition,"lat":at.lat,"lon":at.lon,"accept_conditional":true},s.construction.current_day())
	ck(result.ok,"Actual stage plan "+definition)
	if not result.ok:return ""
	var id:String=result.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":crew},s.construction.current_day()).ok,"Actual assigned crew "+definition)
	return id
func produce(e,s,station:String,id:String,guide,save_pending:bool=false)->Dictionary:
	var day:int=s.construction.current_day()
	var recipe:Dictionary=s.catalog.recipe(id)
	ck(recipe.era=="Stone Age" and recipe.workstation=="BLD-000031" and recipe.max_workers==1,"Exact authored small-batch recipe "+id)
	ck(guide.find_reference(id,true)==1 and guide.select_reference(id),"Actual World Guide exact ID selects "+id)
	ck(guide.detail.text.contains("Communal Fire Hearth") and guide.detail.text.contains("Accounted loss: "+str(int(recipe.loss_units))) and guide.station_choices.item_count>0 and guide.station_choices.get_selected_metadata()==station,"Real guide links exact placed station and accounted units")
	var input_before:Dictionary={};var output_before:Dictionary={}
	for raw in recipe.inputs:
		input_before[raw]=int(s.production.available(raw))
		ck(guide.detail.text.contains(s.catalog.resource(raw).name+" × "+str(int(recipe.inputs[raw]))),"Guide exact canonical input "+raw)
	for output in recipe.outputs:
		output_before[output]=int(s.production.available(output))
		ck(guide.detail.text.contains(s.catalog.resource(output).name+" × "+str(int(recipe.outputs[output]))),"Guide exact canonical output "+output)
	var wrong:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":"BUILD-99999999","recipe_id":id,"workers":1},day)
	ck(not wrong.ok,"Unowned/nonexistent station cannot make "+id)
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":station,"recipe_id":id,"workers":1},day)
	ck(job.ok,"Actual player production start "+id)
	if not job.ok:return {}
	for raw in recipe.inputs:ck(s.production.available(raw)==input_before[raw]-int(recipe.inputs[raw]),"Exact finite reservation "+raw)
	for output in recipe.outputs:ck(s.production.available(output)==output_before[output],"No instant output "+output)
	ck(not s.command({"api":1,"action":"start_recipe","instance_id":station,"recipe_id":id,"workers":1},day).ok,"Occupied station cannot double-spend")
	if save_pending:
		var pending:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
		var resumed:Dictionary=s.load_snapshot(pending)
		ck(not resumed.is_empty(),"Actual combined save while new recipe owns escrow")
		if resumed.is_empty():return {}
		e=resumed.ecology
		guide.bind_workshop(s.construction,s.production,func():return s.context(0,0))
	day_to(e,s,day+1)
	ck(s.production.job(job.job_id).status=="completed","Exactly one elapsed completion "+id)
	for output in recipe.outputs:ck(s.production.available(output)==output_before[output]+int(recipe.outputs[output]),"Exact conserved output "+output)
	for raw in recipe.inputs:ck(s.production.available(raw)==input_before[raw]-int(recipe.inputs[raw]),"No repeated consumption "+raw)
	return {"ecology":e,"loss":int(recipe.loss_units)}
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual seeded planet")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ordinary ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Independent workshop actual owners")
	s.set_site_async_generation(false)
	ck(s.production.inventory_snapshot().is_empty(),"Zero starting stock")
	harvest_bank(w,s)
	for id in BANK_NEED:ck(s.production.available(id)>=BANK_NEED[id],"Actual finite bank supply "+id)
	ck(s.production.available("river_gravel")==0,"Never gather gravel directly; prove recipe chain")
	var oak:=plant_at(w,50718072,40507732,"PLT-000026")
	ck(not oak.is_empty(),"Actual seeded oak")
	if oak.is_empty():quit(1);return
	for item in flora_near(w,oak,"PLT-000026"):
		if s.production.available("oak_branch")>=9:break
		var result:Dictionary=s.gather_selected_loose(e,item,"oak_branch",item.lat,item.lon)
		if result.ok:ck(result.units>0,"Actual detached oak branches")
	ck(s.production.available("oak_branch")>=9,"Enough actual branches for fuel and catchment")
	var log:Dictionary=s.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(log.ok and s.production.available("oak_log")>=10,"Real whole-tree finite stock and no fabricated bark")
	ck(s.production.available("oak_bark")==0,"Bark initially absent, byproduct must be made")
	var willows:Array=[[71871516,139480490],[71871516,139480497],[71871517,139480492],[71871517,139480494],[71871519,139480494]]
	collect_list(w,e,s,willows,"PLT-000055","willow_branch",5)
	collect_list(w,e,s,willows,"PLT-000055","willow_twig",5)
	collect_list(w,e,s,[[68827759,115575382],[68827759,115575383],[68827760,115575380],[68827761,115575386],[68827763,115575388]],"PLT-000163","bamboo_culm",5)
	for raw in ["willow_branch","willow_twig","bamboo_culm"]:ck(s.production.available(raw)>=5,"Exact real species source "+raw)
	var reed:=plant_at(w,37874735,187405341,"PLT-000171")
	ck(not reed.is_empty(),"Actual common reed habitat")
	if reed.is_empty():quit(1);return
	for item in reeds_near(w,reed):
		if s.production.available("common_reed_culm")>=10:break
		var receipt:Dictionary=s.gather_selected_loose(e,item,"common_reed_culm",item.lat,item.lon)
		if receipt.ok:ck(receipt.units>0,"Actual mature reed culm aboveground receipt")
	ck(s.production.available("common_reed_culm")>=10 and s.production.available("common_reed_fiber")==0 and s.production.available("common_reed_thatch")==0,"Exact reed source chain requires production")
	var anchor:Dictionary={"lat":-0.48476457217222,"lon":-2.10800875924686}
	var site:=vacant(w,s,anchor,"BLD-000031",0);ck(not site.is_empty(),"Actual cleared hearth site")
	if site.is_empty() or failures>0:quit(1);return
	var hearth:=place(s,"BLD-000031",site,2)
	if hearth.is_empty():quit(1);return
	day_to(e,s,3)
	ck(s.construction.is_operational(hearth),"Ordinary elapsed construction completes actual hearth")
	ck(s.construction.list_instances().size()==1,"No wood splitting yard or industrial station built")
	var guide:=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(0,0));await process_frame
	var day_before:=int(s.construction.current_day())
	var before_cancel:=int(s.production.available("river_pebble"))
	var abandoned:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"starter_hand_grade_river_gravel","workers":1},day_before)
	ck(abandoned.ok and s.production.available("river_pebble")==before_cancel-10 and s.production.available("river_gravel")==0,"Actual new recipe has cancellable input escrow")
	if not abandoned.ok:quit(1);return
	ck(s.command({"api":1,"action":"cancel_recipe","job_id":abandoned.job_id},day_before).ok and s.production.available("river_pebble")==before_cancel and s.production.available("river_gravel")==0 and s.production.job(abandoned.job_id).status=="cancelled","Cancellation exactly returns finite inputs without output")
	var forged:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000040","lat":site.lat,"lon":site.lon,"era":"Neolithic","techs":["ceramic.basic"],"accept_conditional":true},day_before)
	ck(not forged.ok and s.construction.list_instances().size()==1,"Client cannot unlock or create Neolithic kiln with these recipes")
	var total_loss:=0
	for id in RECIPES:
		var result:=produce(e,s,hearth,id,guide,id=="starter_hand_split_oak_log" or id=="starter_small_reed_thatch")
		if result.is_empty():quit(1);return
		e=result.ecology;total_loss+=int(result.loss)
	for i in range(2):
		var result:=produce(e,s,hearth,"starter_hand_grade_river_gravel",guide,i==0)
		if result.is_empty():quit(1);return
		e=result.ecology;total_loss+=int(result.loss)
	ck(s.production.available("green_firewood")==17 and s.production.available("oak_bark")==2,"Early green fuel and bark without specialized yard")
	ck(s.production.available("common_reed_fiber")==1 and s.production.available("common_reed_thatch")==4 and s.production.available("river_gravel")==21,"Exact ready small construction stock")
	var profile:=Profiles.new(s.catalog);profile.construction_catalog=s.construction
	for pair in [["PLT-000026","starter_hand_split_oak_log"],["PLT-000055","starter_hand_split_willow_branch"],["PLT-000163","starter_hand_split_bamboo_culm"],["PLT-000171","starter_small_reed_fiber"],["PRS-000118","starter_hand_grade_river_gravel"]]:
		var details:Dictionary=profile.inspect(pair[0]);ck(not details.is_empty() and s.catalog.recipe(pair[1]).name in details.used_in,"Existing source profile links exact recipe "+str(pair))
	for pair in [["EST-000002","starter_hand_split_oak_log"],["EST-000006","starter_small_reed_fiber"],["EST-000007","starter_small_reed_thatch"],["PRS-000119","starter_hand_grade_river_gravel"]]:
		var details:Dictionary=profile.inspect(pair[0]);var name:String=s.catalog.recipe(pair[1]).name
		ck(details.recipes.any(func(line):return str(line).contains(name) and str(line).contains("Communal Fire Hearth")),"Existing exact output art profile links recipe "+str(pair))
	# Use pre-existing slow drying to make the starter fuel chain meaningful.
	var day:int=s.construction.current_day()
	var dry:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"dry_firewood_hearth_small","workers":1},day)
	ck(dry.ok and s.production.available("green_firewood")==7 and s.production.available("dry_firewood")==0,"Actual existing slow advanced step reserves starter fuel")
	day_to(e,s,day+1)
	ck(s.production.job(dry.job_id).status!="completed" and s.production.available("dry_firewood")==0,"Drying really needs 36 game hours")
	day_to(e,s,day+2);total_loss+=5
	ck(s.production.job(dry.job_id).status=="completed" and s.production.available("dry_firewood")==5,"Exact eventual dry firewood")
	# Build two genuine local infrastructure designs with the newly crafted
	# material. No substituted raw wood, freshly credited gravel or thatch.
	day=s.construction.current_day()
	var path_site:=vacant(w,s,anchor,Paths.ID,day);ck(not path_site.is_empty(),"Actual pedestrian path site")
	if path_site.is_empty():quit(1);return
	var path_id:=place(s,Paths.ID,path_site,1)
	var basin_site:=vacant(w,s,anchor,"BLD-000032",day);ck(not basin_site.is_empty(),"Actual catchment site")
	if basin_site.is_empty():quit(1);return
	var basin_id:=place(s,"BLD-000032",basin_site,1)
	if path_id.is_empty() or basin_id.is_empty():quit(1);return
	ck(s.production.available("river_gravel")==21 and s.production.available("common_reed_thatch")==4,"Plans not instant material debit")
	day_to(e,s,day+7)
	ck(s.construction.is_operational(path_id) and s.construction.is_operational(basin_id),"Actual path and basin completed through ordinary finite construction")
	ck(s.production.available("river_gravel")==5 and s.production.available("common_reed_thatch")==0 and s.production.available("common_reed_fiber")==1,"Exact recipe-grown building inputs, 12+4 gravel and 4 thatch used")
	ck(s.production.audit().valid and s.production.audit().recipe_stock_loss_units==total_loss,"Conserved full chain abstract loss accounting")
	for receipt in s.production.snapshot().external:ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"All external inventory originated in actual world")
	var peer=Session.new();ck(peer.configure(w) and not peer.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))).is_empty(),"Combined actual final save migration/restore")
	ck(peer.production.snapshot()==s.production.snapshot() and peer.construction.snapshot()==s.construction.snapshot() and peer.production.audit().valid,"Exact final owner/stock restoration")
	print("STARTER_CRAFT_QA checks=",checks," failures=",failures," new_recipes=",RECIPES.size()," day=",s.construction.current_day()," total_loss=",total_loss," final_stock=",s.production.inventory_snapshot())
	guide.queue_free();peer.close_site_clearance();s.close_site_clearance();await process_frame;quit(1 if failures else 0)
