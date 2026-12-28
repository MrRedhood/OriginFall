extends SceneTree
const World=preload("res://planet_world.gd")
const Terrain=preload("res://game/scripts/terrain_presentation.gd")
const Solar=preload("res://game/scripts/solar_presentation.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func _vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func _color(v:Color)->Array:return [v.r,v.g,v.b,v.a]
func _condition(v:Vector2)->Array:return [v.x,v.y]
func run()->void:
	var w=World.new()
	ck(w.load_atlas(),"reference world loaded")
	if failures>0:quit(1);return
	var ah:String=w.atlas_hash();var eh:String=w.environment_hash()
	var sites:Dictionary={}
	for y in range(15,485,4):
		for x in range(5,World.WIDTH,9):
			var ll:Array=w.center(Vector2i(x,y))
			var sample:Dictionary=w.sample(ll[0],ll[1],180)
			if sample.water!="none":continue
			var c:Dictionary=sample.climate
			var key:="snow" if c.snow_cover_m>.7 and c.temperature_c>=-12.0 and c.temperature_c<=-3.0 else "woodland" if c.snow_cover_m<.01 and c.temperature_c>10 and sample.landform.contains("woodland") else "desert" if c.snow_cover_m<.01 and c.temperature_c>15 and c.humidity<.3 and sample.biome==6 else ""
			if key!="" and not sites.has(key):sites[key]=ll
			if sites.size()==3:break
		if sites.size()==3:break
	ck(sites.has("snow") and sites.has("woodland") and sites.has("desert"),"actual generated snow, woodland and desert sites")
	var material:=Terrain.create()
	var tex:Texture2D=material.get_shader_parameter("detail_texture")
	ck(tex.get_width()==256 and tex.get_height()==256 and tex.get_image().has_mipmaps(),"small mipmapped shared detail texture")
	var fixture:Dictionary={}
	for key in sites:
		var ll:Array=sites[key]
		w.set_anchor(ll[0],ll[1])
		var actual:Dictionary=w.local_sample(0,0,180)
		var noon_tick:=posmod(roundi(-ll[1]/TAU*Solar.DAY_TICKS),Solar.DAY_TICKS)
		var noon:=Solar.state(ll[0],ll[1],noon_tick,actual.climate)
		var night:=Solar.state(ll[0],ll[1],posmod(noon_tick+Solar.DAY_TICKS/2,Solar.DAY_TICKS),actual.climate)
		Terrain.apply_anchor(material,w.world_seed,ll[0],ll[1],World.RADIUS_M)
		var phase:Vector2=material.get_shader_parameter("detail_phase")
		Terrain.apply_anchor(material,w.world_seed,ll[0],ll[1],World.RADIUS_M)
		ck(phase==material.get_shader_parameter("detail_phase") and phase.x>=0 and phase.y>=0 and phase.x<720 and phase.y<720,"bounded deterministic phase "+key)
		Terrain.apply_anchor(material,w.world_seed+1,ll[0],ll[1],World.RADIUS_M)
		ck(phase!=material.get_shader_parameter("detail_phase"),"different seed material phase "+key)
		var first:Dictionary=w.prepare_chunk_data(Vector2i.ZERO,180,false,false)
		var second:Dictionary=w.prepare_chunk_data(Vector2i(1,0),180,false,false)
		for z in range(World.GRID+1):
			var a:=z*(World.GRID+1)+World.GRID;var b:=z*(World.GRID+1)
			ck(is_equal_approx(first.ground_vertices[a].y,second.ground_vertices[b].y) and first.ground_colors[a].is_equal_approx(second.ground_colors[b]) and first.ground_conditions[a].is_equal_approx(second.ground_conditions[b]),"shared terrain seam "+key)
		var mesh:ArrayMesh=w.mesh_from_prepared(first,false)
		var arr:=mesh.surface_get_arrays(0)
		# SurfaceTool can reindex vertices while generating normals. Compare
		# dereferenced triangles (including packed conditions), not index IDs.
		var mesh_matches:bool=arr[Mesh.ARRAY_INDEX].size()==first.ground_indices.size() and arr[Mesh.ARRAY_VERTEX].size()==first.ground_vertices.size() and arr[Mesh.ARRAY_TEX_UV2].size()==first.ground_conditions.size()
		for j in range(first.ground_indices.size()):
			var a_idx:int=arr[Mesh.ARRAY_INDEX][j];var b_idx:int=first.ground_indices[j]
			mesh_matches=mesh_matches and arr[Mesh.ARRAY_VERTEX][a_idx].is_equal_approx(first.ground_vertices[b_idx]) and arr[Mesh.ARRAY_TEX_UV2][a_idx].distance_to(first.ground_conditions[b_idx])<0.001
		ck(mesh_matches,"indexed source vertices untouched + UV2 actual metadata "+key)
		ck(first.ground_vertices.size()==289 and first.ground_indices.size()==1536,"unchanged terrain topology "+key)
		for j in range(first.ground_vertices.size()):
			var v:Vector3=first.ground_vertices[j]
			var source:Dictionary=w.local_sample(v.x,v.z,180)
			var conditions:=Vector2(clampf(source.climate.snow_cover_m/2.0,0.0,1.0),clampf(source.soil_moisture,0.0,1.0))
			ck(is_equal_approx(v.y,source.height-w.anchor_height) and first.ground_colors[j].is_equal_approx(source.surface_color) and first.ground_conditions[j].is_equal_approx(conditions),"exact terrain source sample "+key)
		for i in range(3):
			var quality:String=["low","balanced","high"][i]
			Terrain.apply_quality(material,quality)
			ck(material.get_shader_parameter("detail_level")==i,"profile terrain shader "+quality+" "+key)
			ck(night.sun_energy==0,"night preserves zero direct sun "+quality+" "+key)
		# Export the actual terrain mesh for optional neutral GLES3 diagnostics.
		var chunks:Array=[]
		if OS.has_environment("TERRAIN_QA_DIR"):
			for z in range(-2,3):
				for x in range(-2,3):
					var p:Dictionary=w.prepare_chunk_data(Vector2i(x,z),180,false,false)
					var m:ArrayMesh=w.mesh_from_prepared(p,false)
					var a:=m.surface_get_arrays(0)
					var verts:Array=[];var normals:Array=[];var colors:Array=[];var conditions:Array=[]
					for v:Vector3 in a[Mesh.ARRAY_VERTEX]:verts.append(_vec(v+Vector3(x*World.CHUNK_M,0,z*World.CHUNK_M)))
					for n:Vector3 in a[Mesh.ARRAY_NORMAL]:normals.append(_vec(n))
					for c:Color in a[Mesh.ARRAY_COLOR]:colors.append(_color(c))
					for u:Vector2 in a[Mesh.ARRAY_TEX_UV2]:conditions.append(_condition(u))
					chunks.append({"vertices":verts,"normals":normals,"colors":colors,"conditions":conditions,"indices":Array(a[Mesh.ARRAY_INDEX])})
		fixture[key]={"coordinates":ll,"phase":_condition(phase),"temperature":actual.climate.temperature_c,"snow":actual.climate.snow_cover_m,"humidity":actual.climate.humidity,"noon":{"direction":_vec(noon.direction),"ambient":noon.ambient_energy,"sun":noon.sun_energy,"sky":_color(noon.sky),"sun_color":_color(noon.sun_color),"ambient_color":_color(noon.ambient_color)},"night":{"direction":_vec(night.direction),"ambient":night.ambient_energy,"sun":night.sun_energy,"sky":_color(night.sky),"sun_color":_color(night.sun_color),"ambient_color":_color(night.ambient_color)},"chunks":chunks}
	ck(w.atlas_hash()==ah and w.environment_hash()==eh,"exact authoritative world hashes unchanged")
	if OS.has_environment("TERRAIN_QA_DIR"):
		var path:=OS.get_environment("TERRAIN_QA_DIR")
		DirAccess.make_dir_recursive_absolute(path)
		var f:=FileAccess.open(path+"/terrain_fixture.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(fixture))
	print("TERRAIN SURFACE checks=",checks," failures=",failures," atlas=",ah," environment=",eh," sites=",sites)
	quit(1 if failures else 0)
