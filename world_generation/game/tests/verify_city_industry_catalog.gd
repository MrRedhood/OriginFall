extends "res://game/tests/verify_construction.gd"
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Research=preload("res://game/scripts/settlement_research.gd")

func unlock(r,gate:String,rank:int,day:int)->bool:
	if gate.is_empty() or r.purchased.has(gate):return true
	if not r.nodes.has(gate):return false
	var row:Dictionary=r.nodes[gate]
	if not unlock(r,str(row.prior),rank,day):return false
	return r.buy(gate,rank,day).ok

func test_workplace(owner,stock,research,id:String,recipe_id:String,unrelated:String,coordinate:float,era:String)->Array:
	var d:Dictionary=owner.definition(id);var f:=FixtureWorld.new()
	var gate:String=owner.research_family(id)
	var rank:int=owner.ERA_ORDER.find(era)
	var day:int=owner.current_day()
	if not gate.is_empty():
		if not research.purchased.has(gate):check(not owner.assess(id,coordinate/f.radius,0,day,research.techs(),era).ok,"Variant needs actual shared family research: "+id)
		else:check(owner.assess(id,coordinate/f.radius,0,day,research.techs(),era).ok,"Previously bought shared family opens related blueprint: "+id)
		check(unlock(research,gate,rank,day),"Purchased exact preceding family: "+gate)
	var techs:Array=research.techs()
	var recipe:Dictionary=catalog.recipe(recipe_id)
	if recipe.tech not in techs:techs.append(recipe.tech)
	add_materials(stock,d,"industry-"+id)
	for resource in recipe.inputs:
		check(stock.credit_external(resource,int(recipe.inputs[resource]),"industry-input:"+id+":"+resource),"Finite recipe supply: "+resource)
	var place:Dictionary=owner.place(id,coordinate/f.radius,0,day,techs,false,era)
	check(place.ok,"Place authored industrial blueprint "+id)
	if not place.ok:return []
	var inst:String=place.instance.id
	check(owner.set_crew(inst,2).ok,"Allocate two available construction crew "+id)
	var total_labor:=0
	for stage in d.stages:total_labor+=int(stage.labor_hours)
	var finish:int=day+ceili(float(total_labor)/16.0)+d.stages.size()+3
	check(advance(owner,finish,32) and owner.is_operational(inst),"Actual staffed construction reaches completion "+id)
	while research.last_day<owner.current_day():research.advance_day(research.last_day+1,owner,5)
	if not owner.is_operational(inst):return []
	var alternatives:Array=owner.workstations()
	check(alternatives.any(func(row):return row.id==inst and row.definition_id==Industry.station(id) and row.get("visual_definition_id")==id and recipe_id in row.get("recipe_ids",[])),"Exact station and visual identity discoverable "+id)
	if not unrelated.is_empty():
		var wrong:Dictionary=owner.recipe_quote(inst,unrelated,techs,era,1)
		check(not wrong.ready and str(wrong.reasons).contains("specialized"),"Specialized variant refuses unrelated same-family recipe")
	var before:Dictionary={}
	for resource in recipe.outputs:before[resource]=stock.available(resource)
	var started:Dictionary=owner.start_recipe(inst,recipe_id,techs,era,1)
	check(started.ok and started.job.station_type==Industry.station(id) and started.job.station_instance==inst,"Recipe starts on canonical station with unique actual instance")
	if not started.ok:return []
	for resource in recipe.inputs:check(stock.available(resource)>=0,"No negative stock after escrow")
	check(not owner.start_recipe(inst,recipe_id,techs,era,1).ok,"One active job per actual workplace")
	var saved_stock:Dictionary=stock.snapshot();var saved_build:Dictionary=owner.snapshot()
	var loaded_stock=Production.new(catalog)
	check(loaded_stock.restore(JSON.parse_string(JSON.stringify(saved_stock))),"Active exact production job and owned escrow restored")
	var loaded_owner=make(f,loaded_stock)
	check(loaded_owner.restore(JSON.parse_string(JSON.stringify(saved_build))),"Aliased workplace job restores without ID substitution")
	var target:int=stock.clock+maxi(int(recipe.min_hours),int(recipe.labor_hours))+1
	check(prod_advance(stock,target,37) and prod_advance(loaded_stock,target,1),"Recipe advances at different work budgets")
	for resource in recipe.outputs:
		check(stock.available(resource)==int(before[resource])+int(recipe.outputs[resource]),"Exact finite recipe output "+resource)
	check(stock.audit().valid and loaded_stock.audit().valid,"Both finite-stock ledgers conserved")
	check(stock.snapshot()==loaded_stock.snapshot(),"Deterministic active-job replay from save")
	return [inst,started.job_id]

