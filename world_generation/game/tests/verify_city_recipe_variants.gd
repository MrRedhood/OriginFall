extends SceneTree
const Variants=preload("res://game/scripts/city_recipe_variants.gd")
const Catalog=preload("res://production_catalog.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var radius:=892062058.076
	var anchor_height:=10.0
	var side_length_m:=1500000
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(lat:float,lon:float)->Array:return [lon*radius,-lat*radius]
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
func _initialize()->void:call_deferred("run")
func advance(owner,day:int,budget:int)->bool:
	for i in 100000:
		var r:Dictionary=owner.advance_budget(day,budget)
		if not r.ok:return false
		if not r.pending:return true
	return false
func production_advance(stock,target:int,budget:int)->bool:
	for i in 100000:
		var r:Dictionary=stock.advance_budget(target,budget)
		if r.complete:return true
	return false
func unlock(research,gate:String,rank:int,day:int)->bool:
	if gate.is_empty() or research.purchased.has(gate):return true
	if not research.nodes.has(gate):return false
	if not unlock(research,str(research.nodes[gate].prior),rank,day):return false
	return research.buy(gate,rank,day).ok
func run()->void:
	var audit:=Variants.summary()
	ck(Variants.IDS.size()==21 and audit.audited==120 and audit.existing==14 and audit.blocked==85,"measured source audit")
	for id in ["BLD-000361","BLD-000471","BLD-000351","BLD-000634"]:
		ck(not Variants.has(id) and Variants.mesh(id)==null,"unsupported machinery or cold-chain identity remains blocked")
	var catalog=Catalog.new()
	ck(catalog.valid,"actual unchanged recipe catalog")
	var all_recipes:=0;var triangles:=0
	for id in Variants.IDS:
		var d:=Variants.definition(id);var listed:=Variants.recipes(id,catalog)
		ck(d.role=="processing" and d.get("procedural_recipe_variant")==true and d.recipe_station==Variants.station(id) and d.get("operation_blockers",[]).is_empty(),"actual processing definition "+id)
		ck(not listed.is_empty() and listed.size()==Variants.recipe_ids(id).size(),"exact source recipe allowlist")
		for r in listed:
			all_recipes+=1
			ck(r.workstation==d.recipe_station and Variants.supports_recipe(id,r.id) and catalog.recipe(r.id)==r,"existing authoritative recipe unchanged "+r.id)
		ck(not Variants.supports_recipe(id,"unavailable_fake_recipe"),"unknown recipe denied")
		var mesh:=Variants.mesh(id);var pic:=Variants.picture(id)
		ck(mesh!=null and pic!=null and pic.get_width()==128,"actual compact 3D proxy and build card")
		if mesh!=null:
			var n:=int(mesh.surface_get_array_len(0)/3);triangles=maxi(triangles,n)
			ck(n>0 and n<=200 and mesh.get_aabb().size.x<=d.width_m+.001 and mesh.get_aabb().size.z<=d.depth_m+.001 and absf(mesh.get_aabb().position.y)<.001,"exact measured grounded bounded proxy")
	if "--data-only" in OS.get_cmdline_user_args():
		print("CITY_RECIPE_VARIANTS_DATA checks=",checks," failures=",failures," recipe_bindings=",all_recipes," max_triangles=",triangles);quit(1 if failures else 0);return
	var world:=FixtureWorld.new();var session=Session.new()
	ck(session.configure(world),"actual full V2 session including recipe variants")
	var expanded:Dictionary=session.definitions
	ck(expanded.records.size()>=677 and 656 in expanded.compatible_prefix_counts,"exact 656-definition predecessor")
	for i in Variants.IDS.size():ck(expanded.records[656+i].id==Variants.IDS[i],"alias appended in exact stable prefix order")
	var predecessor:=expanded.duplicate(true);predecessor.records.resize(656)
	predecessor.compatible_prefix_counts=predecessor.compatible_prefix_counts.filter(func(n):return int(n)<656)
	var old_owner:=Construction.new();var new_owner:=Construction.new();var empty_stock=Production.new(catalog)
	ck(old_owner.configure(world,empty_stock,predecessor,0,16) and new_owner.configure(world,empty_stock,expanded,0,16),"actual preceding and expanded catalogs valid")
	ck(new_owner.restore(old_owner.snapshot()),"old exact fingerprint accepted")
	var old_research:=Research.new();old_research.bind(old_owner,catalog,Session.TECHS)
	var next_research:=Research.new();next_research.bind(new_owner,catalog,Session.TECHS)
	for gate in old_research.gates:ck(old_research.gates[gate]==next_research.gates.get(gate),"historical research gate unchanged")
	var researched:=0
	for id in Variants.IDS:
		var gate:=str(next_research.gates.get(id,""));var source_gate:=str(next_research.gates.get(Variants.station(id),""))
		ck(source_gate.is_empty() or source_gate==gate,"actual source family research inherited "+id)
		if not gate.is_empty():researched+=1
	var actual_buildings:=0;var actual_jobs:=0
	for id in Variants.IDS:
		var stock=Production.new(catalog);var owner:=Construction.new()
		ck(owner.configure(world,stock,expanded,0,16),"actual authoritative variant config "+id)
		var d:=owner.definition(id)
		if d.is_empty():continue
		var recipe:Dictionary=catalog.recipe(Variants.recipe_ids(id)[0])
		var era:String=d.era
		if owner.ERA_ORDER.find(recipe.era)>owner.ERA_ORDER.find(era):era=recipe.era
		var techs:Array=d.techs.duplicate()
		if recipe.tech not in techs:techs.append(recipe.tech)
		for stage in d.stages:
			for resource in stage.materials:ck(stock.credit_external(resource,int(stage.materials[resource]),"fixture:build:"+str(checks)+":"+resource),"actual finite construction inputs")
		var site:=world.from_global_meters(750000.2,750000.4)
		var p:Dictionary=owner.place(id,site[0],site[1],0,techs,false,era)
		ck(p.ok and p.instance.tiles.width==ceili(d.site_width_m) and p.instance.tiles.depth==ceili(d.site_depth_m),"actual measured snapped site")
		if not p.ok:continue
		var inst:String=p.instance.id
		ck(not owner.start_recipe(inst,recipe.id,techs,era,1).ok,"unfinished workplace cannot produce")
		ck(owner.set_crew(inst,16).ok,"bounded actual construction crew")
		var days:=0
		for stage in d.stages:days+=ceili(int(stage.labor_hours)/128.0)
		ck(advance(owner,days+1,37) and owner.is_operational(inst),"actual paid workplace completes")
		if not owner.is_operational(inst):continue
		actual_buildings+=1
		ck(owner.workstations().any(func(r):return r.id==inst and r.definition_id==Variants.station(id) and r.visual_definition_id==id and recipe.id in r.recipe_ids),"actual unique visual station + canonical recipe route")
		for resource in recipe.inputs:ck(stock.credit_external(resource,int(recipe.inputs[resource]),"fixture:recipe:"+resource),"actual finite recipe input")
		var before:Dictionary={}
		for res in recipe.outputs:before[res]=stock.available(res)
		var unrelated:=""
		for r in catalog.list_recipes("",Variants.station(id)):
			if not Variants.supports_recipe(id,r.id):unrelated=r.id;break
		if unrelated.is_empty():unrelated="split_oak_log"
		var rejected:=owner.recipe_quote(inst,unrelated,techs,era,1)
		ck(not rejected.ready,"unrelated recipe denied, no implicit family expansion")
		var started:Dictionary=owner.start_recipe(inst,recipe.id,techs,era,1)
		ck(started.ok and started.job.station_type==Variants.station(id) and started.job.station_instance==inst,"actual existing recipe queued at distinct owner")
		if not started.ok:continue
		actual_jobs+=1
		ck(not owner.start_recipe(inst,recipe.id,techs,era,1).ok,"duplicate simultaneous workplace job denied")
		var restored_stock=Production.new(catalog);var restored:=Construction.new()
		ck(restored_stock.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))) and restored.configure(world,restored_stock,expanded,0,16) and restored.restore(JSON.parse_string(JSON.stringify(owner.snapshot()))),"paired in-progress job and workplace identity persisted")
		var target:int=stock.clock+maxi(int(recipe.min_hours),int(recipe.labor_hours))+1
		ck(production_advance(stock,target,37) and production_advance(restored_stock,target,1),"actual recipe completes at different work budgets")
		for res in recipe.outputs:ck(stock.available(res)==int(before[res])+int(recipe.outputs[res]),"exact actual finite recipe output "+res)
		ck(stock.audit().valid and restored_stock.audit().valid and stock.snapshot()==restored_stock.snapshot(),"resource conservation and deterministic work budget replay")
		# Execute the complete allowlist against the same actual physical
		# workplace, not merely a representative recipe/catalog equality.
		var allowed:=Variants.recipe_ids(id)
		for rid in allowed.slice(1):
			var extra:Dictionary=catalog.recipe(rid)
			var extra_tech:Array=techs.duplicate()
			if extra.tech not in extra_tech:extra_tech.append(extra.tech)
			var extra_era:String=era
			if owner.ERA_ORDER.find(extra.era)>owner.ERA_ORDER.find(extra_era):extra_era=extra.era
			for res in extra.inputs:ck(stock.credit_external(res,int(extra.inputs[res]),"fixture:extra:"+str(rid)+":"+res),"owned inputs for each exact allowed recipe")
			var before_extra:Dictionary={}
			for res in extra.outputs:before_extra[res]=stock.available(res)
			var next_job:Dictionary=owner.start_recipe(inst,rid,extra_tech,extra_era,1)
			ck(next_job.ok and next_job.job.station_type==Variants.station(id) and next_job.job.station_instance==inst,"actual secondary allowed recipe starts "+rid)
			if not next_job.ok:continue
			actual_jobs+=1
			var extra_target:int=stock.clock+maxi(int(extra.min_hours),int(extra.labor_hours))+1
			ck(production_advance(stock,extra_target,43),"actual secondary allowed recipe completes "+rid)
			for res in extra.outputs:ck(stock.available(res)==int(before_extra[res])+int(extra.outputs[res]),"exact secondary output "+res)
			ck(stock.audit().valid,"conservation after each allowed recipe")
		if id==Variants.IDS[0]:
			var presenter=Presenter.new();root.add_child(presenter)
			ck(presenter.bind(world,owner),"actual presenter accepts full expanded recipe variant roster")
			var shown:Dictionary=presenter.refresh(site[0],site[1],200)
			ck(shown.ok and presenter.view_snapshot().meshes.has(inst) and Art.v1_picture(id)!=null,"actual distinct building exterior and card")
			presenter.free()
	print("CITY_RECIPE_VARIANTS_QA checks=",checks," failures=",failures," buildings=",actual_buildings," jobs=",actual_jobs," aliases=",all_recipes," research_gated=",researched," max_triangles=",triangles)
	quit(1 if failures else 0)
