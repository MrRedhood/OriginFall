extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const PanelView=preload("res://game/scripts/asset_profile_panel.gd")
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Manual=preload("res://game/scripts/city_manual_workshop_variants.gd")
const V2_ONLY_STATIONS={"PBL-000038":["reclaim_owned_cotton_tunics","reclaim_owned_linen_loincloths","craft_reclaimed_patch_foot_wrap"],"PBL-000091":["domestic_weave_wool_rug"],"PBL-000154":["domestic_form_glass_bottles","domestic_form_recovered_glass_bottles"]}
const RecipeStatus=preload("res://game/scripts/recipe_reference_status.gd")
class FixtureWorld extends RefCounted:
	var world_seed:=763
	var radius:=892062058.076
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		return sqrt(pow(a-c,2)+pow(b-d,2))*radius
var checks:=0
var failures:=0
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func read(path:String)->Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
func _run()->void:
	var catalog=Catalog.new();ck(catalog.valid,"Real production catalog valid")
	var prod=Production.new(catalog)
	var defs=read("res://game/data/building_definitions.json")
	var owner=Construction.new()
	var world=FixtureWorld.new()
	ck(owner.configure(world,prod,defs,0,8),"Actual construction catalog validates")
	var profiles=Profiles.new(catalog);profiles.construction_catalog=owner
	var index:Dictionary={}
	for row in profiles.reference_rows():index[row[0]]=row
	var pbl=read("res://game/data/asset_profiles/PBL.json").records
	ck(pbl.size()==204,"Exact priority building profile coverage")
	var counts:Dictionary={}
	var recipe_count:=0
	var descriptions:Dictionary={}
	var before:String=JSON.stringify(prod.snapshot()).sha256_text()
	var panel=PanelView.new();root.add_child(panel);await process_frame
	for id in pbl:
		var p:Dictionary=profiles.inspect(id)
		var d:Dictionary=owner.definition(id)
		var rr:Array=catalog.list_recipes("",id)
		var scope:String=p.profile_construction_scope
		counts[scope]=int(counts.get(scope,0))+1
		ck(p.name==index[id][1] and p.category==index[id][2] and p.get("era","")==index[id][3] and p.asset_id==id,"Exact reference identity "+id)
		ck(p.description.length()>65 and p.use.length()>55 and p.find.length()>65 and p.acquire.length()>70 and not descriptions.has(p.description),"Non-generic unique specific appearance and limits "+id)
		descriptions[p.description]=true
		ck(p.profile_visual_nominal_dimensions_m.size()==2 and str(p.profile_visual_manifest).begins_with("assets/qa/priority_") and p.profile_historical_authoring_queue_row.contains(p.name),"Original source row and actual nominal visual dimensions "+id)
		ck(p.linked_resources.is_empty() and p.recipes.is_empty() and p.used_in.is_empty() and not p.has("resource_id") and p.instance_id=="","No static stock or authority "+id)
		ck(panel.open_profile(p) and panel.title_label.text==p.name and panel.body.text.contains(PlayerText.clean(p.description)) and panel.body.text.contains(PlayerText.clean(p.status)) and panel.action_bar.get_child_count()==0,"Actual visible read-only panel wording "+id)
		if d.is_empty():
			if V2_ONLY_STATIONS.has(id):
				ck(rr.map(func(q):return q.id)==V2_ONLY_STATIONS[id] and rr.all(func(q):return RecipeStatus.describe(q,owner).contains("Station unavailable")) and scope=="art_only" and p.gameplay_connection.kind=="reference" and p.find.contains("no current placeable construction definition"),"Exact V2-only metadata remains unavailable in legacy owner "+id)
			else:ck(rr.is_empty() and scope in ["art_only","field_art_only"] and p.find.contains("no current placeable construction definition"),"No false station claim "+id)
			ck(not owner.place(id,0,0,0,[]).ok,"No unavailable construction by static profile "+id)
			if scope=="field_art_only":
				ck(p.profile_visual_nominal_dimensions_m==[12.0,12.0] and p.use.contains("no crop yield") and p.acquire.contains("not a botanical species"),"Field tile not independently planted/harvested "+id)
		else:
			ck(scope in ["abstract_station_conditional","construction_only_operation_blocked"] and d.role=="processing" and d.site_rule=="drained" and p.find.contains(str(int(d.max_slope_deg))+"°") and p.find.contains(d.era),"Actual construction requirements "+id)
			ck(p.acquire.contains("tinted intact art proxies") and d.mesh_roles.construction=="R2" and d.mesh_roles.damaged=="R1","Actual state proxy limits "+id)
			var ids:Array=[]
			for r in rr:
				ids.append(r.id)
				for output_id in r.outputs:
					ck(p.use.contains(catalog.resource(output_id).name),"Only actual recipe output reference "+id+"/"+output_id)
				if d.get("operation_blockers",[]).is_empty():
					ck(RecipeStatus.describe(r,owner)=="" and p.status.contains("conditional recipe station"),"Conditional abstract production status "+id)
				else:
					ck(RecipeStatus.describe(r,owner).contains("Operation service blockers") and p.status.contains("explicitly blocked") and p.use.contains(d.operation_blockers[0]),"Actual blocked operation documented "+id)
			ck(ids==p.profile_station_recipe_ids and d.get("operation_blockers",[])==p.profile_operation_blockers,"No invented recipe associations "+id)
			recipe_count+=rr.size()
		panel.close_profile()
	ck(counts=={"art_only":163,"field_art_only":29,"abstract_station_conditional":10,"construction_only_operation_blocked":2} and recipe_count==60,"Exact checked legacy scope and 51 historical plus nine paid basket recipe stations")
	ck(before==JSON.stringify(prod.snapshot()).sha256_text() and owner.list_instances().is_empty(),"Inspection cannot grant stock or structure ownership")
	ck(profiles.cache_count()<=3,"Existing bounded cache preserved")
	var virtual:=VWorld.new();var session:=Session.new()
	ck(virtual.configure_virtual(763) and session.configure(virtual) and session.construction.tile_placement_enabled(),"Actual separate V2 gameplay owner")
	if session.ready:
		var current:=Profiles.new(session.catalog);current.construction_catalog=session.construction;current.bind_gameplay_scope(virtual,null,session.production)
		var baseline:String=JSON.stringify(session.production.snapshot()).sha256_text()
		for id in V2_ONLY_STATIONS:
			var d:Dictionary=session.construction.definition(id)
			var proof:=Classifier.building(d,session.catalog,session.construction)
			var p:Dictionary=current.inspect(id)
			ck(Manual.matches(d) and proof.effects==["manual_recipe"] and proof.recipe_ids==V2_ONLY_STATIONS[id] and p.gameplay_connection.kind=="build" and p.profile_construction_scope=="staged_construction" and p.construction_requirements.role=="processing","Exact V2 owner and only paid manual capability "+id)
			ck(p.recipes.size()==V2_ONLY_STATIONS[id].size() and p.use==Manual.notes(id) and p.linked_resources.is_empty() and p.instance_id=="" and not p.has("resource_id"),"Exact V2 recipe list and honest scene/stock wording "+id)
			for rid in V2_ONLY_STATIONS[id]:
				var q:Dictionary=session.catalog.recipe(rid)
				ck(q.workstation==id and Manual.accepts(id,q) and RecipeStatus.describe(q,session.construction).is_empty(),"Exact V2 recipe has real canonical owner "+rid)
		ck(baseline==JSON.stringify(session.production.snapshot()).sha256_text() and session.construction.list_instances().is_empty() and current.cache_count()<=3,"V2 profile inspection also cannot create stock, sites or unbounded cache")
	print("PRIORITY_BUILDING_PROFILE_QA profiles=",pbl.size()," recipes=",recipe_count," scopes=",counts," checks=",checks," failures=",failures)
	panel.queue_free();await process_frame
	quit(0 if failures==0 else 1)