func check_previous_industry(base:Dictionary)->void:
	var old_defs:=def_data.duplicate(true)
	old_defs.records.resize(base.records.size()+Industry.ORIGINAL_COUNT)
	old_defs.compatible_prefix_counts.pop_back()
	var old_catalog=Catalog.new("res://tests/fixtures/production_catalog_522.json")
	var old_stock=Production.new(old_catalog);var f:=FixtureWorld.new()
	var old_owner=Construction.new()
	check(old_catalog.valid and catalog.accepts_save_digest(old_catalog.digest),"Exact 522 recipe digest admitted by new catalog")
	check(old_owner.configure(f,old_stock,old_defs,0,2),"Exact earlier industry construction catalog still configures")
	var old_research:=Research.new();old_research.bind(old_owner,old_catalog,preload("res://game/scripts/independent_session.gd").TECHS)
	var current_stock=Production.new(catalog);var current_owner=make(f,current_stock)
	var next_research:=Research.new();next_research.bind(current_owner,catalog,old_research.starter)
	for id in old_research.nodes:
		if next_research.nodes.has(id) and next_research.nodes[id].prior!=old_research.nodes[id].prior:print("PRIOR_CHANGED ",id," from ",old_research.nodes[id].prior," to ",next_research.nodes[id].prior)
		check(next_research.nodes.has(id) and next_research.nodes[id].cost==old_research.nodes[id].cost and next_research.nodes[id].prior==old_research.nodes[id].prior,"Old research price and predecessor semantics unchanged "+id)
	check(old_research.restore({"schema":1,"earned":240,"spent":0,"last_day":10,"purchased":{},"legacy":[]},10,10,old_research.starter),"Prior research point fixture")
	var branch:=""
	for id in old_research.nodes:
		if str(id).begins_with("family_") and not str(old_research.nodes[id].prior).is_empty():branch=id;break
	check(not branch.is_empty() and unlock(old_research,branch,10,10),"Previously valid research chain purchased")
	check(next_research.restore(old_research.snapshot(),10,10,old_research.starter) and next_research.snapshot()==old_research.snapshot(),"Exact existing research schema-4 owned state retained")
	var def_id:="BLD-000146";var d:=Industry.definition(def_id)
	add_materials(old_stock,d,"old-industry")
	var placed:Dictionary=old_owner.place(def_id,10.0/f.radius,0,0,old_research.techs(),false,"Stone Age")
	check(placed.ok,"Previously supported industrial asset placed against exact old prefix")
	if not placed.ok:return
	var inst:String=placed.instance.id
	check(old_owner.set_crew(inst,2).ok and advance(old_owner,30,32) and old_owner.is_operational(inst),"Old production building completed")
	check(old_stock.credit_external("oak_branch",10,"old-industry:input"),"Old finite fuel feedstock")
	var job:Dictionary=old_owner.start_recipe(inst,"split_oak_branch",["wood.basic"],"Stone Age",1)
	check(job.ok,"Actual old exact recipe has persistent pending job")
	if not job.ok:return
	check(current_stock.restore(JSON.parse_string(JSON.stringify(old_stock.snapshot()))) and current_owner.restore(JSON.parse_string(JSON.stringify(old_owner.snapshot()))),"Old construction prefix and old production digest together restore")
	check(current_owner.get_instance(inst).definition_id==def_id and current_stock.job(job.job_id).station_instance==inst,"Actual building and job identities preserved")
	check(prod_advance(old_stock,3,1) and prod_advance(current_stock,3,100),"Old pending recipe resumes under new catalog")
	var a:Dictionary=old_stock.snapshot();var b:Dictionary=current_stock.snapshot();a.erase("catalog_digest");b.erase("catalog_digest")
	check(a==b and old_stock.audit().valid and current_stock.audit().valid,"Old save continuation identical except promoted recipe digest")
	# A fabricated historic digest may not contain newly introduced recipe jobs.
	var new_stock=Production.new(catalog)
	check(new_stock.credit_external("oak_log",10,"new-fixture:log") and new_stock.start("city_134_manual_oak_log","newjob","BLD-000134",["wood.sawmill"],1,"Industrial","new:station"),"New dedicated manual recipe job fixture")
	var counterfeit:Dictionary=new_stock.snapshot();counterfeit.catalog_digest=old_catalog.digest
	check(not Production.new(catalog).restore(counterfeit),"Old 522 digest cannot smuggle new recipe")
