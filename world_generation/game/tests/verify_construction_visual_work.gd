extends SceneTree
## Visual-only tests. Explicit fixture assignments model shape/route ownership;
## actual named shifts and finite receipts are independently proven by owner QA.
const View=preload("res://game/scripts/settler_view.gd")
const Prop=preload("res://game/scripts/construction_worker_prop.gd")
const Piles=preload("res://game/scripts/starter_supply_piles.gd")
const Icons=preload("res://game/scripts/construction_status_icons.gd")
const Outline=preload("res://game/scripts/construction_outline.gd")
const RADIUS:=892062058.076
class Ground:
	extends RefCounted
	var anchor_height:=10.0
	func local_xy(a:float,b:float)->Array:return [b*RADIUS,-a*RADIUS]
	func sample(_a:float,_b:float,_d:int)->Dictionary:return {"height":10.0,"water":"none"}
	func local_sample(_x:float,_y:float,_d:int)->Dictionary:return {"height":10.0,"water":"none"}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*RADIUS
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",why)
func _initialize()->void:call_deferred("run")
func actor_fixture(parent:Node)->Node3D:
	var actor:=Node3D.new();parent.add_child(actor)
	var sk:=Skeleton3D.new();actor.add_child(sk)
	sk.add_bone("upper_arm.R");sk.add_bone("forearm.R");sk.set_bone_parent(1,0);sk.add_bone("hand.R");sk.set_bone_parent(2,1)
	sk.set_bone_rest(1,Transform3D(Basis.IDENTITY,Vector3(0,.2,0)));sk.set_bone_rest(2,Transform3D(Basis.IDENTITY,Vector3(0,.2,0)))
	return actor
