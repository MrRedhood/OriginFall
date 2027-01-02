extends SceneTree
## Real seeded V3 geometry and exact source samples. Optional actual
## Godot GL comparison renders the same mesh/camera/lighting with supplied
## earlier shaders; it does not generate replacement terrain or assets.
const World=preload("res://game/scripts/virtual_world.gd")
const Terrain=preload("res://game/scripts/terrain_presentation.gd")
const Solar=preload("res://game/scripts/solar_presentation.gd")
const Water=preload("res://water_surface.gdshader")
var checks:=0
var failures:=0
var wet_count:=0
var dry_count:=0
var shallow_count:=0
var deep_count:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func _expected_water(w,c:Vector2i,data:Dictionary)->void:
	var vs:PackedVector3Array=data.water_vertices
	var colors:PackedColorArray=data.water_colors
	var conditions:PackedVector2Array=data.water_conditions
	ck(vs.size()==colors.size() and vs.size()==conditions.size() and vs.size()%6==0,"Exact water triangles and one visual datum per original vertex")
	if vs.is_empty():return
	var step:float=float(w.CHUNK_M)/float(w.GRID)
	var ok:=true
	for i in range(0,vs.size(),6):
		var origin:=Vector2(c.x*w.CHUNK_M+vs[i].x,c.y*w.CHUNK_M+vs[i].z)
		var center:Dictionary=w.local_sample(origin.x+step*.5,origin.y+step*.5,180)
		ok=ok and center.water!="none"
		for j in range(i,i+6):
			var v:Vector3=vs[j]
			var corner:Dictionary=w.local_sample(c.x*w.CHUNK_M+v.x,c.y*w.CHUNK_M+v.z,180)
			var wet:bool=corner.water!="none"
			var h:float=corner.water_height if wet else corner.height-.15
			var color:Color=corner.get("surface_color",Color("#397a98")) if wet else center.get("surface_color",Color("#397a98"))
			var expected:=Vector2(clampf((h-float(corner.height))/6.0,0.0,1.0) if wet else 0.0,1.0 if wet else 0.0)
			ok=ok and is_equal_approx(v.y,h-w.anchor_height) and colors[j].is_equal_approx(color) and conditions[j].is_equal_approx(expected)
			wet_count+=int(wet);dry_count+=int(not wet)
			shallow_count+=int(wet and expected.x<.40);deep_count+=int(wet and expected.x>.72)
	ck(ok,"Every water vertex has exact previous-source position/color and new physical wet/depth metadata")
	var mesh:Mesh=w.mesh_from_prepared(data,true);var a:=mesh.surface_get_arrays(0)
	var exact:bool=a[Mesh.ARRAY_VERTEX].size()==vs.size() and a[Mesh.ARRAY_TEX_UV2].size()==vs.size()
	if exact:
		for i in vs.size():
			exact=exact and a[Mesh.ARRAY_VERTEX][i].is_equal_approx(vs[i]) and a[Mesh.ARRAY_COLOR][i].is_equal_approx(colors[i]) and a[Mesh.ARRAY_TEX_UV2][i].distance_to(conditions[i])<0.0001
	ck(exact,"Actual water mesh metadata has no changed vertices, colors or indices")
func _sample_identity(w,point:Array)->String:
	var rows:Array=[]
	for dz in [-90.0,-20.0,0.0,20.0,90.0]:
		for dx in [-90.0,-20.0,0.0,20.0,90.0]:
			var p:Array=w.geodesic(point[0],point[1],dx,dz)
			rows.append(w.sample(p[0],p[1],180))
	return var_to_str(rows).sha256_text()
func _site(w)->Array:
	for z in [230000.0,260000.0,290000.0,320000.0]:
		var channels:PackedFloat64Array=w.terrain.channel_row(z)
		for i in range(0,channels.size(),2):
			var p:Array=w.from_global_meters(channels[i],z)
			var bank:Array=w.from_global_meters(channels[i]+channels[i+1]+35.0,z)
			if w.sample(p[0],p[1],180).water=="river" and w.sample(bank[0],bank[1],180).water=="none":
				return [p,bank]
	return []
func _material(shader:Shader,world,quality:String)->ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=shader
	m.set_shader_parameter("detail_texture",Terrain.detail_texture())
	m.set_shader_parameter("stylized_valley",true)
	var origin:Array=world.global_meters(world.anchor_lat,world.anchor_lon)
	Terrain.apply_virtual_anchor(m,world.world_seed,origin[0],origin[1])
	Terrain.apply_quality(m,quality)
	return m
