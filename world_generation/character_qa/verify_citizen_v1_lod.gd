extends SceneTree
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const Budget=preload("res://game/scripts/citizen_render_budget.gd")
const SettlerView=preload("res://game/scripts/settler_view.gd")
var checks:=0
var failures:=0
var posed_vertices:=0
var motion_clips:=0
var imported_tiers:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("_run")
func _nodes(actor:Node)->Array:
	var result:Array=[]
	var stack:Array[Node]=[actor]
	while not stack.is_empty():
		var node:=stack.pop_back() as Node
		result.append(node)
		for child in node.get_children():stack.append(child)
	return result
func _load(presenter:RefCounted,recipe:Dictionary)->Dictionary:
	var started:Dictionary=presenter.request(recipe)
	if not started.ok:return {"ok":false,"reason":str(started)}
	for _i in 1200:
		if presenter.pending.is_empty():return presenter.instantiate_ready(recipe)
		await process_frame
		var polled:Dictionary=presenter.poll()
		if not polled.ok:return {"ok":false,"reason":str(polled)}
	return {"ok":false,"reason":"Timed out loading citizen pack"}
func _identity(id:String,stage:String,sex:String)->Dictionary:
	return {"entity_id":id,"species_id":"SPC-000001","visual_stage":stage,"sex":sex,"display_name":"QA "+id,"appearance_seed":"v1-"+id}
func _recipe(row:Dictionary,tier:String)->Dictionary:
	return {"ok":true,"asset_id":row.id,"tier":tier,"entity_id":"QA:"+row.id,"display_name":"QA "+row.id,"visual_signature":"qa-v1","lod":row.lods[tier],"cloth_materials":row.lods[tier].get("cloth_materials",[]),"cloth_tint":Color.WHITE,"scale":Vector3.ONE}

func _sample_skin(mesh:MeshInstance3D)->Array:
	var result:Array=[]
	var skeleton:=mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
	ck(skeleton!=null and mesh.skin!=null,"Imported visible tier has actual skin and skeleton")
	if skeleton==null or mesh.skin==null:return result
	skeleton.force_update_all_bone_transforms()
	for surface in mesh.mesh.get_surface_count():
		var arr:Array=mesh.mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var joints:PackedInt32Array=arr[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
		ck(not vertices.is_empty() and joints.size()==weights.size() and joints.size()%vertices.size()==0,"Actual skin arrays valid")
		if vertices.is_empty() or joints.size()!=weights.size() or joints.size()%vertices.size()!=0:continue
		var stride:=joints.size()/vertices.size()
		ck(stride==4 or stride==8,"Supported bone influence count")
		if stride!=4 and stride!=8:continue
		var step:=maxi(1,vertices.size()/64)
		for i in range(0,vertices.size(),step):
			var position:=Vector3.ZERO
			var weight_sum:=0.0
			var valid:=true
			for influence in stride:
				var k:int=i*stride+influence
				var weight:float=weights[k]
				if not is_finite(weight) or weight<0.0:valid=false;break
				if weight<=0.0:continue
				var binding:int=joints[k]
				if binding<0 or binding>=mesh.skin.get_bind_count():valid=false;break
				var bone:int=mesh.skin.get_bind_bone(binding)
				if bone<0:bone=skeleton.find_bone(mesh.skin.get_bind_name(binding))
				if bone<0 or bone>=skeleton.get_bone_count():valid=false;break
				var xform:Transform3D=skeleton.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(binding)
				position+=(xform*vertices[i])*weight
				weight_sum+=weight
			valid=valid and position.is_finite() and absf(weight_sum-1.0)<0.002
			ck(valid,"Actual sampled CPU skin transform and normalized weights")
			if valid:result.append(position);posed_vertices+=1
	return result
func _validate_actor(presenter:RefCounted,row:Dictionary,tier:String)->void:
	var r:Dictionary=_recipe(row,tier)
	var loaded:=await _load(presenter,r)
	ck(loaded.ok,"Actual V1 import and extraction "+row.id+" "+tier+" "+str(loaded.get("reason","")))
	if not loaded.ok:return
	var actor:Node3D=loaded.actor
	root.add_child(actor)
	var visible:Array=[]
	for node in _nodes(actor):
		if node is MeshInstance3D and node.visible:visible.append(node)
	ck(visible.size()==1,"One visible selected geometry tier")
	if visible.size()==1:
		var mesh:MeshInstance3D=visible[0]
		var total:=0
		for surface in mesh.mesh.get_surface_count():
			var arr:Array=mesh.mesh.surface_get_arrays(surface)
			var count:int=arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null else 0
			if count==0:count=arr[Mesh.ARRAY_VERTEX].size()
			total+=count/3
			ck(count%3==0 and count>0,"Actual imported triangle primitive")
		ck(total==int(row.lods[tier].triangles) and total<=Resolver.triangle_limit(tier,true),"Strict actual imported triangle cap")
		ck(mesh.name==row.lods[tier].visible_mesh,"Exact intended visible mesh")
		var player:AnimationPlayer=actor.get_node_or_null("CitizenMotion")
		var base:=_sample_skin(mesh)
		ck(not base.is_empty(),"Nonempty sampled actual skin")
		if tier=="R2":
			ck(player==null,"R2 crowd source has no active animation player")
		else:
			ck(player!=null,"R0/R1 retain actual authored clips")
			if player!=null:
				for original in row.lods[tier].animations:
					var clip:String=loaded.animation_map.get(original,"")
					ck(player.has_animation(clip),"Actor-local animation extracted")
					if not player.has_animation(clip):continue
					player.play(clip)
					var length:float=player.get_animation(clip).length
					player.seek(0.0,true);player.advance(0.0)
					var start:=_sample_skin(mesh)
					player.seek(length*.43,true);player.advance(0.0)
					var end:=_sample_skin(mesh)
					ck(start.size()==end.size() and not start.is_empty(),"Pose samples match")
					var moved:=false
					for i in mini(start.size(),end.size()):
						var distance:float=start[i].distance_to(end[i])
						ck(is_finite(distance) and distance<3.0,"Bounded actual sampled animated vertex")
						if distance>.0001:moved=true
					ck(moved,"Animation changes actual skin-transformed vertices")
					motion_clips+=1;player.stop()
	imported_tiers+=1
	Presenter.retire_overrides(actor);actor.free()

## Minimal deterministic fixture only for the existing settler view API:
## two chart axes in metres, flat ground, explicitly supplied residents.
## This does not stand in for actual world generation/lifecycle tests.
class FixtureWorld:
	var world_seed:=12
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var anchor_height:=0.0
	func local_xy(lat:float,lon:float)->Array:return [lat-anchor_lat,lon-anchor_lon]
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+east,lon+north]
	func sample(_lat:float,_lon:float,_day:float)->Dictionary:return {"height":0.0,"water":"none"}
