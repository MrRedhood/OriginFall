extends SceneTree
const Preview=preload("res://planet_preview.gd")
const V=preload("res://game/scripts/virtual_world.gd")
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const Motion=preload("res://vegetation_motion.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize()->void:call_deferred("run")
func mesh_triangles(mesh:Mesh)->int:
	var total:=0
	for i in mesh.get_surface_count():
		var n:int=mesh.surface_get_array_index_len(i)
		total+=(n if n>0 else mesh.surface_get_array_len(i))/3
	return total
func counts(scene)->Dictionary:
	var actual:={"ground_triangles":0,"skirt_triangles":0,"visible_skirts":0,"surface_draw_candidates":0}
	for holder in scene.chunks.values():
		for item in holder.get_children():
			if not item is MeshInstance3D or not item.visible:continue
			actual.surface_draw_candidates+=item.mesh.get_surface_count()
			if item.name=="VirtualTerrainSkirt":actual.visible_skirts+=1;actual.skirt_triangles+=mesh_triangles(item.mesh)
			elif item.name=="TerrainSurface":actual.ground_triangles+=mesh_triangles(item.mesh)
	return actual
func mesh_named(node:Node,name:String)->Mesh:
	if node is MeshInstance3D and str(node.name)==name:return node.mesh
	for child in node.get_children():
		var found:=mesh_named(child,name)
		if found!=null:return found
	return null
func first_mat(mesh:Mesh)->ShaderMaterial:
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i) is ShaderMaterial:return mesh.surface_get_material(i)
	return null
func percentile(samples:Array,p:float)->int:
	samples.sort()
	return int(samples[mini(samples.size()-1,floori(samples.size()*p))])
