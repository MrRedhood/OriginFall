extends "res://game/tests/verify_v3_terrain_shore_visual.gd"
## Sparse render geometry verification separate from source-water QA.
var source_triangles:=0
var display_triangles:=0
var edge_patches:=0
var patch_vertices:=0
var crossings:=0
func _same_original(a:Dictionary,b:Dictionary)->bool:
	for key in ["ground_vertices","ground_colors","ground_conditions","ground_indices","water_vertices","water_colors","water_conditions","natural"]:
		if a[key]!=b[key]:return false
	return true
func _valid_display(w,data:Dictionary)->Mesh:
	var original:Mesh=w.mesh_from_prepared(data,true)
	var display:Mesh=w.water_visual_mesh(data)
	var positions:PackedVector3Array=data.water_vertices
	var colors:PackedColorArray=data.water_colors
	var conditions:PackedVector2Array=data.water_conditions
	source_triangles+=positions.size()/3
	var patches:Array=data.get("water_render_patches",[])
	if patches.is_empty():
		ck(original.get_surface_count()==display.get_surface_count() and (display.get_surface_count()==0 or original.surface_get_arrays(0)==display.surface_get_arrays(0)),"Unchanged non-boundary original mesh")
		display_triangles+=positions.size()/3
		return display
	var expected_vertices:=PackedVector3Array()
	var expected_colors:=PackedColorArray()
	var expected_conditions:=PackedVector2Array()
	var cursor:=0
	for p in patches:
		var start:int=p.source_offset;var skip:int=p.source_count
		var n:int=p.vertices.size();edge_patches+=1;patch_vertices+=n
		ck(start>=cursor and start+skip<=positions.size() and skip in [0,6] and n in [3,6,9,12,15,18,21,24] and n==p.colors.size() and n==p.conditions.size(),"Bounded exact sparse replacement, monotonic source offset")
		for i in range(cursor,start):
			expected_vertices.append(positions[i]);expected_colors.append(colors[i]);expected_conditions.append(conditions[i])
		var in_cell:=true
		for i in n:
			var v:Vector3=p.vertices[i];var uv:Vector2=p.conditions[i]
			in_cell=in_cell and v.x>=p.min.x-.0001 and v.x<=p.max.x+.0001 and v.z>=p.min.y-.0001 and v.z<=p.max.y+.0001 and is_finite(v.y) and uv.x>=0.0 and uv.x<=1.0 and uv.y in [.5,1.0]
			if uv.y==.5:crossings+=1
			expected_vertices.append(v);expected_colors.append(p.colors[i]);expected_conditions.append(uv)
		ck(in_cell,"All replacement points lie inside the exact sampled cell; only actual wet or crossing points")
		cursor=start+skip
	for i in range(cursor,positions.size()):
		expected_vertices.append(positions[i]);expected_colors.append(colors[i]);expected_conditions.append(conditions[i])
	ck(display.get_surface_count()==1,"One display mesh surface, not an extra render pass")
	var actual:=display.surface_get_arrays(0)
	var exact:bool=actual[Mesh.ARRAY_VERTEX].size()==expected_vertices.size() and actual[Mesh.ARRAY_TEX_UV2].size()==expected_vertices.size()
	if exact:
		for i in expected_vertices.size():
			exact=exact and actual[Mesh.ARRAY_VERTEX][i].is_equal_approx(expected_vertices[i]) and actual[Mesh.ARRAY_COLOR][i].is_equal_approx(expected_colors[i]) and actual[Mesh.ARRAY_TEX_UV2][i].distance_to(expected_conditions[i])<.0001
	ck(exact,"Final display mesh substitutes only declared patches; every retained source vertex unchanged")
	display_triangles+=expected_vertices.size()/3
	return display
func _seam(mesh:Mesh,c:Vector2i,axis:int,boundary:float)->Dictionary:
	var result:Dictionary={}
	if mesh.get_surface_count()==0:return result
	for v:Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var p:=v+Vector3(c.x*128,0,c.y*128)
		var coordinate:float=p.x if axis==0 else p.z
		if absf(coordinate-boundary)<.001:
			var other:float=p.z if axis==0 else p.x
			result["%d:%d"%[roundi(other*1000),roundi(p.y*1000)]]=true
	return result