class FixtureCamp:
	extends RefCounted
	var point:Array=[0.0,0.0]
	var residents:Array=[]
class FixtureOwner:
	func resident_sites()->Array:return []

func _wait_view(view:Node,world,camp,owner,zoom:float,focus:Vector3,count:int,crowd:bool)->bool:
	for i in 1800:
		if i%20==0:view.refresh(world,camp,owner,focus,zoom,false)
		var metrics:Dictionary=view.v1_metrics()
		if (int(metrics.crowd_instances)==count and int(metrics.individual_actors)==0) if crowd else (int(metrics.individual_actors)==count and int(metrics.crowd_instances)==0):return true
		await process_frame
	return false

func _verify_settlers()->void:
	var view:=SettlerView.new();root.add_child(view)
	ck(view.enable_v1(),"Virtual-world V1 explicit citizen profile")
	# Directly exercise the real temporary render allocator before loading art.
	# Neither this fixture nor the fallback mesh grants a simulation resident.
	view._v1_make_fallback(1)
	ck(view._v1_fallback.multimesh.instance_count==1,"One temporary silhouette allocates one GPU slot")
	view._v1_make_fallback(9)
	ck(view._v1_fallback.multimesh.instance_count==16,"Nine temporary silhouettes allocate at most sixteen slots")
	view._v1_make_fallback(2)
	ck(view._v1_fallback.multimesh.instance_count==2,"Temporary buffer shrinks when occupancy falls")
	view._v1_release_fallback()
	ck(view._v1_fallback==null and view.get_node_or_null("CitizenLoadingSilhouettes")==null,"Retired zero-occupancy fallback leaves active scene immediately")

	var world:=FixtureWorld.new();var camp:=FixtureCamp.new();var owner:=FixtureOwner.new()
	for i in 30:
		camp.residents.append(_identity("settler-%d"%i,"adult","male" if i<10 else "female"))
	view.begin_arrival(world,camp,owner,Vector3.ZERO,38.0)
	ck(await _wait_view(view,world,camp,owner,38.0,Vector3.ZERO,30,false),"All 30 supplied residents have actual near actors")
	ck(not view._arriving.is_empty(),"Actual 30-resident close R0/R1 opening gait plays")
	view._end_arrival()
	var near:Dictionary=view.v1_metrics()
	ck(near.individual_close==4 and near.individual_triangles<=4*2200+26*650,"Strict bounded near triangle budget")
	ck(await _wait_view(view,world,camp,owner,420.0,Vector3.ZERO,30,true),"30 exact static R2 instances, no individual actor nodes")
	var crowd:Dictionary=view.v1_metrics()
	ck(crowd.crowd_triangles<=30*150 and crowd.crowd_buckets>0 and crowd.crowd_buckets<30,"Chunked static MultiMesh reduces actor draws")
	ck(crowd.crowd_meshes<=view.V1_CROWD_CACHE_LIMIT,"Bounded reusable crowd meshes")
	ck(view._v1_fallback==null and crowd.fallback_instances==0,"Exact settled crowd has no retained fallback GPU buffer")
	var actual:=0
	for child in view.get_children():
		if child is MultiMeshInstance3D:
			var visible_count:int=child.multimesh.visible_instance_count
			actual+=visible_count
			ck(visible_count>0 and child.multimesh.instance_count>=visible_count and child.multimesh.instance_count<visible_count*4,"Actual crowd buffer capacity bounded by visible occupancy")
			ck(child.multimesh.custom_aabb.has_volume(),"Actual static sector culling AABB")
			var mesh:=child.multimesh.mesh as ArrayMesh
			for j in mesh.get_surface_count():
				var arr:Array=mesh.surface_get_arrays(j)
				ck(arr[Mesh.ARRAY_BONES]==null and arr[Mesh.ARRAY_WEIGHTS]==null,"No skin channels in actual static crowd mesh")
	ck(actual==30,"Actual total MultiMesh instances")
	var original_targets:=view._targets.duplicate(true)
	world.anchor_lat=1000.0;world.anchor_lon=-500.0
	view.refresh(world,camp,owner,Vector3(-1000,0,500),420.0,false)
	ck(view.v1_metrics().crowd_instances==30 and view.v1_metrics().individual_actors==0,"Origin rebase retains exact R2 count")
	for i in original_targets.size():
		ck(view._targets[i].pos.distance_to(original_targets[i].pos+Vector3(-1000,0,500))<.001,"Actual sector transforms rebase with world anchor")
	world.anchor_lat=0.0;world.anchor_lon=0.0
	view.refresh(world,camp,owner,Vector3.ZERO,420.0,false)
	ck(view.v1_metrics().crowd_instances==30,"Rebase back preserves exact resident count")
	for _sweep in 8:
		view.refresh(world,camp,owner,Vector3(10000,0,10000),500.0,false)
		ck(view.v1_metrics().crowd_instances==0 and view.v1_metrics().crowd_buckets==0,"Far sweep evicts all crowd buckets")
		view.refresh(world,camp,owner,Vector3.ZERO,420.0,false)
		ck(view.v1_metrics().crowd_instances==30 and view.v1_metrics().crowd_triangles==4200 and view.v1_metrics().crowd_meshes<=view.V1_CROWD_CACHE_LIMIT,"Return sweep bounded and restores real R2 geometry")
	view.refresh(world,camp,owner,Vector3(10000,0,10000),500.0,false)
	ck(view.v1_metrics().crowd_instances==0 and view.v1_metrics().individual_actors==0,"Far travel evicts all resident render nodes")
	ck(await _wait_view(view,world,camp,owner,100.0,Vector3.ZERO,30,false),"R2 back to actual R1 residents")
	ck(view.v1_metrics().individual_close==0 and view.v1_metrics().individual_triangles<=30*650,"Strict normal R1 budget")
	view.queue_free()
	await process_frame
	print("V1_SETTLER_VIEW_METRICS near=",near," crowd=",crowd," actual_instances=",actual)

