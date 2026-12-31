extends SceneTree
## Actual scratch Godot import of exact source, approved V1 and future cohort
## packs. No gameplay activation or project-wide asset loading.
var checks:=0
var failures:=0
var checked_original_roles:=0
var checked_approved_roles:=0
var checked_r2_roles:=0

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",why)

func collect(node:Node,rows:Dictionary,stats:Dictionary)->void:
	if node is MeshInstance3D:
		var key:=str(node.name)
		check(not rows.has(key),"Unique imported mesh node "+key)
		rows[key]=node
	elif node is Skeleton3D:stats.skins+=1
	elif node is AnimationPlayer:stats.animations+=1
	for child in node.get_children():collect(child,rows,stats)

func scene_data(path:String)->Dictionary:
	var packed:=load(path) as PackedScene
	check(packed!=null,"Actual imported scene "+path)
	if packed==null:return {}
	var instance:=packed.instantiate()
	root.add_child(instance)
	var rows:Dictionary={}
	var stats:Dictionary={"skins":0,"animations":0}
	collect(instance,rows,stats)
	check(stats.skins==0 and stats.animations==0,"Static vehicle pack retains no skeleton or animation "+path)
	return {"instance":instance,"meshes":rows}

func find_mesh(rows:Dictionary,n:String)->MeshInstance3D:
	for key in [n,n.replace("-","_")]:
		if rows.has(key):return rows[key] as MeshInstance3D
	return null

func equal_import(a:MeshInstance3D,b:MeshInstance3D,name:String)->bool:
	check(a!=null and b!=null,"Original/approved role exists "+name)
	if a==null or b==null:return false
	check(a.transform==b.transform and a.skin==null and b.skin==null,"Untouched transform/rig "+name)
	check(a.mesh.get_surface_count()==b.mesh.get_surface_count() and a.mesh.get_aabb()==b.mesh.get_aabb(),"Unchanged mesh surface/bounds "+name)
	if a.mesh.get_surface_count()!=b.mesh.get_surface_count():return false
	for s in a.mesh.get_surface_count():
		check(a.mesh.surface_get_primitive_type(s)==b.mesh.surface_get_primitive_type(s) and a.mesh.surface_get_arrays(s)==b.mesh.surface_get_arrays(s),"Exactly equal Godot vertex/index/UV arrays "+name)
		var ma:=a.mesh.surface_get_material(s)
		var mb:=b.mesh.surface_get_material(s)
		check(ma!=null and mb!=null and ma.resource_name==mb.resource_name and ma.get_class()==mb.get_class(),"Same imported material assignment "+name)
	return true

func check_far(mesh:MeshInstance3D,r1:MeshInstance3D,spec:Dictionary)->void:
	check(mesh!=null and r1!=null,"Actual R2 and R1 nodes "+str(spec.id))
	if mesh==null or r1==null:return
	check(mesh.transform==r1.transform and mesh.skin==null,"R2 pivot and static binding "+str(spec.id))
	check(mesh.mesh.get_surface_count()==r1.mesh.get_surface_count(),"R2 retained source material surfaces "+str(spec.id))
	var triangles:=0;var degenerate:=0;var uv_bad:=0
	for s in mesh.mesh.get_surface_count():
		var data:=mesh.mesh.surface_get_arrays(s)
		var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		var uv:Variant=data[Mesh.ARRAY_TEX_UV]
		check(mesh.mesh.surface_get_primitive_type(s)==Mesh.PRIMITIVE_TRIANGLES,"R2 triangle primitive")
		var count:=indices.size() if not indices.is_empty() else vertices.size()
		check(count%3==0 and count>0,"R2 actual triangle index count")
		triangles+=count/3
		if uv==null or uv.size()!=vertices.size():uv_bad+=1
		else:
			for value in uv:
				if not value.is_finite():uv_bad+=1
		for i in range(0,count,3):
			var a:int=indices[i] if not indices.is_empty() else i
			var b:int=indices[i+1] if not indices.is_empty() else i+1
			var c:int=indices[i+2] if not indices.is_empty() else i+2
			if a<0 or b<0 or c<0 or a>=vertices.size() or b>=vertices.size() or c>=vertices.size() or a==b or b==c or a==c:degenerate+=1;continue
			if (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).length_squared()<=1e-18:degenerate+=1
	check(triangles==int(spec.r2_triangles) and triangles<=200 and degenerate==0 and uv_bad==0,"Exact R2 imported triangles, UV and nondegenerate geometry "+str(spec.id))
	var drift:=absf(mesh.mesh.get_aabb().position.y-r1.mesh.get_aabb().position.y)
	check(absf(drift-float(spec.ground_contact_drift_m))<=.001,"R2 verified bottom/pivot alignment "+str(spec.id))
	checked_r2_roles+=1

func _initialize()->void:call_deferred("run")

func run()->void:
	var receipt:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://vehicle_case.json"))
	if not receipt is Dictionary:printerr("Missing receipt");quit(1);return
	for pack in receipt.packs:
		var filename:String=pack.future_output_filename
		var source:=scene_data("res://source/"+filename)
		var approved:=scene_data("res://approved/"+filename)
		var future:=scene_data("res://future/"+filename)
		if source.is_empty() or approved.is_empty() or future.is_empty():quit(1);return
		check(source.meshes.size()==50 and future.meshes.size()==60,"Exact 50 original + 10 R2 mesh nodes "+filename)
		for spec in pack.models:
			var id:String=spec.id
			for suffix in ["_R0","_R1","_used","_damaged","_maintenance"]:
				if equal_import(find_mesh(source.meshes,id+suffix),find_mesh(future.meshes,id+suffix),id+suffix):checked_original_roles+=1
			if spec.disposition=="approved_v1_r2_reused":
				if equal_import(find_mesh(approved.meshes,id+"_R2"),find_mesh(future.meshes,id+"_R2"),id+"_R2 approved"):checked_approved_roles+=1
			check_far(find_mesh(future.meshes,id+"_R2"),find_mesh(future.meshes,id+"_R1"),spec)
		source.instance.free();approved.instance.free();future.instance.free()
	var cohort:=3 if receipt.get("task_id")=="AG-A09-COHORT3-VERIFIED" else 2
	check(receipt.get("task_id") in ["AG-A09-COHORT2-VERIFIED","AG-A09-COHORT3-VERIFIED"] and checked_original_roles==150 and checked_approved_roles==(4 if cohort==2 else 5) and checked_r2_roles==30,"Exact imported cohort coverage")
	print("AG_A09_COHORT",cohort,"_GODOT_IMPORT checks=",checks," failures=",failures," unchanged_original_roles=",checked_original_roles," reused_approved_roles=",checked_approved_roles," r2_roles=",checked_r2_roles)
	quit(0 if failures==0 else 1)