func _compare(w,locations:Array,all_data:Array)->void:
	var path:String=OS.get_environment("ORIGINFALL_SHORELINE_VISUAL_OUT")
	if path.is_empty():return
	ck(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility","Real Compatibility display comparison")
	if DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(path)
	root.size=Vector2i(640,320)
	var holder:=Node3D.new();root.add_child(holder)
	var light:=DirectionalLight3D.new();holder.add_child(light)
	var env:=WorldEnvironment.new();env.environment=Environment.new();holder.add_child(env)
	var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=90;camera.near=.1;camera.far=1000;holder.add_child(camera);camera.current=true
	var land:Array[MeshInstance3D]=[];var water:Array[Dictionary]=[]
	for data in all_data:
		var pos:=Vector3(data.chunk.x*w.CHUNK_M,0,data.chunk.y*w.CHUNK_M)
		var ground:=MeshInstance3D.new();ground.mesh=w.mesh_from_prepared(data,false);ground.position=pos;holder.add_child(ground);land.append(ground)
		var before:Mesh=w.mesh_from_prepared(data,true);var after:Mesh=w.water_visual_mesh(data)
		if before.get_surface_count()>0 or after.get_surface_count()>0:
			var obj:=MeshInstance3D.new();obj.mesh=before;obj.position=pos;holder.add_child(obj)
			water.append({"node":obj,"before":before,"after":after})
	var p:Array=locations[0];var sample:Dictionary=w.sample(p[0],p[1],180)
	var noon:=posmod(roundi(-p[1]/TAU*Solar.DAY_TICKS),Solar.DAY_TICKS)
	var sky:=Solar.state(p[0],p[1],noon,sample.climate)
	ck(sky.sun_energy>.5,"Bright real local daytime")
	light.look_at_from_position(sky.direction*500.0,Vector3.ZERO,Vector3.FORWARD if absf(sky.direction.y)>.99 else Vector3.UP)
	light.light_energy=sky.sun_energy;light.light_color=sky.sun_color
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=sky.sky;env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=sky.ambient_color;env.environment.ambient_light_energy=sky.ambient_energy
	var xy:Array=w.local_xy(p[0],p[1]);var focus:=Vector3(xy[0],sample.water_height,xy[1])
	camera.look_at_from_position(focus+Vector3(30,90,65),focus)
	var results:Dictionary={}
	for quality in ["low","balanced"]:
		root.scaling_3d_scale=.70 if quality=="low" else 1.0
		var ground_mat:=_material(Terrain.Surface,w,quality);var water_mat:=_water(Water,sky,quality)
		for node in land:node.material_override=ground_mat
		for row in water:row.node.material_override=water_mat;row.node.mesh=row.before
		var before:=await _capture(path+"/shoreline_"+quality+"_before.png")
		for row in water:row.node.mesh=row.after
		var after:=await _capture(path+"/shoreline_"+quality+"_after.png")
		var m:=_pixels(before,after);results[quality]=m
		ck(m.changed_fraction>.005 and m.mean_rgb_delta<.15,"Visible local shoreline change on same fixed source scene")
	print("V3_SHORELINE_RENDER ",JSON.stringify(results))
	holder.queue_free();await process_frame
func run()->void:
	var w:=World.new()
	if not w.configure_virtual(20261227,500000,0,15):quit(1);return
	var locations:=_site(w);ck(not locations.is_empty(),"Real V3 seed river and bank")
	if locations.is_empty():quit(1);return
	var point:Array=locations[0]
	var samples:=_sample_identity(w,point);var atlas:=w.atlas_hash();var environment:=w.environment_hash()
	w.set_anchor(point[0],point[1])
	var mesh_by_cell:Dictionary={};var all_data:Array=[]
	for z in [-1,0,1]:
		for x in [-1,0,1]:
			var c:=Vector2i(x,z);var data:Dictionary=w.prepare_chunk_data(c,180,true,false)
			var same:Dictionary=w.prepare_chunk_data(c,180,true,false)
			ck(_same_original(data,same),"Every canonical prepared ground/source-water array remains deterministic")
			_expected_water(w,c,data)
			mesh_by_cell[c]=_valid_display(w,data);all_data.append(data)
	var shared_nonempty:=0
	for c in mesh_by_cell:
		for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
			var next:Vector2i=c+dir
			if not mesh_by_cell.has(next):continue
			var axis:=0 if dir.x!=0 else 1
			var boundary:=float(next.x if axis==0 else next.y)*128.0
			var a:=_seam(mesh_by_cell[c],c,axis,boundary)
			var b:=_seam(mesh_by_cell[next],next,axis,boundary)
			if not a.is_empty() or not b.is_empty():
				shared_nonempty+=1
				ck(a==b,"Exact deterministic render shoreline seam between adjacent chunks "+str(c)+"/"+str(next))
	ck(shared_nonempty>0 and edge_patches>0 and crossings>0,"Actual mixed render-edge cells and shared wet/dry seams exercised")
	ck(_sample_identity(w,point)==samples and w.atlas_hash()==atlas and w.environment_hash()==environment,"No world/collision/resource sample or authoritative identity changed")
	# Final partial playable boundary keeps its original exact mesh.
	var edge:Array=w.from_global_meters(499984,260000)
	w.set_anchor(edge[0],edge[1]);var data:=w.prepare_chunk_data(Vector2i.ZERO,180,true,false)
	var before:=w.mesh_from_prepared(data,true);var after:=w.water_visual_mesh(data)
	ck(data.get("partial_edge",false) and not data.has("water_render_patches") and before.get_surface_count()==after.get_surface_count() and (before.get_surface_count()==0 or before.surface_get_arrays(0)==after.surface_get_arrays(0)),"No visual shoreline adjustment at final partial map edge")
	w.set_anchor(point[0],point[1])
	await _compare(w,locations,all_data)
	print("V3_SHORELINE_TESSELLATION_QA checks=",checks," failures=",failures," original_triangles=",source_triangles," render_triangles=",display_triangles," sparse_cells=",edge_patches," crossings=",crossings," patch_raw_bytes=",patch_vertices*36," mesh_added_raw_bytes=",maxi(0,display_triangles-source_triangles)*3*36," shared_seams=",shared_nonempty)
	quit(1 if failures else 0)