func _water(shader:Shader,sky:Dictionary,quality:String)->Material:
	if quality=="low":
		var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.roughness=.24;m.cull_mode=BaseMaterial3D.CULL_DISABLED;return m
	var m:=ShaderMaterial.new();m.shader=shader
	m.set_shader_parameter("simulation_seconds",0.0)
	m.set_shader_parameter("sky_reflection_strength",.42)
	m.set_shader_parameter("sky_reflection_color",sky.sky)
	m.set_shader_parameter("sky_reflection_horizon",sky.sky.lerp(sky.ambient_color,.33))
	m.set_shader_parameter("sun_reflection_direction",sky.direction)
	m.set_shader_parameter("sun_reflection_color",sky.sun_color)
	m.set_shader_parameter("sun_glint_strength",float(sky.sun_energy)*.24)
	return m
func _capture(path:String)->Image:
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	ck(img.save_png(path)==OK,"Rendered comparison saved")
	return img
func _pixels(a:Image,b:Image)->Dictionary:
	var changed:=0;var count:=0;var total:=0.0;var edge_a:=0.0;var edge_b:=0.0
	for y in range(20,a.get_height()-20,2):
		for x in range(20,a.get_width()-20,2):
			var old:=a.get_pixel(x,y);var fresh:=b.get_pixel(x,y)
			var delta:float=absf(old.r-fresh.r)+absf(old.g-fresh.g)+absf(old.b-fresh.b)
			changed+=int(delta>.012);total+=delta;count+=1
			var next_old:=a.get_pixel(x+1,y);var next_fresh:=b.get_pixel(x+1,y)
			edge_a+=absf(old.r-next_old.r)+absf(old.g-next_old.g)+absf(old.b-next_old.b)
			edge_b+=absf(fresh.r-next_fresh.r)+absf(fresh.g-next_fresh.g)+absf(fresh.b-next_fresh.b)
	return {"changed_fraction":float(changed)/count,"mean_rgb_delta":total/(3*count),"local_grad_before":edge_a/(3*count),"local_grad_after":edge_b/(3*count),"samples":count}
