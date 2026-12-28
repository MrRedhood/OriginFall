extends SceneTree
const Motion=preload("res://vegetation_motion.gd")
const Scene=preload("res://planet_preview.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func mesh_of(node:Node,name:String)->Mesh:
	if node is MeshInstance3D and str(node.name).replace("_","-")==name.replace("_","-"):return node.mesh
	for child in node.get_children():
		var found:=mesh_of(child,name)
		if found!=null:return found
	return null
func material_rows(mesh:Mesh)->Array[ShaderMaterial]:
	var rows:Array[ShaderMaterial]=[]
	for i in mesh.get_surface_count():
		var m:=mesh.surface_get_material(i)
		if m is ShaderMaterial and m.shader==Motion.WIND_SHADER:rows.append(m)
	return rows
func expected(mesh:Mesh,weather:Dictionary,seconds:float,enabled:bool)->void:
	var wind:=clampf(float(weather.get("wind_m_s",0.0)),0,45)
	var bearing:=float(weather.get("wind_bearing_rad",0.0))
	var direction:=Vector2(sin(bearing),-cos(bearing));var season:=Motion.seasonal_appearance(weather)
	for mat in material_rows(mesh):
		ck(is_equal_approx(float(mat.get_shader_parameter("wind_m_s")),wind),"actual wind speed uniform")
		ck(mat.get_shader_parameter("wind_direction").is_equal_approx(direction),"actual direction uniform")
		ck(is_equal_approx(float(mat.get_shader_parameter("visual_seconds")),fposmod(seconds,4096.0)),"actual visual clock always updates")
		ck(mat.get_shader_parameter("moving")==enabled,"actual moving enable uniform")
		if mat.get_shader_parameter("seasonal_canopy"):
			ck(is_equal_approx(float(mat.get_shader_parameter("canopy_fraction")),season.x) and is_equal_approx(float(mat.get_shader_parameter("autumn_amount")),season.y),"actual seasonal canopy uniforms")
func expected_all(rows:Array[Mesh],weather:Dictionary,seconds:float,enabled:bool)->void:
	for mesh in rows:expected(mesh,weather,seconds,enabled)
func count_surfaces(rows:Array[Mesh])->int:
	var n:=0
	for mesh in rows:n+=material_rows(mesh).size()
	return n
func weak_rows(rows:Array[Mesh])->Array[WeakRef]:
	var result:Array[WeakRef]=[]
	for mesh in rows:result.append(weakref(mesh))
	return result
func state(w:Node)->Array:
	return [w.living.ecology.state_hash(),JSON.stringify(w.living.plants.snapshot()).sha256_text(),JSON.stringify(w.workshop.production.snapshot()).sha256_text(),w.world.atlas_hash()]
func wait_ready(w:Node)->bool:
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline:
		if w.worker==null and w.chunk_worker==null and w.chunks.size()==25 and w.pending.is_empty() and w.terrain_detail_pending.is_empty() and w.decoration_queue.is_empty() and w.pack_requests.is_empty() and w._flora_lod_swaps.is_empty() and w.living.focus_job==null and w.living.ready_for_life and w.workshop!=null and w.workshop.ready:return true
		await process_frame
	return false
func live_rows(m:RefCounted)->Array[Mesh]:
	var result:Array[Mesh]=[]
	for ref in m._active_motion_meshes.values():
		var mesh:=ref.get_ref() as Mesh
		if mesh!=null:result.append(mesh)
	return result
func capture(rows:Array[Mesh])->Array:
	var values:Array=[]
	for mesh in rows:
		for mat in material_rows(mesh):
			values.append([mat.get_shader_parameter("wind_direction"),mat.get_shader_parameter("wind_m_s"),mat.get_shader_parameter("moving"),mat.get_shader_parameter("visual_seconds"),mat.get_shader_parameter("canopy_fraction"),mat.get_shader_parameter("autumn_amount")])
	return values
func run()->void:
	# Actual checked imported apple R1, not a synthetic shader or untracked
	# material. Per-mesh direct weather overrides must be reconciled even if
	# the common weather did not change from the preceding live pass.
	var packed:=load("res://natural_assets/Wild_Fruits_Flora_001.glb") as PackedScene
	var root_model:=packed.instantiate();var raw:=mesh_of(root_model,"PLT-000001_R1")
	ck(raw!=null,"actual authored source mesh imported")
	if raw==null:root_model.free();quit(1);return
	var binding:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))["PLT-000001"]
	var m:=Motion.new();var a:=m.build_mesh(raw,binding);var b:=m.build_mesh(raw,binding)
	var summer:={"wind_m_s":18.0,"wind_bearing_rad":1.2,"season_slot":1,"local_year_day":150}
	var winter:={"wind_m_s":7.0,"wind_bearing_rad":-2.3,"season_slot":3,"local_year_day":335}
	m.update_active_weather(summer,1.0);expected(a,summer,1.0,true);expected(b,summer,1.0,true)
	var prior:=m._weather_dirty.duplicate(true)
	for i in 80:
		var t:=1.0+float(i)*.025;m.update_active_weather(summer,t);expected(a,summer,t,true);expected(b,summer,t,true)
	ck(m._weather_dirty==prior,"no repeated dirty state mutation while wind stays identical")
	m.update_weather(a,winter,7.0,false);expected(a,winter,7.0,false)
	m.update_active_weather(summer,7.5);expected(a,summer,7.5,true);expected(b,summer,7.5,true)
	m.update_active_weather(winter,4097.0,false);expected(a,winter,4097.0,false);expected(b,winter,4097.0,false)
	var late:=m.build_mesh(raw,binding);m.update_active_weather(winter,4098.0,false);expected(late,winter,4098.0,false)
	m.update_active_weather(summer,4099.0,true);expected(a,summer,4099.0,true);expected(b,summer,4099.0,true);expected(late,summer,4099.0,true)
	ck(m._motion_materials.size()==3 and m._weather_dirty.is_empty(),"exact weak material index count and no stale overrides")
	var weak_a:WeakRef=weakref(a);a=null;b=null;late=null;await process_frame;m.update_active_weather(summer,4100.0)
	ck(weak_a.get_ref()==null and m._motion_materials.is_empty() and m._weather_dirty.is_empty() and m._active_motion_meshes.is_empty(),"released meshes not retained by weather receipts")
	root_model.free()
	# Actual independent generated world. Real imported moving variants,
	# shader values, game state and quality swap bounds are checked together.
	root.size=Vector2i(960,600)
	var w:=Scene.instantiate();w.set_requested_world(20261227,false);w.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60});root.add_child(w);w.living.game_speed=0.0
	ck(await wait_ready(w),"actual independent world startup")
	if failures>0:w.queue_free();quit(1);return
	var original:=state(w)
	var metrics:Array=[]
	for profile in ["low","high","balanced","low"]:
		w.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":60});ck(await wait_ready(w),"actual "+profile+" quality imports settle")
		w.set_process(false);w.living.set_process(false)
		var wind:RefCounted=w.motion
		var rows:=live_rows(wind);var surfaces:=count_surfaces(rows)
		ck(not rows.is_empty() and surfaces>0 and wind._motion_materials.size()==wind._active_motion_meshes.size() and wind._weather_dirty.size()<=wind._active_motion_meshes.size(),"actual live unique mesh receipts bounded")
		var climate:Dictionary=w.living.climate.duplicate(true)
		var cached:Array=[];var full:Array=[]
		wind.update_active_weather(climate,0.0)
		for i in 200:
			var t:=float(i)*.0167
			var began:=Time.get_ticks_usec();wind.update_active_weather(climate,t);cached.append(Time.get_ticks_usec()-began)
			var before:=capture(rows)
			for identity in wind._active_motion_meshes:wind._weather_dirty[identity]=true
			began=Time.get_ticks_usec();wind.update_active_weather(climate,t);full.append(Time.get_ticks_usec()-began)
			ck(capture(rows)==before,"exact cached/force-full actual wind uniforms")
		cached.sort();full.sort()
		metrics.append({"profile":profile,"meshes":rows.size(),"shader_surfaces":surfaces,"skipped_stable_uniform_writes_per_frame":3*surfaces,"cached_p50_us":cached[100],"cached_p95_us":cached[190],"full_p50_us":full[100],"full_p95_us":full[190]})
		wind.update_active_weather(climate,8.0)
		expected_all(rows,climate,8.0,true)
		ck(state(w)==original,"actual quality and weather presentation never mutate authority")
		rows.clear();w.set_process(true);w.living.set_process(true)
	# Actual camera crosses a chunk boundary. New and evicted materials must
	# follow live sampled weather and remain bounded/weakly referenced.
	w.target.x+=150.0;w._update_camera();w._schedule();ck(await wait_ready(w),"actual pan to new chunk")
	var after_pan:=live_rows(w.motion)
	var wx:Dictionary=w.living.climate.duplicate(true)
	w.motion.update_active_weather(wx,12.34)
	expected_all(after_pan,wx,12.34,true)
	ck(w.motion._motion_materials.size()==w.motion._active_motion_meshes.size() and w.motion._weather_dirty.size()<=w.motion._active_motion_meshes.size() and w.wind_cache.size()<=64,"actual pan cache bounds and live material weather")
	var pan_hashes:=state(w)
	var old_refs:=weak_rows(after_pan)
	after_pan.clear()
	# Jump to a genuinely different dry wooded source on the existing planet.
	# This is the actual cache-clear path also used for newly generated seeds.
	var destination:Array=[]
	var anchor_lat:float=w.world.anchor_lat;var anchor_lon:float=w.world.anchor_lon
	var world_width:int=w.world.WIDTH
	for i in range(0,w.world.environment.provinces.size(),131):
		if w.world.environment.provinces[i] not in [6,42,44]:continue
		var point:Array=w.world.center(Vector2i(i%world_width,i/world_width))
		if w.world.distance_m(anchor_lat,anchor_lon,point[0],point[1])<100000.0:continue
		var sample:Dictionary=w.world.sample(point[0],point[1],w.day)
		if sample.water!="none":continue
		var next:Dictionary=sample.get("climate",{})
		if next.get("wind_m_s")==wx.get("wind_m_s") and next.get("wind_bearing_rad")==wx.get("wind_bearing_rad"):continue
		var eligible:Array=w.world.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,point[0])
		if eligible.is_empty():continue
		destination=point;break
	ck(not destination.is_empty(),"actual alternate wooded source with differing climate")
	if not destination.is_empty():
		w._jump(destination[0],destination[1]);ck(await wait_ready(w),"actual different source cache rebuild")
		var current:Dictionary=w.living.climate.duplicate(true)
		ck(current.get("wind_m_s")!=wx.get("wind_m_s") or current.get("wind_bearing_rad")!=wx.get("wind_bearing_rad"),"actual sampled new weather differs")
		w.motion.update_active_weather(current,33.25)
		var new_rows:=live_rows(w.motion)
		ck(not new_rows.is_empty(),"new actual live wind meshes")
		expected_all(new_rows,current,33.25,true)
		var old_live:=old_refs.filter(func(ref):return ref.get_ref()!=null).size()
		print("VEGETATION_JUMP_OLD_MESHES live=",old_live," total=",old_refs.size())
		ck(old_live==0,"old source motion meshes released (weak only)")
		ck(w.motion._motion_materials.size()==w.motion._active_motion_meshes.size() and w.motion._weather_dirty.is_empty(),"new source weak material/dirty index reconciled")
		new_rows.clear()
	print("VEGETATION_UNIFORM_DEDUP checks=",checks," failures=",failures," metrics=",JSON.stringify(metrics)," start_hashes=",original," pan_hashes=",pan_hashes," new_source_hashes=",state(w))
	w.queue_free();await process_frame;quit(0 if failures==0 else 1)
