extends SceneTree
const Housing=preload("res://game/scripts/city_housing_expansion.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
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
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
func _initialize()->void:call_deferred("run")
func advance(owner,day:int,budget:int)->bool:
	for i in 100000:
		var progress:Dictionary=owner.advance_budget(day,budget)
		if not progress.ok:return false
		if not progress.pending:return true
	return false
func run()->void:
	var audit:=Housing.audit_summary()
	print("HOUSING audit ",audit," ids=",Housing.IDS.size())
	ck(Housing.IDS.size()==356 and audit.audited==524 and audit.existing==50 and audit.blocked==118,"verified source audit coverage")
	for id in ["BLD-000006","BLD-000007","BLD-000009","BLD-000018","BLD-001261","BLD-001481","PBL-000146"]:
		ck(not Housing.has(id),"explicit unsupported assets remain blocked "+id)
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var expanded:=Housing.expand(base)
	ck(expanded.records.size()==base.records.size()+356 and expanded.compatible_prefix_counts.back()==base.records.size(),"append-only housing expansion")
	ck(Housing.expand(expanded)==expanded,"expansion idempotent without duplicates")
	for i in base.records.size():ck(expanded.records[i]==base.records[i],"original canonical definition unchanged")
	var total_triangles:=0;var max_triangles:=0
	for id in Housing.IDS:
		var d:=Housing.definition(id)
		ck(not d.is_empty() and d.role=="shelter" and d.capacity>0 and d.width_m<=d.site_width_m and d.depth_m<=d.site_depth_m and d.get("procedural_housing")==true,"actual definition "+id)
		var model:=Housing.mesh(id)
		if model==null:ck(false,"missing proxy "+id);continue
		var box:=model.get_aabb()
		ck(absf(box.position.y)<.0001 and box.size.x<=d.width_m+.0001 and box.size.z<=d.depth_m+.0001,"measured grounded proxy "+id)
		var arrays:Array=model.surface_get_arrays(0);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices=arrays[Mesh.ARRAY_INDEX]
		var tris:=int((indices.size() if indices is PackedInt32Array and not indices.is_empty() else vertices.size())/3)
		total_triangles+=tris;max_triangles=maxi(max_triangles,tris)
		ck(tris>0 and tris<=200,"bounded proxy geometry "+id)
		var picture:=Housing.picture(id);ck(picture!=null and picture.get_width()==128 and picture.get_height()==128,"actual 128px preview "+id)
	ck(Housing.cache_stats().meshes<=32 and Housing.cache_stats().pictures<=32,"bounded lazy geometry/card cache")
	ck(Housing.mesh("BLD-000006")==null and Housing.picture("BLD-000006")==null,"no placeholder visual for blocked asset")
	if "--data-only" not in OS.get_cmdline_user_args():
		var world:=FixtureWorld.new();var catalog=Catalog.new();var stock=Production.new(catalog)
		var old=Construction.new();var authority=Construction.new()
		ck(old.configure(world,stock,base,0,16),"prior construction catalog valid")
		ck(authority.configure(world,stock,expanded,0,16),"full expanded construction authority valid")
		ck(authority.restore(old.snapshot()),"actual prior empty snapshot reload")
		var id:="BLD-001251";var row:=authority.definition(id)
		if row.is_empty():quit(1);return
		ck(not authority.place(id,0,0,0,[],false,"Stone Age").ok,"new variant obeys technology/era gate")
		for stage in row.stages:
			for res in stage.materials:ck(stock.credit_external(res,int(stage.materials[res]),"fixture:"+str(checks)+":"+res),"paid inputs "+res)
		var quote:Dictionary=authority.assess(id,0.0,0.0,0,row.techs,row.era)
		ck(quote.ok and quote.tiles.width==ceili(row.site_width_m) and quote.tiles.depth==ceili(row.site_depth_m),"actual measured 1m tile footprint")
		var rotated:Dictionary=authority.assess(id,0.0,0.0,0,row.techs,row.era,90)
		ck(rotated.ok and rotated.tiles.width==quote.tiles.depth and rotated.tiles.depth==quote.tiles.width,"90 degree tile rotation swaps exact dimensions")
		var placed:Dictionary=authority.place(id,0.0,0.0,0,row.techs,false,row.era)
		ck(placed.ok and placed.instance.tiles==quote.tiles,"real valid snapped construction plan")
		if not placed.ok:printerr(placed);quit(1);return
		var inst:String=placed.instance.id
		ck(authority.set_crew(inst,16).ok,"bounded actual crew")
		ck(not authority.place(id,0,0,0,row.techs,false,row.era).ok,"new measured footprint blocks overlap")
		ck(advance(authority,120,100) and authority.is_operational(inst),"paid real housing completes")
		for i in row.stages.size():
			var rec:Dictionary=stock.reservation("build:"+inst+":stage:"+str(i))
			ck(rec.status=="consumed" and rec.requirements==row.stages[i].materials,"actual paid construction receipt")
		ck(stock.audit().valid,"construction resource conservation")
		ck(authority.homes_in_radius(0,0,160)>0,"operational shelter enters real housing query")
		var restored_stock=Production.new(catalog);var restored=Construction.new()
		ck(restored_stock.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))) and restored.configure(world,restored_stock,expanded,0,16) and restored.restore(JSON.parse_string(JSON.stringify(authority.snapshot()))),"actual paid housing save/load")
		ck(restored.is_operational(inst) and restored.get_instance(inst).definition_id==id,"persistent resident shelter identity")
		var presenter=Presenter.new();get_root().add_child(presenter)
		ck(presenter.bind(world,restored),"actual renderer binds all expanded legal housing identities")
		var refresh:Dictionary=presenter.refresh(0,0,200)
		ck(refresh.ok and presenter.view_snapshot().meshes.has(inst),"actual built procedural house rendered")
		if presenter.view_snapshot().meshes.has(inst):ck(presenter.view_snapshot().meshes[inst].mesh==id+"_fixed","correct distinct visual identity")
		ck(Art.v1_picture(id)!=null,"actual build menu card routes to generated preview")
		presenter.refresh(1.0,1.0,200)
		ck(presenter.view_snapshot().meshes.is_empty() and restored.is_operational(inst),"distance eviction leaves authoritative home intact")
		presenter.free()
		var forged:=expanded.duplicate(true);forged.records[-1].capacity=9999
		var reject=Construction.new();ck(not reject.configure(world,stock,forged,0,16),"non-authoritative capacity forgery rejected")
	print("CITY_HOUSING_QA checks=",checks," failures=",failures," meshes=",Housing.IDS.size()," total_triangles=",total_triangles," max_triangles=",max_triangles," cache=",Housing.cache_stats())
	quit(1 if failures else 0)