func run()->void:
	# Use the actual world terrain sampler, baked fine meshes and actual preview
	# skirt owner, no fake geometry/stock. No _ready/startup or asset loading
	# needed to test these pure presentation changes.
	var scene=Preview.new()
	var w=V.new()
	ck(w.configure_virtual(20261230),"real world seed")
	scene.world=w
	var center:=w.from_global_meters(750000.0,1000000.0)
	w.set_anchor(center[0],center[1])
	scene.target=Vector3.ZERO;scene.zoom=38.0
	var data:Dictionary={}
	for z in range(-2,3):
		for x in range(-2,3):
			var c:=Vector2i(x,z)
			var d:Dictionary=w.prepare_chunk_data(c,180,false,false)
			data[c]=d
			var holder:=Node3D.new();holder.position=Vector3(c.x*128.0,0.0,c.y*128.0);root.add_child(holder)
			scene.chunks[c]=holder
			var mesh:=MeshInstance3D.new();mesh.name="TerrainSurface";mesh.mesh=w.mesh_from_prepared(d,false);holder.add_child(mesh)
			scene._make_virtual_skirts(holder,d)
	# The shared full-resolution ground edge is identical including height,
	# so four-way enclosed walls cannot be seen as a missing fine/coarse seam.
	for c:Vector2i in data:
		for direction in [Vector2i.RIGHT,Vector2i.DOWN]:
			if not data.has(c+direction):continue
			var a:PackedVector3Array=data[c].ground_vertices
			var b:PackedVector3Array=data[c+direction].ground_vertices
			for i in 17:
				var p:=a[i*17+16] if direction==Vector2i.RIGHT else a[16*17+i]
				var q:=b[i*17] if direction==Vector2i.RIGHT else b[i]
				q+=Vector3(direction.x*128.0,0.0,direction.y*128.0)
				ck(p==q,"exact shared real fine terrain vertex")
	var before:=counts(scene)
	scene.graphics_preferences={"profile":"low","schema":1,"fps_cap":60}
	var micros:Array=[]
	for i in 300:
		var start:=Time.get_ticks_usec();scene._refresh_virtual_skirt_visibility();micros.append(Time.get_ticks_usec()-start)
	var after:=counts(scene)
	ck(before.ground_triangles==12800 and after.ground_triangles==before.ground_triangles,"same real fine terrain geometry")
	ck(before.skirt_triangles==3200 and after.skirt_triangles==2048 and before.visible_skirts==25 and after.visible_skirts==16,"9 redundant internal skirts absent only Performance")
	ck(before.surface_draw_candidates==50 and after.surface_draw_candidates==41,"real single-surface render candidate count, not GPU submissions")
	for c:Vector2i in scene.chunks:
		ck(scene.chunks[c].get_node("VirtualTerrainSkirt").visible==(maxi(absi(c.x),absi(c.y))==2),"all exposed perimeter skirts kept")
	# Neighbor eviction must reveal all four fine/coarse transitions.
	var removed:Node3D=scene.chunks[Vector2i.ZERO];scene.chunks.erase(Vector2i.ZERO);removed.hide()
	scene._refresh_virtual_skirt_visibility()
	for c in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:ck(scene.chunks[c].get_node("VirtualTerrainSkirt").visible,"newly exposed seam immediately protected")
	ck(counts(scene).visible_skirts==20,"four newly exposed walls after one eviction")
	scene.chunks[Vector2i.ZERO]=removed;removed.show();scene._refresh_virtual_skirt_visibility()
	ck(counts(scene)==after,"exact original view restored upon real holder return")
	scene.graphics_preferences.profile="balanced";scene._refresh_virtual_skirt_visibility();ck(counts(scene)==before,"Balanced leaves original presentation")
	scene.graphics_preferences.profile="high";scene._refresh_virtual_skirt_visibility();ck(counts(scene)==before,"Detail leaves original presentation")
	for holder in scene.chunks.values():holder.free()
	scene.chunks.clear()
	# Test a physical positive boundary for all three virtual contracts; exact
	# edge geometry must be retained even when the neighboring world ends.
	for side in [C.LEGACY_SIDE_M,C.SIDE_M,C.PLAY_SIDE_M]:
		var edge_world:=V.new();ck(edge_world.configure_virtual(20261230,side),"exact world contract configuration")
		var edge:=edge_world.from_global_meters(side-20.0,side-20.0);edge_world.set_anchor(edge[0],edge[1]);scene.world=edge_world
		var d:=edge_world.prepare_chunk_data(Vector2i.ZERO,180,false,false)
		ck(d.partial_edge and d.edge_cols==(8 if side==C.LEGACY_SIDE_M else 4 if side==C.PLAY_SIDE_M else 12),"exact positive world clipped width")
		var holder:=Node3D.new();root.add_child(holder);scene.chunks[Vector2i.ZERO]=holder;scene._make_virtual_skirts(holder,d)
		scene.graphics_preferences.profile="low";scene._refresh_virtual_skirt_visibility()
		ck(holder.get_node("VirtualTerrainSkirt").visible,"partial world boundary retains skirt")
		holder.free();scene.chunks.clear()
	# Exact plant art and shader resource; compare old clock-write path vs the
	# new static observation on same weather and material identities.
	var pack:=load("res://natural_assets/Wild_Fruits_Flora_001.glb") as PackedScene
	ck(pack!=null,"actual imported original apple pack")
	if pack==null:scene.free();quit(1);return
	var plant:=pack.instantiate()
	var raw:=mesh_named(plant,"PLT-000001_R1")
	# Godot imports sanitize the hyphen on some engine builds.
	if raw==null:raw=mesh_named(plant,"PLT_000001_R1")
	ck(raw!=null,"actual original R1 apple art")
	if raw==null:plant.free();scene.free();quit(1);return
	var binding:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))["PLT-000001"]
	var motion:=Motion.new()
	var meshes:Array[Mesh]=[]
	var surface_count:=0
	var summer:={"wind_m_s":18.0,"wind_bearing_rad":1.2,"season_slot":1,"local_year_day":150}
	var winter:={"wind_m_s":7.0,"wind_bearing_rad":-2.3,"season_slot":3,"local_year_day":335}
	for i in 64:
		var m:=motion.build_mesh(raw,binding);meshes.append(m);surface_count+=m.get_surface_count()
	motion.update_active_weather(summer,1.0,false,true)
	var actual:=first_mat(meshes[0])
	ck(actual!=null and not bool(actual.get_shader_parameter("moving")),"actual low static shader")
	var active_times:Array=[];var frozen_times:Array=[]
	# Alternate batches to avoid scheduler/thermal bias. Both use exact
	# same 64 authored material clones and no game writes.
	for batch in 8:
		for frozen in [false,true] if batch%2==0 else [true,false]:
			for i in 100:
				var start:=Time.get_ticks_usec();motion.update_active_weather(summer,2.0+float(i)*.03,false,frozen)
				(frozen_times if frozen else active_times).append(Time.get_ticks_usec()-start)
	motion.update_active_weather(summer,7.0,false,false)
	motion.update_active_weather(summer,8.0,false,true)
	ck(float(actual.get_shader_parameter("visual_seconds"))==7.0,"static path suppresses only unobservable clock")
	motion.update_active_weather(winter,9.0,false,true)
	for mesh in meshes:
		for i in mesh.get_surface_count():
			var mat=mesh.surface_get_material(i)
			if mat is ShaderMaterial:
				ck(not bool(mat.get_shader_parameter("moving")) and float(mat.get_shader_parameter("wind_m_s"))==7.0,"actual changed weather retained")
				if mat.get_shader_parameter("seasonal_canopy"):ck(float(mat.get_shader_parameter("canopy_fraction"))==0.0,"actual winter leaves still drop")
	var made:=motion.build_mesh(raw,binding);motion.update_active_weather(winter,9.5,false,true)
	ck(not bool(first_mat(made).get_shader_parameter("moving")),"newly loaded actual geometry also static")
	motion.update_active_weather(summer,10.0,true)
	for mesh in meshes+[made]:
		for i in mesh.get_surface_count():
			var mat=mesh.surface_get_material(i)
			if mat is ShaderMaterial:
				ck(bool(mat.get_shader_parameter("moving")) and float(mat.get_shader_parameter("visual_seconds"))==10.0,"Balanced restores current animated clock")
				if mat.get_shader_parameter("seasonal_canopy"):ck(float(mat.get_shader_parameter("canopy_fraction"))==1.0,"summer canopy restored")
	ck(motion._active_motion_meshes.size()==65 and motion._weather_dirty.is_empty(),"bounded weak registry unchanged")
	print("PERFORMANCE_TERRAIN_QA checks=",checks," failures=",failures," seed=20261230 zoom=38 before=",JSON.stringify(before)," after=",JSON.stringify(after)," skirt_p50_us=",percentile(micros,.5)," wind_surfaces=",surface_count," old_clock_p50_us=",percentile(active_times,.5)," old_clock_p95_us=",percentile(active_times,.95)," static_p50_us=",percentile(frozen_times,.5)," static_p95_us=",percentile(frozen_times,.95))
	plant.free();scene.free();quit(int(failures>0))