func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual immutable production catalog")
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Industry.expand(base)
	check(not def_data.is_empty() and def_data.records.size()==base.records.size()+Industry.IDS.size() and Industry.IDS.size()==70,"Append 70 unique authored production buildings")
	if def_data.is_empty():quit(1);return
	check(def_data.records.slice(0,base.records.size())==base.records,"Every prior definition kept byte-equivalent structurally")
	check(def_data.compatible_prefix_counts[-1]==base.records.size()+27 and def_data.compatible_prefix_counts[-2]==base.records.size(),"Both exact old construction catalog migration prefixes")
	var unique_recipes:Dictionary={};var max_triangles:=0
	for id in Industry.IDS:
		var d:=Industry.definition(id)
		var old:Dictionary={}
		for row in base.records:
			if row.id==Industry.ROWS[id][1]:old=row;break
		var recipe_ids:=Industry.recipe_ids(id)
		check(not d.is_empty() and not old.is_empty() and not recipe_ids.is_empty(),"Verified authored ID and true production function "+id)
		check(d.role=="processing" and d.recipe_station==Industry.station(id) and d.techs==old.techs and d.get("operation_blockers",[])==old.get("operation_blockers",[]),"Original technology and service restrictions retained "+id)
		check(catalog.era_allows(d.era,old.era),"Variant cannot bypass canonical building era "+id)
		check(d.site_width_m>=d.width_m and d.site_depth_m>=d.depth_m and d.width_m>0 and d.depth_m>0,"Measured footprint and nonnegative tile dimensions "+id)
		var list:=Industry.recipes(id,catalog);check(list.size()==recipe_ids.size(),"Exact recipe list contains only allowlisted rows "+id)
		for recipe_id in recipe_ids:
			var recipe:Dictionary=catalog.recipe(recipe_id)
			check(not recipe.is_empty() and recipe.workstation==Industry.station(id) and Industry.supports_recipe(id,recipe_id),"Actual canonical recipe binding "+recipe_id)
			unique_recipes[recipe_id]=true
		check(not Industry.supports_recipe(id,"unknown_recipe"),"Unknown recipe denied "+id)
		var mesh:=Industry.mesh(id);check(mesh!=null and mesh==Industry.mesh(id),"Cached compact visual mesh "+id)
		if mesh!=null:
			var aabb:=mesh.get_aabb();var surface:Array=mesh.surface_get_arrays(0);var vertices:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
			var triangles:=int(vertices.size()/3.0);max_triangles=maxi(max_triangles,triangles)
			check(triangles>0 and triangles<=300 and absf(aabb.position.y)<.001 and aabb.size.x<=d.site_width_m+.002 and aabb.size.z<=d.site_depth_m+.002,"Bounded exterior triangles and ground pivot "+id)
			var degenerate:=false
			for i in range(0,vertices.size(),3):
				if (vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).length_squared()<0.000000001:degenerate=true;break
			check(not degenerate,"No degenerate exterior triangles "+id)
		var picture:=Industry.picture(id)
		check(picture!=null and picture.get_width()==128 and picture.get_height()==128 and picture==Industry.picture(id),"Bounded cached build card art "+id)
		check(not Industry.profile(id).is_empty() and not Industry.profession(id).is_empty(),"Actual profile and assigned workplace profession "+id)
	check_previous_industry(base)
	var f:=FixtureWorld.new();var stock=Production.new(catalog);var owner=make(f,stock)
	var research:=Research.new();research.bind(owner,catalog,preload("res://game/scripts/independent_session.gd").TECHS)
	check(owner.research_family("BLD-000312")==owner.research_family("BLD-000075") and not owner.research_family("BLD-000312").is_empty(),"Barley mill uses original shared research family")
	check(research.restore({"schema":1,"earned":240,"spent":0,"last_day":10,"purchased":{},"legacy":[]},10,10,research.starter),"Bounded test fixture earned research points")
	# Advance owner and stock to matching day before actual construction.
	check(advance(owner,10,32),"Fixture day synchronized")
	var wood:=test_workplace(owner,stock,research,"BLD-000146","split_oak_branch","",100.0,"Stone Age")
	var grain:=test_workplace(owner,stock,research,"BLD-000312","mill_barley","mill_bread_wheat",200.0,"Neolithic")
	var geology:=test_workplace(owner,stock,research,"BLD-001714","starter_hand_grade_river_gravel","porridge_barley",300.0,"Stone Age")
	var seed:=test_workplace(owner,stock,research,"BLD-000042","city_seed_sort_pigeon_pea_pod","mill_barley",400.0,"Neolithic")
	var saw:=test_workplace(owner,stock,research,"BLD-000134","city_134_manual_oak_log","plank_oak_log",500.0,"Industrial")
	var ore:=test_workplace(owner,stock,research,"BLD-000191","city_sort_hematite","city_sort_chalcopyrite_invalid",600.0,"Industrial")
	check(not wood.is_empty() and not grain.is_empty() and not geology.is_empty() and not seed.is_empty() and not saw.is_empty() and not ore.is_empty(),"Wood, food, geology, seed, manual board and mineral routes actually constructed and processed")
	check(stock.available("oak_plank")>0 and stock.available("hematite_concentrate")>0 and stock.available("hematite_tailings")>0,"Actual new manual and ore recipes produce existing stock IDs")
	print("CITY_INDUSTRY_QA checks=",tested," failures=",failed," buildings=",Industry.IDS.size()," unique_recipes=",unique_recipes.size()," max_triangles=",max_triangles)
	quit(1 if failed else 0)
