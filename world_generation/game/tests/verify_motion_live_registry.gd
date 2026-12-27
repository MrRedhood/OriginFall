extends SceneTree
const Motion=preload("res://vegetation_motion.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("_run")
func _mesh(node)->Mesh:
	if node is MeshInstance3D and str(node.name).replace("_","-").contains("PLT-000001") and str(node.name).ends_with("R1"):return node.mesh
	for child in node.get_children():
		var found=_mesh(child)
		if found!=null:return found
	return null
func _shader(mesh:Mesh)->ShaderMaterial:
	for i in mesh.get_surface_count():
		var mat=mesh.surface_get_material(i)
		if mat is ShaderMaterial:return mat
	return null
func _run()->void:
	var pack=ResourceLoader.load("res://natural_assets/Wild_Fruits_Flora_001.glb") as PackedScene
	ck(pack!=null,"real checked apple pack")
	var model=pack.instantiate()
	var source:=_mesh(model);model.free()
	ck(source!=null and source.get_surface_count()>0,"actual registered apple R1 mesh")
	if source==null:quit(1);return
	var binding=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))["PLT-000001"]
	var motion:=Motion.new()
	var cache:Array[Mesh]=[]
	var first=motion.build_mesh(source,binding)
	ck(_shader(first)!=null,"motion shader on actual GLB")
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=first;mm.instance_count=1;mm.set_instance_transform(0,Transform3D.IDENTITY)
	var visible:=MultiMeshInstance3D.new();visible.multimesh=mm;root.add_child(visible)
	var weak_first=weakref(first)
	cache.append(first)
	for i in range(1,71):
		var mesh=motion.build_mesh(source,binding)
		if cache.size()>=64:cache.pop_front()
		cache.append(mesh)
	ck(first not in cache,"actual visible live mesh evicted from bounded 64-entry cache")
	motion.update_active_weather({"wind_m_s":17.0,"wind_bearing_rad":1.2},10.0)
	ck(float(_shader(first).get_shader_parameter("visual_seconds"))==10.0 and float(_shader(first).get_shader_parameter("wind_m_s"))==17.0,"evicted visible actual mesh weather continues")
	ck(_shader(first).get_shader_parameter("wind_direction").is_equal_approx(Vector2(sin(1.2),-cos(1.2))),"same shader direction")
	ck(float(_shader(cache[0]).get_shader_parameter("visual_seconds"))==10.0 and float(_shader(cache[-1]).get_shader_parameter("visual_seconds"))==10.0,"all live cached meshes updated")
	ck(motion._active_motion_meshes.size()==65,"weak registry 64 cached plus one visible evicted, six released stale pruned")
	motion.update_active_weather({"wind_m_s":17.0},11.0,false)
	ck(not bool(_shader(first).get_shader_parameter("moving")),"evicted live mesh honors disabled option")
	visible.free();mm=null;first=null;cache.clear();await process_frame
	motion.update_active_weather({},12.0)
	ck(weak_first.get_ref()==null and motion._active_motion_meshes.is_empty(),"released geometry not retained")
	print("MOTION_LIVE_REGISTRY_TESTS ",checks-failures,"/",checks," actual_R1_surfaces=",source.get_surface_count()," retained_after_release=",motion._active_motion_meshes.size())
	quit(1 if failures else 0)
