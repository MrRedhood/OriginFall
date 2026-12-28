extends SceneTree
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const Stream=preload("res://game/scripts/native_chunk_stream.gd")
const W=preload("res://native_generated_geographic_preview.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func ready(w:Node,day:int)->bool:
	var stop:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<stop:
		await process_frame;OS.delay_msec(2)
		if w._geo_worker==null and not w.session.last_state.is_empty() and w.session.last_state.day==day and w.session.last_state.pending_days==0 and w.terrain_stream.pending.is_empty() and not w.terrain_nodes.is_empty():return true
	return false
func run()->void:
	var source:=Relief.enrich(Generated.generate.bind("42891",Generated.Cancellation.new()))
	ck(source.ok,"actual generated source enriched")
	if not source.ok:quit(1);return
	var r:Dictionary=source.receipt
	var planet:RefCounted=source.planet
	var lat:=float(r.latitude_prad)/Generated.Frame.PICORAD;var lon:=float(r.longitude_prad)/Generated.Frame.PICORAD
	var relief:=Relief.new()
	ck(relief.bind(source,source.digest),"same verified source binding")
	var expected_colors:Dictionary={}
	var dry:=0
	for z in Relief.SIDE:
		for x in Relief.SIDE:
			var geo:Array[float]=planet.geodesic(lat,lon,float(Relief.MIN_M+x*Relief.STEP)-50.0,-(float(Relief.MIN_M+z*Relief.STEP)-50.0))
			var s:Dictionary=planet.sample(geo[0],geo[1],0)
			var observed:=relief.surface_at_vertex(x,z)
			if s.water=="none" and s.biome in [1,2,3,4]:
				dry+=1
				var c:=Color8(roundi(s.surface_color.r*255),roundi(s.surface_color.g*255),roundi(s.surface_color.b*255),64+roundi(s.soil_moisture*191))
				ck(c.is_equal_approx(observed),"exact actual source palette and soil moisture")
			else:
				ck(observed.a==0.0,"unsupported/wet sample never paints water")
			expected_colors[Vector2i(x,z)]=observed
	ck(relief.surface_snapshot().dry==dry and relief.surface_snapshot().masked==Relief.SIDE*Relief.SIDE-dry,"source dry and unsupported totals")
	# All tile vertices match actual packed colors (Godot may quantize vertex colors
	# on upload) with exact shared edges, unchanged existing triangle budget.
	var seen:Dictionary={}
	for y in range(-1,2):
		for x in range(-1,2):
			var c:=Vector2i(x,y)
			var mesh:=relief.mesh(c)
			var a:=mesh.surface_get_arrays(0)
			var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
			ck(colors.size()==289 and mesh.surface_get_array_index_len(0)==1536,"no extra geometry, one packed vertex channel")
			for j in colors.size():
				var p:Vector2i=(c+Vector2i.ONE)*16+Vector2i(j%17,j/17)
				var expected:Color=expected_colors[p]
				var actual:Color=colors[j]
				ck(absf(expected.r-actual.r)<0.004 and absf(expected.g-actual.g)<0.004 and absf(expected.b-actual.b)<0.004 and absf(expected.a-actual.a)<0.004,"exact source vertex attribute")
				if seen.has(p):ck(seen[p]==actual,"literal shared edge color continuity")
				else:seen[p]=actual
	var info:=relief.surface_snapshot()
	print("MAPPED_SURFACE_SOURCE ",info," relief_sha=",relief.snapshot().grid_sha256)
	var bad:=source.duplicate(true);bad.presentation_relief.surface_rgba.resize(2)
	ck(not Relief.new().bind(bad,source.digest),"reject malformed derived grid")
	source.clear();planet=null;bad.clear()
	var scene:=W.instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("42891",true).ok and await ready(scene,0),"actual seed native owner, source surface and chunks")
	if scene.session.last_state.is_empty():print(scene.geo_last_result);scene.queue_free();quit(1);return
	ck(scene._mapped_relief.surface_snapshot()==info,"actual scene uses independent reproducible source surface")
	var hash:String=scene.session.last_state.hash
	var query:int=scene.session.chunk_queries
	var instances:Dictionary={}
	for c in scene.terrain_nodes:
		var t:MeshInstance3D=scene.terrain_nodes[c]
		instances[c]=[t.get_instance_id(),t.mesh.get_instance_id(),t.material_override.get_instance_id()]
		ck(t.mesh.surface_get_array_index_len(0)==1536 and t.get_meta("native_terrain") in [1,2],"actual mapped mesh only approved native dry classes")
	for level in ["low","high","balanced"]:
		scene.set_graphics_preferences({"schema":1,"profile":level,"fps_cap":60});await process_frame
		for c in instances:
			var t:MeshInstance3D=scene.terrain_nodes[c];var param:Vector4=t.material_override.get_shader_parameter("chunk_phase")
			ck(param.w==4+Stream.DETAIL_LEVELS[level] and param.z==t.get_meta("native_terrain"),"existing packed uniform quality + mapped flag")
			ck(instances[c]==[t.get_instance_id(),t.mesh.get_instance_id(),t.material_override.get_instance_id()],"quality keeps exact same resident mesh and material")
	ck(scene.session.chunk_queries==query and scene.session.refresh_state().hash==hash,"presentation-only climate shading")
	var names:Array=[]
	for u in Stream.Surface.get_shader_uniform_list():names.append(str(u.name))
	names.sort();ck(names==["chunk_phase","detail_texture"],"no additional shader uniforms or textures")
	ck(scene.focus_native_cell(Vector2i(-32,-32)) and await ready(scene,0),"bounded mapped edge render")
	ck(scene.terrain_nodes.size()<=9,"native terrain budget")
	ck(scene.session.refresh_state().hash==hash,"camera moves no native state")
	var checkpoint:=ProjectSettings.globalize_path("user://mapped_surface_qa")
	var saved:Dictionary=scene.save_world(checkpoint)
	ck(saved.ok and saved.hash==hash,"existing native checkpoint")
	ck(scene.load_world(checkpoint).ok and await ready(scene,0),"actual source revalidated on load")
	ck(scene._mapped_relief.surface_snapshot()==info and scene.session.last_state.hash==hash,"exact native replay and derived palette")
	print("NATIVE_MAPPED_SURFACE checks=",checks," failures=",failures," hash=",hash)
	scene.queue_free();await process_frame;quit(1 if failures else 0)