func _render(w,locations:Array,all_data:Array)->void:
	var path:String=OS.get_environment("ORIGINFALL_TERRAIN_VISUAL_OUT")
	var previous:String=OS.get_environment("ORIGINFALL_TERRAIN_BEFORE_DIR")
	if path.is_empty() or previous.is_empty():return
	ck(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility","Actual GL Compatibility visual render")
	if DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(path)
	var old_ground:=Shader.new();old_ground.code=FileAccess.get_file_as_string(previous+"/terrain_surface.gdshader")
	var old_water:=Shader.new();old_water.code=FileAccess.get_file_as_string(previous+"/water_surface.gdshader")
	if old_ground.code.is_empty() or old_water.code.is_empty():ck(false,"Previous shader baseline exists");return
	root.size=Vector2i(640,320)
	var holder:=Node3D.new();root.add_child(holder)
	var sun:=DirectionalLight3D.new();holder.add_child(sun)
	var env:=WorldEnvironment.new();env.environment=Environment.new();holder.add_child(env)
	var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=90;camera.near=.1;camera.far=1000;holder.add_child(camera);camera.current=true
	var land:Array[MeshInstance3D]=[];var water:Array[MeshInstance3D]=[]
	for data in all_data:
		var pos:=Vector3(data.chunk.x*w.CHUNK_M,0,data.chunk.y*w.CHUNK_M)
		var ground:=MeshInstance3D.new();ground.mesh=w.mesh_from_prepared(data,false);ground.position=pos;holder.add_child(ground);land.append(ground)
		var wet_mesh:Mesh=w.mesh_from_prepared(data,true)
		if wet_mesh.get_surface_count()>0:
			var obj:=MeshInstance3D.new();obj.mesh=wet_mesh;obj.position=pos;holder.add_child(obj);water.append(obj)
	var p:Array=locations[0];var sample:Dictionary=w.sample(p[0],p[1],180)
	var noon:=posmod(roundi(-p[1]/TAU*Solar.DAY_TICKS),Solar.DAY_TICKS)
	var sky:=Solar.state(p[0],p[1],noon,sample.climate)
	ck(sky.sun_energy>.5,"Genuine bright local daytime")
	sun.look_at_from_position(sky.direction*500.0,Vector3.ZERO,Vector3.FORWARD if absf(sky.direction.y)>.99 else Vector3.UP)
	sun.light_energy=sky.sun_energy;sun.light_color=sky.sun_color
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=sky.sky;env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=sky.ambient_color;env.environment.ambient_light_energy=sky.ambient_energy
	var results:Dictionary={}
	for idx in locations.size():
		var where:Array=locations[idx];var xy:Array=w.local_xy(where[0],where[1])
		var here:Dictionary=w.sample(where[0],where[1],180)
		var focus:=Vector3(xy[0],here.water_height if here.water!="none" else here.height,xy[1])
		camera.look_at_from_position(focus+Vector3(30,90,65),focus)
		for quality in ["low","balanced"]:
			root.scaling_3d_scale=.70 if quality=="low" else 1.0
			var before_ground:=_material(old_ground,w,quality);var before_water:=_water(old_water,sky,quality)
			for node in land:node.material_override=before_ground
			for node in water:node.material_override=before_water
			var key:String=("river" if idx==0 else "bank")+"_"+quality
			var before:=await _capture(path+"/"+key+"_before.png")
			var after_ground:=_material(Terrain.Surface,w,quality);var after_water:=_water(Water,sky,quality)
			for node in land:node.material_override=after_ground
			for node in water:node.material_override=after_water
			var after:=await _capture(path+"/"+key+"_after.png")
			var metrics:=_pixels(before,after);results[key]=metrics
			ck(metrics.changed_fraction>.01 and metrics.mean_rgb_delta<.18,"Visible restrained change on unchanged mesh: "+key)
	print("V3_TERRAIN_SHORE_RENDER ",JSON.stringify(results))
	holder.queue_free();await process_frame
func run()->void:
	var w:=World.new()
	if not w.configure_virtual(20261227,500000,0,15):quit(1);return
	var locations:=_site(w);ck(not locations.is_empty(),"Actual V3 seeded river and dry bank")
	if locations.is_empty():quit(1);return
	var point:Array=locations[0];var original_atlas:=w.atlas_hash();var original_environment:=w.environment_hash();var samples:=_sample_identity(w,point)
	w.set_anchor(point[0],point[1])
	var all_data:Array=[]
	for z in [-1,0,1]:
		for x in [-1,0,1]:
			var c:=Vector2i(x,z);var data:Dictionary=w.prepare_chunk_data(c,180,true,false)
			_expected_water(w,c,data);all_data.append(data)
	ck(wet_count>0 and dry_count>0 and shallow_count>0 and deep_count>0,"Real river includes shallow, deeper and actual mixed dry-edge corner samples")
	ck(_sample_identity(w,point)==samples and w.atlas_hash()==original_atlas and w.environment_hash()==original_environment,"Terrain/environment authority and sampled coordinates untouched")
	ck(Terrain.detail_texture().get_size()==Vector2(256,256) and fposmod(720.0,24.0)==0.0,"Original texture and rebasing divisor retained")
	# Exercise final positive map edge clipping with real water, where the
	# 500km boundary ends at a partial 32m chunk.
	var edge:Array=[]
	for z in [50000.0,100000.0,200000.0,300000.0,400000.0,450000.0]:
		var p:Array=w.from_global_meters(499984,z)
		if w.sample(p[0],p[1],180).water!="none":edge=p;break
	ck(not edge.is_empty(),"Actual water at partial map edge")
	if not edge.is_empty():
		w.set_anchor(edge[0],edge[1]);var data:=w.prepare_chunk_data(Vector2i.ZERO,180,true,false)
		ck(data.get("partial_edge",false) and data.edge_cols==4 and data.water_conditions.size()==data.water_vertices.size(),"Partial map edge clips water metadata in exact vertex order")
		_expected_water(w,Vector2i.ZERO,data)
		w.set_anchor(point[0],point[1])
	await _render(w,locations,all_data)
	print("V3_TERRAIN_SHORE_QA checks=",checks," failures=",failures," wet_vertices=",wet_count," dry_edge_vertices=",dry_count," shallow=",shallow_count," deep=",deep_count)
	quit(1 if failures else 0)
