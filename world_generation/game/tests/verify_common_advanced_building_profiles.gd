extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const PanelView=preload("res://game/scripts/asset_profile_panel.gd")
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
	var prod=Production.new(catalog);var defs=read("res://game/data/building_definitions.json")
	var owner=Construction.new();var world=FixtureWorld.new()
	ck(owner.configure(world,prod,defs,0,8),"Actual construction catalog validates")
	var profiles=Profiles.new(catalog);profiles.construction_catalog=owner
	var refs:Dictionary={}
	for row in profiles.reference_rows():refs[row[0]]=row
	var future:Dictionary={}
	for r in read("res://game/data/station_expansion_report.json").future_unplaceable_stations:future[r.id]=r
	var ids:Array=[]
	for n in range(851,1001):ids.append("BLD-%06d"%n)
	for n in range(1101,1201):ids.append("BLD-%06d"%n)
	var scopes:Dictionary={};var families:Dictionary={};var descriptions:Dictionary={}
	var recipe_count:=0;var before:String=JSON.stringify(prod.snapshot()).sha256_text()
	var panel=PanelView.new();root.add_child(panel);await process_frame
	for id in ids:
		var p:Dictionary=profiles.inspect(id);var d:Dictionary=owner.definition(id);var rr:Array=catalog.list_recipes("",id)
		var scope:String=p.profile_construction_scope;var family:String=p.profile_planning_family
		scopes[scope]=int(scopes.get(scope,0))+1
		families[family]=int(families.get(family,0))+1
		ck(p.asset_id==id and p.name==refs[id][1] and p.category==refs[id][2] and p.get("era","")==refs[id][3],"Exact unchanged lookup "+id)
		ck(p.profile_source_record_id==id and p.design_source=="originfall_buildings_mega_batch_006_030.md" and p.source=="docs/assets/asset_status.md" and p.profile_visual_manifest.begins_with("assets/qa/"),"Exact canonical profile evidence "+id)
		ck(p.description.length()>100 and p.description.contains("visual envelope:") and p.description.contains("not construction footprint") and not descriptions.has(p.description) and p.profile_visual_envelope_m.size()==2 and minf(p.profile_visual_envelope_m[0],p.profile_visual_envelope_m[1])>0,"Unique geometry and explicit envelope interpretation "+id)
		descriptions[p.description]=true
		ck(p.name.to_lower().contains(str(p.profile_specialization).to_lower()) and p.use.length()>90 and p.find.length()>65 and p.acquire.length()>80,"Specific use and limitation "+id)
		ck(p.linked_resources.is_empty() and p.recipes.is_empty() and p.used_in.is_empty() and not p.has("resource_id") and p.instance_id=="","Profile has no stock or instance entitlement "+id)
		ck(panel.open_profile(p) and panel.title_label.text==p.name and panel.body.text.contains(PlayerText.clean(p.description)) and panel.body.text.contains(PlayerText.clean(p.status)) and panel.action_bar.get_child_count()==0,"Actual read-only panel content "+id)
		if not d.is_empty():
			ck(scope=="construction_only_operation_blocked" and not future.has(id) and not d.operation_blockers.is_empty() and p.profile_operation_blockers==d.operation_blockers and p.use.contains(d.operation_blockers[0]) and p.find.contains(d.era),"Exact blocked existing station "+id)
			ck(p.find.contains(str(int(d.max_slope_deg))+"°") and p.find.contains(d.site_rule) and p.status.contains("explicitly blocked"),"Current actual site rule "+id)
		elif future.has(id):
			ck(scope=="future_unplaceable_station" and p.profile_operation_blockers==[future[id].blocked_reason] and p.use.contains(future[id].blocked_reason) and p.status.contains("station unavailable"),"Exact future unavailable station "+id)
			ck(not owner.place(id,0,0,0,[]).ok,"Unavailable future station cannot be placed "+id)
		else:
			ck(scope=="art_only" and rr.is_empty() and p.status.contains("construction and specific operation not implemented") and p.acquire.contains("no exact current construction definition"),"Art-only correctly unavailable "+id)
			ck(not owner.place(id,0,0,0,[]).ok,"No unauthorized visual-only construction "+id)
		if scope!="art_only":
			var expected:Array=[]
			for r in rr:
				expected.append(r.id)
				for out in r.outputs:ck(p.use.contains(catalog.resource(out).name),"Correct existing recipe output "+id+"/"+out)
				var reason:String=RecipeStatus.describe(r,owner)
				ck(reason.contains("Station unavailable") if d.is_empty() else reason.contains("Operation service blockers"),"Actual recipe execution limitation "+id)
			ck(expected==p.profile_station_recipe_ids,"Only exact prior recipe associations "+id)
			recipe_count+=rr.size()
		panel.close_profile()
	ck(scopes=={"art_only":244,"construction_only_operation_blocked":2,"future_unplaceable_station":4} and recipe_count==11,"Exact status and recipe counts")
	ck(families=={"education":50,"research":50,"housing":50,"civic":50,"speculative_advanced":50},"Five source families with 50 each")
	ck(before==JSON.stringify(prod.snapshot()).sha256_text() and owner.list_instances().is_empty(),"No stock grant or creation after inspection")
	ck(profiles.cache_count()<=3,"Bounded shard cache")
	print("COMMON_ADVANCED_BUILDING_PROFILE_QA profiles=",ids.size()," recipes=",recipe_count," scopes=",scopes," families=",families," checks=",checks," failures=",failures)
	panel.queue_free();await process_frame
	quit(0 if failures==0 else 1)
