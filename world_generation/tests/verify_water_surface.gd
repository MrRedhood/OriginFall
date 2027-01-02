extends SceneTree
const World=preload("res://planet_world.gd")
const Preview=preload("res://planet_preview.gd")
var failures:=0
var checks:=0
func ck(value:bool,message:String)->void:
	checks+=1
	if not value:failures+=1;push_error(message)
func rows(a:PackedVector3Array,b:PackedColorArray)->Array:
	var result:Array=[]
	for i in range(a.size()):result.append([a[i].x,a[i].y,a[i].z,b[i].r,b[i].g,b[i].b])
	return result
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():push_error("atlas unavailable");quit(1);return
	var p=Preview.new()
	p.world=w
	p._configure_water_materials()
	var original_atlas:=w.atlas_hash()
	var original_environment:=w.environment_hash()
	var fixtures:Array=[]
	var lake:Dictionary=w.features.lakes[0]
	fixtures.append(["freshwater lake",[lake.lat,lake.lon]])
	# A real route cell with a center sample in its named river.
	for river in w.features.rivers:
		if river.headwater_width_m<40 or river.headwater_width_m>80:continue
		var coord:=w.center(Vector2i(river.source_cell%World.WIDTH,river.source_cell/World.WIDTH))
		if w.sample(coord[0],coord[1],180).water=="river":
			w.set_anchor(coord[0],coord[1])
			var test_data:=w.prepare_chunk_data(Vector2i.ZERO,180,true,false)
			if test_data.water_vertices.size()>=200 and test_data.water_vertices.size()<=1000:
				fixtures.append(["river",coord]);break
	# Actual warm marine and polar ocean sites, chosen from exact atlas labels.
	for want in [false,true]:
		for i in range(w.environment.provinces.size()):
			var coord:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
			if int(w.atlas[i*World.RECORD])==0 or (want and w.environment.provinces[i]!=35) or (not want and absf(coord[0])>.3):continue
			var sample:=w.sample(coord[0],coord[1],180)
			if sample.water=="ocean":
				fixtures.append(["sea ice" if want else "ocean",coord]);break
	ck(fixtures.size()==4,"actual lake, river, ocean and ice fixtures")
	var payload:Array=[]
	for fixture in fixtures:
		w.set_anchor(fixture[1][0],fixture[1][1])
		var actual:=w.sample(fixture[1][0],fixture[1][1],180)
		var before:=w.prepare_chunk_data(Vector2i.ZERO,180,true,false)
		var second:=w.prepare_chunk_data(Vector2i(1,0),180,true,false)
		ck(not before.water_vertices.is_empty(),"actual water mesh exists "+fixture[0])
		var complete_conditions:bool=before.water_conditions.size()==before.water_vertices.size() and second.water_conditions.size()==second.water_vertices.size()
		for uv in before.water_conditions:
			complete_conditions=complete_conditions and uv.x>=0.0 and uv.x<=1.0 and uv.y in [0.0,1.0]
		ck(complete_conditions,"Exact bounded visual-only wet/depth metadata "+fixture[0])
		p._create_chunk(Vector2i.ZERO,before)
		p._create_chunk(Vector2i(1,0),second)
		var surface:MeshInstance3D=p.chunks[Vector2i.ZERO].get_node("WaterSurface")
		var mesh:Mesh=surface.mesh
		var arr:=mesh.surface_get_arrays(0)
		var first_material:=surface.material_override
		ck(first_material==p.animated_water_material and first_material.shader!=null,"actual shared shader assigned")
		p.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":35})
		ck(surface.material_override==p.water_material and is_equal_approx(p.water_material.roughness,0.24) and p.water_material.vertex_color_use_as_albedo,"exact static low material")
		p.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60})
		ck(surface.material_override==first_material and surface.mesh==mesh,"quality changes material only")
		ck(surface.mesh.surface_get_arrays(0)==arr,"actual geometry arrays unchanged")
		p.set_graphics_preferences({"schema":1,"profile":"bad","fps_cap":60})
		ck(surface.material_override==first_material,"invalid setting no change")
		var after:=w.prepare_chunk_data(Vector2i.ZERO,180,true,false)
		ck(before==after and actual==w.sample(fixture[1][0],fixture[1][1],180),"authoritative query/mesh unchanged")
		var chunks:Array=[]
		for data in [before,second]:
			var gm:=w.mesh_from_prepared(data,false)
			var wm:=w.mesh_from_prepared(data,true)
			var ground:=gm.surface_get_arrays(0)
			var wet:Array=[]
			var wet_normals:Array=[]
			var wet_conditions:Array=[]
			if wm.get_surface_count()>0:
				var a:=wm.surface_get_arrays(0)
				wet=rows(a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_COLOR])
				for n:Vector3 in a[Mesh.ARRAY_NORMAL]:wet_normals.append([n.x,n.y,n.z])
				for uv:Vector2 in a[Mesh.ARRAY_TEX_UV2]:wet_conditions.append([uv.x,uv.y])
				ck(wet_conditions.size()==wet.size(),"Water mesh carries actual UV2 metadata")
			chunks.append({"origin":[data.chunk.x*World.CHUNK_M,data.chunk.y*World.CHUNK_M],"ground":rows(ground[Mesh.ARRAY_VERTEX],ground[Mesh.ARRAY_COLOR]),"ground_indices":Array(ground[Mesh.ARRAY_INDEX]),"water":wet,"water_normals":wet_normals,"water_conditions":wet_conditions})
		payload.append({"kind":fixture[0],"lat":fixture[1][0],"lon":fixture[1][1],"water":actual.water,"landform":actual.landform,"chunks":chunks})
		for holder in p.chunks.values():holder.free()
		p.chunks.clear()
	ck(original_atlas==w.atlas_hash() and original_environment==w.environment_hash(),"authority hashes unchanged")
	p.free()
	var path:String=OS.get_environment("WATER_QA_JSON")
	if not path.is_empty():
		var fp:=FileAccess.open(path,FileAccess.WRITE)
		fp.store_string(JSON.stringify(payload))
		fp.close()
	print("WATER SURFACE checks=",checks," failures=",failures," fixtures=",fixtures.size()," atlas=",original_atlas," environment=",original_environment)
	quit(1 if failures else 0)