func _run()->void:
	var resolver:=Resolver.new()
	ck(resolver.load_v1_catalog(),"Checked V1 alternate registry: "+resolver.error)
	if not resolver.valid:quit(1);return
	ck(resolver.v1_mode and resolver.rows.size()==26 and resolver.groups.size()==12 and resolver.founders.size()==5,"26 stable human archetypes; six age stages both sexes, five distinct founders")
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Resolver.V1_REGISTRY_PATH))
	for tier in ["R0","R1","R2"]:
		var bad:=raw.duplicate(true);bad.archetypes[0].lods[tier].triangles=Resolver.triangle_limit(tier,true)+1
		ck(not Resolver.new().configure(bad),"Strict V1 cap rejects "+tier)
	var bad:=raw.duplicate(true);bad.archetypes[0].lods.erase("R2")
	ck(not Resolver.new().configure(bad),"Missing V1 R2 is rejected")
	bad=raw.duplicate(true);bad.archetypes[0].lods.R2.animations=["walk"]
	ck(not Resolver.new().configure(bad),"Static R2 cannot attach active motion")
	var rows:Array=[{"entity_id":"close","position_m":Vector3(5,0,0)},{"entity_id":"normal","position_m":Vector3(40,0,0)},{"entity_id":"crowd","position_m":Vector3(290,0,0)},{"entity_id":"far","position_m":Vector3(900,0,0)}]
	var lod:Dictionary=Budget.choose_v1(rows,Vector3.ZERO,0)
	ck(lod.ok and lod.rows[0].tier=="R0" and lod.rows[1].tier=="R1" and lod.rows[2].tier=="R2" and lod.rows[3].tier=="marker","Explicit near/normal/crowd/marker distance policy")
	ck(lod.worst_case_triangles==2200+650+150,"Strict V1 budget reflects actual upper caps")
	var presenter:=Presenter.new()
	for id in resolver.rows:
		var row:Dictionary=resolver.rows[id]
		for tier in ["R0","R1","R2"]:await _validate_actor(presenter,row,tier)
	presenter.clear_cache()
	await _verify_settlers()
	print("V1_CITIZEN_IMPORT_QA checks=",checks," failures=",failures," imported_tiers=",imported_tiers," motion_clips=",motion_clips," sampled_skin_vertices=",posed_vertices)
	quit(1 if failures else 0)