func run()->void:
	var w:=Ground.new()
	var v:=View.new();root.add_child(v)
	var a:=actor_fixture(v);var b:=actor_fixture(v)
	v.actors[0]=a;v.actors[1]=b
	v._recipes=[{"entity_id":"camp-01"},{"entity_id":"camp-02"}]
	v._targets=[{"pos":Vector3(6,0,0),"angle":0.0},{"pos":Vector3(7,0,0),"angle":0.0}]
	var people:Array=[{"entity_id":"camp-01"},{"entity_id":"camp-02"}]
	var owner_rows:Dictionary={"camp-01":{"action":"collect","site":[0.0,6.0/RADIUS],"source":[0.0,0.0],"day":2,"radius":1.5,"site_open":true},"camp-02":{"action":"build","site":[0.0,7.0/RADIUS],"day":2,"site_open":true},"nobody":{"action":"build","site":[0.0,0.0],"day":2,"site_open":true}}
	var named:=v._work_rows(w,people,owner_rows,{})
	ck(named.size()==2 and named[0].entity_id=="camp-01" and named[1].entity_id=="camp-02","only admitted actual resident IDs projected")
	v._sync_construction_routes(w,named)
	ck(v._travel.has(0) and v._travel[0].kind=="construction" and v._targets[0].pos.is_equal_approx(Vector3.ZERO) and not v._travel.has(1),"only named material carrier starts at known source")
	v._advance_construction_props(.1)
	ck(v._work_props.size()==2 and v._work_props[0].action=="collect" and v._work_props[1].action=="build","real hand attachments for valid material/hammer shift")
	var hammer:BoneAttachment3D=v._work_props[1]
	var sk:=b.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var q:=sk.get_bone_pose_rotation(0)
	v._advance_construction_props(.24)
	var tool_mesh:=hammer.get_child(0) as MeshInstance3D
	var tool_arrays:Array=tool_mesh.mesh.surface_get_arrays(0)
	ck(not sk.get_bone_pose_rotation(0).is_equal_approx(q) and hammer.bone_name=="hand.R" and hammer.get_child_count()==1 and tool_mesh.mesh.get_surface_count()==1 and tool_arrays[Mesh.ARRAY_VERTEX].size()==72 and tool_arrays[Mesh.ARRAY_COLOR].size()==72,"named builder visibly moves the two-piece 24-triangle hammer in one colored material submission")
	v._paused=true
	q=sk.get_bone_pose_rotation(0);v._advance_construction_props(10.0)
	ck(sk.get_bone_pose_rotation(0).is_equal_approx(q),"paused hammer freezes")
	v._paused=false
	for i in 800:v._advance_search_walks(.03)
	v._advance_construction_props(.1)
	ck(not v._travel.has(0) and not v._work_props.has(0) and v._targets[0].pos.is_equal_approx(Vector3(6,0,0)),"completed cosmetic route removes actual carried bundle without replay")
	v._sync_construction_routes(w,named)
	ck(not v._travel.has(0),"same day shift cannot replay delivery across refreshes")
	owner_rows["camp-02"].site_open=false
	owner_rows["camp-01"].source=[]
	named=v._work_rows(w,people,owner_rows,{})
	ck(named.size()==1 and not named.has(1),"completed site cannot retain hammer")
	v._sync_construction_routes(w,named);v._advance_construction_props(.1)
	ck(v._work_props.is_empty() and v._travel.is_empty(),"missing source and completed site never grant visible phantom work")
	owner_rows["camp-01"].source=[0.0,0.0]
	ck(v._work_rows(w,people,owner_rows,{"camp-01":{"day":2}}).is_empty(),"simultaneous named search supersedes conflicting visual task")
	# A new exact source-aware shift may have mixed resources from the
	# same source and an additional real storage point. Only outward
	# delivery legs carry materials; return to next source is empty.
	owner_rows["camp-01"].day=3
	owner_rows["camp-01"].routes=[
		{"source":[0.0,0.0],"site_id":"yard-a","resource":"oak_branch","units":7},
		{"source":[0.0,0.0],"site_id":"yard-a","resource":"river_pebble","units":3},
		{"source":[0.0,2.0/RADIUS],"site_id":"yard-b","resource":"common_reed_fiber","units":4}]
	named=v._work_rows(w,people,owner_rows,{})
	var group_rows:Array=named[0].pickup_groups
	ck(group_rows.size()==2 and group_rows[0].resources=={"oak_branch":7,"river_pebble":3} and group_rows[1].resources=={"common_reed_fiber":4},"exact same-source resource rows combine, distinct paid store preserved")
	v._sync_construction_routes(w,named)
	ck(v._travel[0].stops.size()==3 and v._travel[0].payloads.size()==3 and v._travel[0].payloads[1].is_empty(),"two real source trips, empty return leg between; no invented carrying")
	v._advance_construction_props(.03)
	ck(v._work_props[0].payload.resources==group_rows[0].resources,"real mixed payload attached to actual worker hand")
	var saw_empty:=false;var saw_second:=false
	for j in 1000:
		v._advance_search_walks(.015);v._advance_construction_props(.015)
		if not v._travel.has(0):break
		var leg:int=v._travel[0].leg
		if leg==1:saw_empty=not v._work_props.has(0)
		if leg==2 and v._work_props.has(0):
			saw_second=v._work_props[0].payload.resources==group_rows[1].resources
	ck(saw_empty and saw_second and not v._travel.has(0) and not v._work_props.has(0),"actual multi-source walk/empty return/second exact resource bundle/cleanup")
	owner_rows["camp-01"].day=4;owner_rows["camp-01"].routes[0].units=25
	named=v._work_rows(w,people,owner_rows,{})
	v._sync_construction_routes(w,named)
	ck(named[0].source.is_empty() and not v._travel.has(0),"forged over-capacity named route fails closed, no material prop")
	# A fast real day can supersede an unfinished cosmetic route. A fresh
	# named decision must not get permanently consumed merely because an
	# older visual leg was still active.
	owner_rows["camp-01"].routes=[{"source":[0.0,0.0],"site_id":"camp","resource":"oak_branch","units":2}]
	owner_rows["camp-01"].day=5
	named=v._work_rows(w,people,owner_rows,{})
	v._sync_construction_routes(w,named);v._advance_construction_props(0.1)
	ck(v._work_props.has(0) and v._work_props[0].payload.resources=={"oak_branch":2},"actual old visual route has exact cargo")
	owner_rows["camp-01"].day=6;owner_rows["camp-01"].routes[0].resource="river_pebble"
	named=v._work_rows(w,people,owner_rows,{})
	v._sync_construction_routes(w,named);v._advance_construction_props(0.1)
	ck(v._work_props.has(0) and v._work_props[0].payload.resources=={"river_pebble":2} and v._work_seen["camp-01"][0]==6,"new paid day replaces stale presentation, only current exact cargo remains")
	v._travel[0].kind="search"
	owner_rows["camp-01"].day=7;owner_rows["camp-01"].routes[0].resource="oak_leaf"
	named=v._work_rows(w,people,owner_rows,{})
	v._sync_construction_routes(w,named);v._advance_construction_props(.1)
	ck(v._travel[0].kind=="search" and not v._work_props.has(0) and v._work_seen["camp-01"][0]==6,"real search not overridden and new shift not prematurely marked seen")
	v._targets[0]=v._travel[0].home;v._travel.erase(0)
	v._sync_construction_routes(w,named);v._advance_construction_props(.1)
	ck(v._travel.has(0) and v._work_props[0].payload.resources=={"oak_leaf":2} and v._work_seen["camp-01"][0]==7,"deferred real delivery becomes visible once search releases route")
	# Exact real Performance rank fixture: 13 idle citizens slightly nearer
	# than the proved material carrier. The selected far citizen keeps
	# priority, and the named delivery stays within the same 12-rig cap.
	var rank_view:=View.new();root.add_child(rank_view)
	for i in 14:
		rank_view._recipes.append({"entity_id":"rank-%d"%i})
		rank_view._targets.append({"pos":Vector3(float(i)+1,0,0),"angle":0.0})
	rank_view._construction_rows[13]={"action":"collect"}
	rank_view._travel[13]={"kind":"construction","home":rank_view._targets[13]}
	var ranked:Array=rank_view._ranked_actor_candidates(Vector3.ZERO,45.0,"rank-12","low").slice(0,12)
	ck(ranked.size()==12 and ranked[0].index==12 and ranked[1].index==13,"actual Performance selection first, named carrier second, unchanged twelve-rig cap")
	rank_view._travel.clear()
	ranked=rank_view._ranked_actor_candidates(Vector3.ZERO,45.0,"rank-12","low").slice(0,12)
	ck(not ranked.any(func(row):return row.index==13),"carrier without actual visible route not promoted")
	rank_view._construction_rows.clear();rank_view.free()
	# One bounded visible pile per group, exact source counts held in read-only
	# metadata and never equal to arbitrary per-unit geometry instances.
	var groups:Array=[{"resource":"oak_branch","units":22},{"resource":"river_pebble","units":10},{"resource":"common_reed_fiber","units":6}]
	var pile_mesh:=Piles.mesh(groups,8,8)
	ck(pile_mesh!=null and pile_mesh.get_surface_count()==1 and pile_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR].size()>0,"genuine colored grouped supply geometry")
	var arrays:Array=pile_mesh.surface_get_arrays(0);var count:int=arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null else arrays[Mesh.ARRAY_VERTEX].size()
	ck(count<=groups.size()*Piles.MAX_PIECES*36 and Piles.mesh([],8,8)==null and not Piles.valid([groups[0],groups[0]]),"grouped supplies bounded, duplicates rejected, empty yard no phantom piles")
	var changed:=groups.duplicate(true);changed[0].units=23
	ck(Piles.signature(changed)==Piles.signature(groups) and changed!=groups,"nearby retained quantities reuse same geometry tier without hiding exact count")
	var icons:=Icons.new()
	ck(icons.texture("collect",0)!=icons.texture("collect",10000) and icons.texture("build",10000)!=icons.texture("collect",10000) and icons.texture("build",10000)==icons.texture("build",10000),"actual icon texture distinguishes material/build and fill, shared cache")
	var outline:=Outline.mesh(BoxMesh.new())
	ck(outline!=null and outline.surface_get_primitive_type(0)==Mesh.PRIMITIVE_LINES and outline.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()<=Outline.MAX_LINES*2,"real exterior edges and bounded line mesh")
	# This exact authored GLB is optional in code-only CI. On Android staging
	# this path refers to the verified mobile derivative of the same rig.
	var path:="res://citizen_assets/v1/SPC-000001/CIT-SPC-000001-adult-male-01.glb"
	var actual_import:=0
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":ck(ResourceLoader.exists(path),"actual mobile rig is present in compact QA stage")
	if ResourceLoader.exists(path):
		var pack:=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		ck(pack!=null,"actual citizen asset present is importable")
		if pack!=null:
			var real:=pack.instantiate() as Node3D;root.add_child(real)
			var tool:=Prop.new();ck(tool.attach(real,"build"),"actual authored rig hand accepts hammer")
			if tool.get_parent()!=null:
				var rig:=tool.get_parent() as Skeleton3D;var before:=rig.get_bone_pose_rotation(rig.find_bone("forearm.R"))
				tool.pose(.2)
				ck(not rig.get_bone_pose_rotation(rig.find_bone("forearm.R")).is_equal_approx(before),"actual imported forearm animates hammer")
				tool.detach_pose();actual_import=1
			else:tool.free()
			real.queue_free()
	v.queue_free();await process_frame
	print("CONSTRUCTION_VISUAL_WORK_QA checks=",checks," failures=",failures," actual_import=",actual_import)
	quit(1 if failures else 0)
