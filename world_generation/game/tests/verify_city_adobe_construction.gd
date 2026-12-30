extends SceneTree
const Assets=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const AdobePlans=preload("res://game/scripts/city_adobe_material_plans.gd")
const Plans=preload("res://game/scripts/construction_material_plans.gd")
const Catalog=preload("res://production_catalog.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Art=preload("res://game/ui/colony_art.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=20261230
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
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
	return ok
func _initialize()->void:call_deferred("run")
func advance(owner,day:int,budget:int=37)->bool:
	for i in 100000:
		var r:Dictionary=owner.advance_calendar(day,budget)
		if not r.ok:return false
		if not r.pending:return true
	return false
func credit(stock,requirements:Dictionary,label:String)->bool:
	for res in requirements:
		if not stock.credit_external(res,int(requirements[res]),"fixture:"+label+":"+res):return false
	return true
func begin_build(w,owner,stock,id:String,x:float,techs:Array,plan:String="standard")->Dictionary:
	var point:Array=w.from_global_meters(750000+x,750000)
	var d:Dictionary=owner.definition(id);var requirements:Dictionary=owner.construction_material_plan(id,plan)
	if requirements.is_empty():return {}
	for i in requirements.stages.size():
		# Adobe bricks are actual outputs from the two workshops, never
		# granted as an external fixture. Raw construction supplies are finite.
		var materials:Dictionary=requirements.stages[i].materials.duplicate(true);materials.erase("adobe_brick")
		if not materials.is_empty() and not credit(stock,materials,"build:"+id+":"+str(i)):return {}
	var p:Dictionary=owner.place(id,point[0],point[1],owner.current_day(),techs,true,d.era,0,plan)
	if not p.ok:return {}
	return p.instance
func run()->void:
	var catalog:=Catalog.new()
	ck(catalog.valid,"Actual production catalog")
	var audit:=Assets.summary()
	ck(Assets.IDS.size()==3 and int(audit.audited)==50 and int(audit.mapped)==3 and int(audit.existing)==4 and int(audit.blocked)==43,"Exact original 50-source audit")
	for id in ["BLD-000261","BLD-000263","BLD-000265","BLD-000267","BLD-000281","BLD-000291","BLD-000292"]:
		ck(not Assets.has(id) and Assets.mesh(id)==null,"No fictional firing, grade or masonry stand-in")
	var max_triangles:=0
	for id in Assets.IDS:
		var d:=Assets.definition(id);var mesh:=Assets.mesh(id);var card:=Assets.picture(id)
		ck(d.role=="processing" and d.procedural_masonry_workshop and d.recipe_ids.size()==1 and mesh!=null and card!=null,"Exact source-specific workflow and visual identity")
		var n:=mesh.surface_get_array_len(0)/3;max_triangles=maxi(max_triangles,n)
		ck(n>0 and n<=200 and absf(mesh.get_aabb().position.y)<.001 and mesh.get_aabb().size.x<=d.site_width_m+.001 and mesh.get_aabb().size.z<=d.site_depth_m+.001,"Grounded measured mobile exterior")
		for stage in d.stages:
			for r in stage.materials:ck(catalog.has_resource(r),"Actual finite construction material")
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	for row in base.records:
		if row.id not in AdobePlans.PLANS:continue
		var plan:=AdobePlans.choice_for(row)
		ck(plan.stage_index==1 and Plans._matches_materials(row.stages[1].materials,plan.original) and plan.required_tech=="masonry.adobe","Exact original wall-stage predicate")
		var bad:Dictionary=row.duplicate(true);bad.stages[1].labor_hours+=1
		ck(AdobePlans.choice_for(bad).is_empty(),"Changed source cost cannot use exact plan")
	if "--data-only" in OS.get_cmdline_user_args():
		print("CITY_ADOBE_CONSTRUCTION_DATA checks=",checks," failures=",failures," max_triangles=",max_triangles);quit(1 if failures else 0);return
	var world:=FixtureWorld.new();var session:=Session.new()
	ck(session.configure(world),"Actual expanded full catalog")
	var defs:Dictionary=session.definitions
	var offset:int=defs.records.find(Assets.definition(Assets.IDS[0]))
	ck(offset>0 and offset in defs.compatible_prefix_counts and defs.records.size()>=offset+3,"Exact append-only predecessor prefix")
	for i in Assets.IDS.size():ck(defs.records[offset+i].id==Assets.IDS[i],"Actual stable authored identity order")
	var previous:=defs.duplicate(true);previous.records.resize(offset);previous.compatible_prefix_counts=previous.compatible_prefix_counts.filter(func(n):return n<offset)
	var old_owner:=Construction.new();var new_owner:=Construction.new();var empty:=Production.new(catalog)
	ck(old_owner.configure(world,empty,previous,0,16) and new_owner.configure(world,empty,defs,0,16) and new_owner.restore(old_owner.snapshot()),"Exact predecessor construction snapshot restore")
	var old_research:=Research.new();var new_research:=Research.new()
	old_research.bind(old_owner,catalog,Session.TECHS);new_research.bind(new_owner,catalog,Session.TECHS)
	for id in old_research.gates:ck(old_research.gates[id]==new_research.gates.get(id),"Historical research gate unchanged")
	ck(new_research.gates.get(Assets.PREP)=="family_1_industry" and new_research.gates.get(Assets.ADOBE)=="family_1_industry" and "masonry.adobe" in new_research.nodes.family_1_industry.grants,"One actual related research grants both Adobe methods")
	ck(new_research.gates.get(Assets.FIRED)==new_research.gates.get("BLD-000040"),"Fired brickworks inherits actual original kiln research")
	var stock:=Production.new(catalog);var owner:=Construction.new()
	ck(owner.configure(world,stock,defs,0,16),"Actual construction and workshop stock")
	var stations:Dictionary={}
	for i in Assets.IDS.size():
		var id:String=Assets.IDS[i];var d:=Assets.definition(id)
		var actual:=begin_build(world,owner,stock,id,i*30.0,d.techs)
		ck(not actual.is_empty(),"Actual paid authored workplace "+id)
		if actual.is_empty():continue
		stations[id]=actual.id;ck(owner.set_crew(actual.id,4).ok,"Actual assigned builders")
	if stations.size()!=3:quit(1);return
	ck(advance(owner,20),"Actual construction time completes all workstations")
	for id in stations:
		ck(owner.is_operational(stations[id]),"Actual operational station")
		ck(Industry.station(id)==Assets.station(id) and Industry.recipe_ids(id)==Assets.recipe_ids(id),"Actual exact recipe alias")
		ck(not owner.recipe_quote(stations[id],"clay_pot",["ceramic.basic","masonry.adobe"],"Neolithic",1).ready,"Unrelated ceramic recipe denied")
	var prep:=catalog.recipe("prepare_adobe_mix");var cure:=catalog.recipe("cure_adobe_brick")
	ck(prep.workstation==Assets.PREP and cure.workstation==Assets.ADOBE and Plans._matches_materials(prep.outputs,{"adobe_mix":16}) and Plans._matches_materials(cure.inputs,{"adobe_mix":16}) and Plans._matches_materials(cure.outputs,{"adobe_brick":12}),"Actual exact two-stage Adobe chain")
	for res in prep.inputs:ck(stock.credit_external(res,int(prep.inputs[res])*15,"fixture:adobe_input:"+res),"Finite 15 batches original raw inputs")
	for i in 15:
		var start:Dictionary=owner.start_recipe(stations[Assets.PREP],prep.id,["masonry.adobe"],"Neolithic",2)
		ck(start.ok,"Actual Adobe preparation batch")
		ck(advance(owner,owner.current_day()+1),"Elapsed preparation work")
		var cured:Dictionary=owner.start_recipe(stations[Assets.ADOBE],cure.id,["masonry.adobe"],"Neolithic",2)
		ck(cured.ok,"Actual cure batch reserves owned mix")
		ck(stock.available("adobe_brick")==i*12,"No instant cured stock")
		ck(advance(owner,owner.current_day()+2,31),"Actual elapsed curing time")
		ck(stock.available("adobe_brick")==12*(i+1) and stock.available("adobe_mix")==0,"Exact finite cured output")
	ck(stock.available("adobe_brick")==180 and stock.audit().valid,"180 real bricks, conserved stock")
	var fired:Dictionary=catalog.recipe("brick_from_clay")
	ck(credit(stock,fired.inputs,"fired"),"Actual finite fired brick inputs")
	var fire_job:=owner.start_recipe(stations[Assets.FIRED],fired.id,[fired.tech],"Neolithic",2)
	ck(fire_job.ok and fire_job.job.station_type=="BLD-000040","Existing canonical fired recipe runs only here")
	ck(advance(owner,owner.current_day()+1) and stock.available("fired_brick")==8,"Actual distinct fired brick output")
	# Preserve old material-plan policy for a legacy cobble-only site.
	var lean:=begin_build(world,owner,stock,"BLD-000001",110,["stone_tools"],"cobble_lean_to_weights")
	ck(not lean.is_empty() and owner.snapshot().get("material_plan_policy")=="early_cobble_anchors_v1","Legacy plan save still uses exact v1 policy")
	var legacy_snapshot:=owner.snapshot();var legacy_stock:=stock.snapshot()
	var legacy_owner:=Construction.new();var lp:=Production.new(catalog)
	ck(lp.restore(legacy_stock) and legacy_owner.configure(world,lp,defs,0,16) and legacy_owner.restore(legacy_snapshot),"Legacy material-plan save accepted")
	var homes:Dictionary={};var expected:Dictionary={"BLD-000012":60,"BLD-000015":120}
	for i in ["BLD-000012","BLD-000015"].size():
		var id:String=["BLD-000012","BLD-000015"][i];var home:Dictionary=owner.definition(id);var alt:String=AdobePlans.PLANS[id].id
		var standard:=owner.construction_material_plan(id,"standard");var chosen:=owner.construction_material_plan(id,alt)
		ck(standard.stages==home.stages and chosen.stages[1].materials=={"adobe_brick":expected[id]},"Only actual Adobe wall stock altered")
		for k in home.stages.size():
			if k!=1:ck(chosen.stages[k]==standard.stages[k],"All other default stages unchanged")
			else:ck(chosen.stages[k].labor_hours==standard.stages[k].labor_hours,"Wall labor unchanged")
		var point:=world.from_global_meters(750000+150+i*55,750000)
		ck(not owner.assess(id,point[0],point[1],owner.current_day(),home.techs,home.era,0,alt).ok,"New Adobe plan needs actual technology token")
		var techs:Array=home.techs.duplicate();techs.append("masonry.adobe")
		var made:=begin_build(world,owner,stock,id,150+i*55,techs,alt)
		ck(not made.is_empty(),"Actual paid Adobe material-plan house")
		if made.is_empty():continue
		homes[id]=made.id;ck(owner.set_crew(made.id,6).ok,"Actual wall construction labor")
	if homes.size()!=2:quit(1);return
	ck(owner.snapshot().material_plan_policy==AdobePlans.POLICY,"New policy only when actual Adobe plans present")
	var pending:=owner.snapshot();var pending_stock:=stock.snapshot()
	var check_owner:=Construction.new();var check_stock:=Production.new(catalog)
	ck(check_stock.restore(pending_stock) and check_owner.configure(world,check_stock,defs,0,16) and check_owner.restore(pending),"Actual new plan pending save restores")
	var forged:=pending.duplicate(true);forged.material_plan_policy="early_cobble_anchors_v1"
	ck(not check_owner.restore(forged),"Old policy cannot misrepresent new plan")
	forged=pending.duplicate(true)
	for r in forged.buildings:
		if r.id==homes["BLD-000012"]:r.accepted_techs.erase("masonry.adobe")
	ck(not check_owner.restore(forged),"Forged missing Adobe entitlement rejected")
	var target:=owner.current_day()+60
	ck(advance(owner,target,37) and advance(check_owner,target,1),"Actual planned construction deterministic across different budgets")
	for id in homes:
		var inst:String=homes[id]
		ck(owner.is_operational(inst) and stock.reservation("build:"+inst+":stage:1").requirements=={"adobe_brick":expected[id]} and stock.reservation("build:"+inst+":stage:1").status=="consumed","Actual finished house consumes exact paid Adobe brick receipt")
	ck(stock.available("adobe_brick")==0 and stock.snapshot()==check_stock.snapshot() and stock.audit().valid,"All 180 bricks consumed exactly once")
	var presenter:=Presenter.new();root.add_child(presenter)
	ck(presenter.bind(world,owner) and presenter.refresh(0,0,200).ok and presenter.view_snapshot().meshes.has(stations[Assets.PREP]) and Art.v1_picture(Assets.ADOBE)!=null,"Actual integrated exteriors and cards")
	presenter.free()
	var paid_adobe:=0
	for id in homes:
		var inst:String=homes[id]
		var q:=owner.demolition_quote(inst,["research.demolition_recycling"])
		ck(q.ok and int(q.resources.get("adobe_brick",0))==int(expected[id])/2,"Salvage derived from actually paid Adobe bricks, not original raw clay wall")
		ck(owner.demolish(inst,["research.demolition_recycling"]).ok,"Actual finite salvage transaction")
		paid_adobe+=int(expected[id])/2
		ck(not owner.demolish(inst,["research.demolition_recycling"]).ok,"Duplicate demolition refund rejected")
	ck(stock.available("adobe_brick")==paid_adobe and paid_adobe==90 and stock.audit().valid,"Exact conserved salvage of 90 actual bricks")
	print("CITY_ADOBE_CONSTRUCTION_QA checks=",checks," failures=",failures," sites=",stations.size()," bricks_consumed=180 houses=",homes.size()," max_triangles=",max_triangles)
	quit(1 if failures else 0)
