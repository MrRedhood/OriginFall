extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=42
	var anchor_height:=10.0
	func assess_site(_a:float,_b:float,_f:float,_d:int)->Dictionary:return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_a:float,_b:float,_d:int)->Dictionary:return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*892062058.076
	func local_xy(a:float,b:float)->Array:return [b*892062058.076,-a*892062058.076]
class FixtureProvider:
	extends RefCounted
	var catalog:Dictionary
	var rows:Array
	func visual_catalog()->Dictionary:return catalog
	func render_snapshot(_a:float,_b:float,_r:float,_n:int)->Dictionary:return {"ok":true,"version":1,"world_seed":"42","rows":rows}
var checks:=0
var errors:=0
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:errors+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func populate(stock,definition:Dictionary):
	var totals:Dictionary={}
	for stage in definition.stages:
		for code in stage.materials:totals[code]=int(totals.get(code,0))+int(stage.materials[code])
	for code in totals:ck(stock.credit_external(code,totals[code],"clarity-test:"+definition.id+":"+code),"credit finite fixture construction materials")
func ready(p,id:String,expected:String)->void:
	for i in 1000:
		p.refresh(0,0)
		if p.view_snapshot().meshes.get(id,{}).get("mesh","")==expected:return
		await process_frame
	ck(false,"actual pack mesh resolved "+expected)
func advance(owner,day:int):
	for i in 100:
		var r:Dictionary=owner.advance_budget(day,10)
		if not r.ok:ck(false,"real work budget");return
		if not r.pending:return
	ck(false,"bounded work complete")
func run():
	var world:=FixtureWorld.new()
	var stock:=Production.new()
	var owner:=Construction.new()
	var defs=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(owner.configure(world,stock,defs,0,2),"real construction owner configured")
	populate(stock,owner.definition("BLD-000001"))
	populate(stock,owner.definition("PBL-000014"))
	var a:Dictionary=owner.place("BLD-000001",0,0,0)
	var b:Dictionary=owner.place("PBL-000014",0,40.0/892062058.076,0,["masonry","industrial_construction"],false,"Industrial")
	ck(a.ok and b.ok,"real BLD/PBL plans")
	if not a.ok or not b.ok:quit(1);return
	var aid:String=a.instance.id;var bid:String=b.instance.id
	var v:=Presenter.new();root.add_child(v)
	ck(v.bind(world,owner),"local actual provider bound")
	await ready(v,aid,"BLD-000001_frame")
	await ready(v,bid,"PBL-000014_R2")
	var first:=v.view_snapshot()
	ck(first.status_badges.get(aid)=="Planned" and first.status_badges.get(bid)=="Planned","planned labels")
	var bp:MeshInstance3D=v.get_node(bid)
	var ghost:=bp.material_override
	var orig_aabb:=bp.get_aabb()
	ck(v.view_snapshot().meshes[aid].visual_state=="blueprint_proxy","authored frame ghost while planned")
	ck(owner.set_crew(aid,1).ok and owner.set_crew(bid,1).ok,"two actual crew assignments")
	advance(owner,1)
	var old_owner:=owner.snapshot();var old_stock:=stock.snapshot()
	v.refresh(0,0)
	var work:=v.view_snapshot()
	var progress:Dictionary=owner.progress(aid)
	ck(work.status_badges[aid]=="Building %d%%"%floori(100.0*progress.labor_done/progress.labor_total),"actual shelter labor percentage label")
	ck(work.status_badges[bid].begins_with("Building"),"actual factory labor label")
	ck(work.meshes[aid].mesh=="BLD-000001_frame" and work.meshes[aid].visual_state=="authored","actual active frame preserved")
	ck(work.meshes[bid].mesh=="PBL-000014_R2" and work.meshes[bid].visual_state=="construction_proxy","active independent PBL proxy")
	ck(bp.material_override!=ghost and bp.material_override.vertex_color_use_as_albedo,"active proxy distinct retaining vertex colors")
	ck(bp.get_aabb()==orig_aabb and bp.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR].size()>0,"actual colored imported mesh retains bounds")
	ck(owner.snapshot()==old_owner and stock.snapshot()==old_stock,"visual refresh never changes resource/work state")
	advance(owner,3)
	await ready(v,aid,"BLD-000001_R0")
	ck(not v.view_snapshot().status_badges.has(aid),"completed shelter removes label")
	ck(v.get_node(aid).material_override==null,"completion retains authored material")
	# Explicit independent read-only renderer fixture: existing actual PBL and BLD
	# damaged meshes; does not fabricate owner health, wear, or resource changes.
	var source:=Source.new();source.configure(world,owner)
	var mock:=FixtureProvider.new();mock.catalog=source.visual_catalog();mock.rows=[]
	for i in 12:
		mock.rows.append({"id":"TEST-%02d"%i,"definition_id":"PBL-000014","status":"complete","condition":1700,"position":[float(i*4),0,0],"distance_m":float(i*4)})
	mock.rows.append({"id":"FRAME-DAMAGE","definition_id":"BLD-000001","status":"complete","condition":2100,"position":[0,0,4],"distance_m":4.5})
	ck(v.bind_source(mock),"native-compatible fixture provider")
	await ready(v,"TEST-00","PBL-000014_R1")
	await ready(v,"FRAME-DAMAGE","BLD-000001_damaged")
	var damaged:=v.view_snapshot()
	ck(damaged.status_badges.size()==8,"near labels capped at eight")
	ck(damaged.status_badges["TEST-00"]=="Damaged · 17% condition" and damaged.status_badges["FRAME-DAMAGE"]=="Damaged · 21% condition","condition labels factual")
	ck(v.get_node("TEST-00").material_override.vertex_color_use_as_albedo and v.get_node("FRAME-DAMAGE").material_override==null,"PBL damage preserves source color, BLD uses actual authored damage")
	ck(v.inspection_candidates().size()==13,"picking still includes all actual building meshes, not labels")
	var node:Label3D=v.get_node("TEST-00/WorkStatus")
	ck(node.fixed_size and node.billboard==BaseMaterial3D.BILLBOARD_ENABLED and not node.no_depth_test,"fixed-size readable billboard depth occluded")
	mock.rows[0].distance_m=150;mock.rows[0].position=[150,0,0];v.refresh(0,0)
	ck(not v.view_snapshot().status_badges.has("TEST-00"),"distant status label suppressed")
	mock.rows=[];v.refresh(0,0)
	ck(v.view_snapshot().meshes.is_empty() and v.view_snapshot().status_badges.is_empty(),"stream unload removes labels")
	v.queue_free()
	await process_frame
	print("CONSTRUCTION CLARITY checks=",checks," failures=",errors," actual progression=",progress.labor_done,"/",progress.labor_total)
	quit(1 if errors else 0)
