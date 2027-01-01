extends SceneTree
## Compare original and future imported GLB trees, then exercise existing wind owner off-stage.
const Motion=preload("res://vegetation_motion.gd")
var checks:=0
var failures:=0
var roles:=0
var mesh_count:=0
var wind_surfaces:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",why)
func meshes(n:Node,rows:Dictionary)->void:
	if n is MeshInstance3D:rows[str(n.name)]=n
	for c in n.get_children():meshes(c,rows)
func get_mesh(rows:Dictionary,id:String)->MeshInstance3D:
	for key in [id,id.replace("-","_")]:
		if rows.has(key):return rows[key] as MeshInstance3D
	return null
func same_tex(a:Texture2D,b:Texture2D)->bool:
	if a==null or b==null:return a==b
	var x:=a.get_image();var y:=b.get_image()
	return x!=null and y!=null and x.get_size()==y.get_size() and x.get_format()==y.get_format() and x.get_data()==y.get_data()
func same_mat(a:Material,b:Material)->bool:
	return a is StandardMaterial3D and b is StandardMaterial3D and a.resource_name==b.resource_name and a.albedo_color==b.albedo_color and a.roughness==b.roughness and a.metallic==b.metallic and a.transparency==b.transparency and a.alpha_scissor_threshold==b.alpha_scissor_threshold and a.cull_mode==b.cull_mode and same_tex(a.albedo_texture,b.albedo_texture)
func same_original(a:MeshInstance3D,b:MeshInstance3D,key:String)->void:
	ck(a!=null and b!=null,"Original mesh rests "+key)
	if a==null or b==null:return
	ck(a.skin==null and b.skin==null and a.transform.is_equal_approx(b.transform) and a.mesh.get_aabb()==b.mesh.get_aabb() and a.mesh.get_surface_count()==b.mesh.get_surface_count(),"Original transform/static bounds")
	for i in mini(a.mesh.get_surface_count(),b.mesh.get_surface_count()):
		ck(a.mesh.surface_get_arrays(i)==b.mesh.surface_get_arrays(i),"Original exact vertices/UV/indices "+key)
		ck(same_mat(a.mesh.surface_get_material(i),b.mesh.surface_get_material(i)),"Original exact material and texture "+key)
func check_wind(a:MeshInstance3D,b:MeshInstance3D,row:Dictionary)->void:
	var owner:=Motion.new()
	var x:Mesh=owner.build_mesh(a.mesh,row.binding,"R1")
	var y:Mesh=owner.build_mesh(b.mesh,row.binding,"R2",true)
	ck(x!=a.mesh and y!=b.mesh and x.get_surface_count()==y.get_surface_count(),"Actual future geometric R2 existing wind owner")
	var weather={"wind_m_s":12.5,"wind_bearing_rad":1.25,"season_slot":2,"local_year_day":240}
	owner.update_weather(x,weather,17.0,true);owner.update_weather(y,weather,17.0,true)
	for i in mini(x.get_surface_count(),y.get_surface_count()):
		var ma:=x.surface_get_material(i) as ShaderMaterial;var mb:=y.surface_get_material(i) as ShaderMaterial
		ck(ma!=null and mb!=null,"Actual existing shader applied")
		if ma==null or mb==null:continue
		ck(ma.shader==mb.shader and same_tex(ma.get_shader_parameter("base_texture"),mb.get_shader_parameter("base_texture")),"Exact texture and existing shader")
		for param in ["base_color","roughness_value","metallic_value","vertex_color","cutout","seasonal_canopy","canopy_fraction","autumn_amount","cutoff","flex","response_exponent","flutter","wind_m_s","wind_direction","visual_seconds","moving","autumn_pigment"]:
			ck(ma.get_shader_parameter(param)==mb.get_shader_parameter(param),"Exact original wind/phenology material response "+param)
		ck(is_equal_approx(float(mb.get_shader_parameter("wind_m_s")),12.5) and is_equal_approx(float(mb.get_shader_parameter("visual_seconds")),17.0) and bool(mb.get_shader_parameter("moving")),"Actual weather values updated")
		ck(is_equal_approx(float(mb.get_shader_parameter("plant_bottom")),b.mesh.get_aabb().position.y) and is_equal_approx(float(mb.get_shader_parameter("plant_height")),b.mesh.get_aabb().size.y),"Future actual geometry bounds used in wind")
		wind_surfaces+=1
func check_far(a:MeshInstance3D,b:MeshInstance3D,row:Dictionary)->void:
	ck(a!=null and b!=null,"Exact original R1 and versioned future node")
	if a==null or b==null:return
	ck(a.skin==null and b.skin==null and a.transform.is_equal_approx(b.transform) and a.mesh.get_surface_count()==b.mesh.get_surface_count(),"Static source transform/surface preservation")
	var count:=0;var bad:=0
	for i in b.mesh.get_surface_count():
		ck(same_mat(a.mesh.surface_get_material(i),b.mesh.surface_get_material(i)),"Exact future textured opaque/cutout material")
		var arr:=b.mesh.surface_get_arrays(i);var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX];var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
		var n:=idx.size() if not idx.is_empty() else v.size()
		ck(uv.size()==v.size() and n%3==0 and n>0 and b.mesh.surface_get_primitive_type(i)==Mesh.PRIMITIVE_TRIANGLES,"Actual geometry UV and triangle arrays")
		for point in uv:
			if not point.is_finite():bad+=1
		for j in range(0,n,3):
			var q:int=idx[j] if not idx.is_empty() else j
			var w:int=idx[j+1] if not idx.is_empty() else j+1
			var e:int=idx[j+2] if not idx.is_empty() else j+2
			if q<0 or w<0 or e<0 or q>=v.size() or w>=v.size() or e>=v.size():bad+=1;continue
			if (v[w]-v[q]).cross(v[e]-v[q]).length_squared()<=1e-18:bad+=1
		count+=n/3
	ck(count==int(row.r2_triangles) and count<=mini(200,int(float(row.original_r1_triangles)*.75)) and bad==0,"Actual future count and quality")
	check_wind(a,b,row)
func _initialize()->void:call_deferred("run")
func run()->void:
	var receipt:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://receipt.json"))
	if not receipt is Dictionary or receipt.get("task_id") not in ["AG-FLORA-TREE-FUTURE-R2-VERIFIED","AG-A08-CANOPY-COHORT2-VERIFIED"]:quit(1);return
	for pack in receipt.packs:
		var a:=load("res://source/"+str(pack.output_filename)) as PackedScene
		var b:=load("res://future/"+str(pack.output_filename)) as PackedScene
		ck(a!=null and b!=null,"Actual GLB import")
		if a==null or b==null:continue
		var aa:=a.instantiate();var bb:=b.instantiate();root.add_child(aa);root.add_child(bb)
		var base:Dictionary={};var future:Dictionary={};meshes(aa,base);meshes(bb,future)
		ck(base.size()==int(pack.original_meshes) and future.size()==base.size()+pack.roles.size(),"All original + only future sibling nodes")
		for key in base:
			same_original(base[key],get_mesh(future,key),key);mesh_count+=1
		for row in pack.roles:
			check_far(get_mesh(base,str(row.id)+"_R1"),get_mesh(future,row.target),row);roles+=1
		aa.free();bb.free()
	ck(roles==int(receipt.verified_count) and wind_surfaces==roles*2,"Every accepted role and both authored materials checked")
	print("AG_TREE_FUTURE_GODOT_IMPORT checks=",checks," failures=",failures," roles=",roles," original_meshes=",mesh_count," wind_surfaces=",wind_surfaces)
	quit(0 if failures==0 else 1)
