extends SceneTree
## Exact isolated import: all 147 original static color geometry nodes and distinct new mobile tiers.
var checks:=0
var failures:=0
var originals:=0
var mobile:=0

func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",reason)

func collect(node:Node,rows:Dictionary)->void:
	if node is MeshInstance3D:
		var id:=str(node.name)
		check(not rows.has(id),"Unique imported mesh "+id)
		rows[id]=node
	elif node is Skeleton3D or node is AnimationPlayer:check(false,"No rig or animation in static pack")
	for child in node.get_children():collect(child,rows)

func scene_data(path:String)->Dictionary:
	var packed:=load(path) as PackedScene
	check(packed!=null,"Exact imported scene "+path)
	if packed==null:return {}
	var instance:=packed.instantiate()
	root.add_child(instance)
	var rows:Dictionary={}
	collect(instance,rows)
	return {"instance":instance,"meshes":rows}

func find_mesh(rows:Dictionary,n:String)->MeshInstance3D:
	for key in [n,n.replace("-","_")]:
		if rows.has(key):return rows[key] as MeshInstance3D
	return null

func no_uv(data:Array)->bool:
	var uv:Variant=data[Mesh.ARRAY_TEX_UV]
	return uv==null or uv.size()==0

func equal_source(a:MeshInstance3D,b:MeshInstance3D,name:String)->void:
	check(a!=null and b!=null,"Original role "+name)
	if a==null or b==null:return
	check(a.transform==b.transform and a.skin==null and b.skin==null,"Original transform "+name)
	check(a.mesh.get_surface_count()==b.mesh.get_surface_count() and a.mesh.get_aabb()==b.mesh.get_aabb(),"Original mesh/bounds "+name)
	if a.mesh.get_surface_count()!=b.mesh.get_surface_count():return
	for s in a.mesh.get_surface_count():
		check(a.mesh.surface_get_primitive_type(s)==b.mesh.surface_get_primitive_type(s) and a.mesh.surface_get_arrays(s)==b.mesh.surface_get_arrays(s),"Exactly unchanged vertex/index/normal/color arrays "+name)
		var ma:=a.mesh.surface_get_material(s);var mb:=b.mesh.surface_get_material(s)
		check(ma!=null and mb!=null and ma.resource_name==mb.resource_name and ma.get_class()==mb.get_class(),"Same authored material "+name)
		check(no_uv(a.mesh.surface_get_arrays(s)) and no_uv(b.mesh.surface_get_arrays(s)),"Original lacks UV; not fabricated "+name)
	originals+=1

func check_mobile(a:MeshInstance3D,b:MeshInstance3D,model:Dictionary)->void:
	check(a!=null and b!=null,"Versioned actual mobile node "+str(model.id))
	if a==null or b==null:return
	check(a.transform==b.transform and b.skin==null,"Mobile transform matches authored R2")
	check(a.mesh.get_surface_count()==b.mesh.get_surface_count(),"Mobile material surface coverage")
	var total:=0;var bad:=0;var colors_bad:=0
	for s in b.mesh.get_surface_count():
		var arrays:=b.mesh.surface_get_arrays(s)
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var cols:Variant=arrays[Mesh.ARRAY_COLOR]
		check(b.mesh.surface_get_primitive_type(s)==Mesh.PRIMITIVE_TRIANGLES and no_uv(arrays),"Mobile triangles/no fabricated UV")
		var ma:=a.mesh.surface_get_material(s);var mb:=b.mesh.surface_get_material(s)
		check(ma!=null and mb!=null and ma.resource_name==mb.resource_name and ma.get_class()==mb.get_class(),"Mobile uses same original material")
		if cols==null or cols.size()!=verts.size():colors_bad+=1
		else:
			for c in cols:
				if not is_finite(c.r) or not is_finite(c.g) or not is_finite(c.b) or not is_finite(c.a) or absf(c.a-1.0)>.001:colors_bad+=1
		var n:=indices.size() if not indices.is_empty() else verts.size()
		check(n>0 and n%3==0,"Valid mobile triangle count")
		total+=n/3
		for i in range(0,n,3):
			var x:int=indices[i] if not indices.is_empty() else i
			var y:int=indices[i+1] if not indices.is_empty() else i+1
			var z:int=indices[i+2] if not indices.is_empty() else i+2
			if x<0 or y<0 or z<0 or x>=verts.size() or y>=verts.size() or z>=verts.size() or x==y or y==z or x==z:bad+=1;continue
			if (verts[y]-verts[x]).cross(verts[z]-verts[x]).length_squared()<=1e-18:bad+=1
	check(total==int(model.mobile_triangles) and total<=200 and bad==0 and colors_bad==0,"Exact mobile count and finite opaque colors")
	check(absf(absf(b.mesh.get_aabb().position.y-a.mesh.get_aabb().position.y)-float(model.ground_contact_drift_m))<=.001,"Measured actual imported ground difference")
	mobile+=1

func _initialize()->void:call_deferred("run")

func run()->void:
	var receipt:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://vehicle_case.json"))
	if not receipt is Dictionary:quit(1);return
	check(receipt.task_id=="AG-A09-COHORT4-AUTHORED-R2-MOBILE-VERIFIED" and receipt.future_only==true,"Exact future-only receipt")
	for pack in receipt.packs:
		var file:String=pack.future_output_filename
		var source:=scene_data("res://source/"+file);var future:=scene_data("res://future/"+file)
		if source.is_empty() or future.is_empty():quit(1);return
		check(source.meshes.size()==pack.original_node_names.size() and future.meshes.size()==pack.original_node_names.size()+pack.models.size(),"Every original and only listed mobile nodes imported")
		for name in pack.original_node_names:equal_source(find_mesh(source.meshes,name),find_mesh(future.meshes,name),name)
		for m in pack.models:check_mobile(find_mesh(future.meshes,m.source_node),find_mesh(future.meshes,m.target_node),m)
		for id in pack.blocked_roles:check(find_mesh(future.meshes,str(id)+"_R2_mobile_v1")==null,"Blocked mobile not exported")
		source.instance.free();future.instance.free()
	check(originals==147 and mobile==int(receipt.models_verified) and mobile+int(receipt.blocked)==35,"Exact cohort4 import coverage")
	print("AG_A09_COHORT4_GODOT_IMPORT checks=",checks," failures=",failures," unchanged_original_roles=",originals," mobile_roles=",mobile)
	quit(0 if failures==0 else 1)
