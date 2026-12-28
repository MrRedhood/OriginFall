extends SceneTree
const World=preload("res://planet_world.gd")
var checks:=0
var failures:=0
var measured:Array[Dictionary]=[]
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func live_count(scene)->int:
	var result:=0
	for c:Vector2i in scene.chunks.keys():
		var holder:Node3D=scene.chunks[c]
		var ground:=holder.get_node_or_null("TerrainSurface") as MeshInstance3D
		if ground!=null and ground.mesh!=holder.get_meta("terrain_base_mesh"):result+=1
	return result
func await_stream(scene,seconds:float)->void:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while (scene.worker!=null or scene.chunk_worker!=null or not scene.pending.is_empty() or not scene.terrain_detail_pending.is_empty() or scene.living==null or not scene.living.ready_for_life or scene.living.focus_job!=null or scene.workshop==null or not scene.workshop.ready) and Time.get_ticks_msec()<deadline:
		await create_timer(.05).timeout
# game_speed=0 stops new clock debt, but previously requested ticks and
# transactional plant/workshop boundary work may still be legitimately pending.
# Finish them before the paused render-only invariance baseline; do not cancel
# or silently ignore work. Later quality changes must preserve exact owners.
func await_owner_boundary(scene,seconds:float)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		var life=scene.living
		if life!=null and life.ecology!=null and life.plants!=null and life._at_boundary() and life.focus_job==null and life.tick_target<=life.ecology.tick and life.calendar_target==0 and scene.workshop!=null and scene.workshop.synchronized(scene._current_game_day()):
			return true
		await create_timer(.05).timeout
	return false

func pure(w)->void:
	var locations:Dictionary={}
	for y in range(15,485,4):
		for x in range(5,World.WIDTH,9):
			var ll:Array=w.center(Vector2i(x,y))
			var f:Dictionary=w.sample(ll[0],ll[1],180)
			var kind:="wet" if f.water!="none" else "snow" if f.climate.snow_cover_m>.7 and f.climate.temperature_c>=-12 and f.climate.temperature_c<=-3 else "woodland" if f.climate.snow_cover_m<.01 and f.climate.temperature_c>10 and f.landform.contains("woodland") else "desert" if f.climate.snow_cover_m<.01 and f.climate.temperature_c>15 and f.climate.humidity<.3 and f.biome==6 else ""
			if kind!="" and not locations.has(kind):locations[kind]=ll
			if locations.size()==4:break
		if locations.size()==4:break
	ck(locations.size()==4,"actual dry snow/woodland/desert and wet sites")
	for key in locations.keys():
		var ll:Array=locations[key];w.set_anchor(ll[0],ll[1])
		var start:=Time.get_ticks_usec()
		var base:Dictionary=w.prepare_chunk_data(Vector2i.ZERO,180,true,false)
		var base_us:=Time.get_ticks_usec()-start
		base["ground_coarse_normals"]=w.coarse_ground_normals(w.mesh_from_prepared(base,false))
		start=Time.get_ticks_usec()
		var high:Dictionary=w.prepare_ground_detail(base)
		var high_us:=Time.get_ticks_usec()-start
		if key=="wet":
			ck(base.has_wet_samples and high.is_empty(),"wet terrain leaves existing shore topology intact")
			continue
		ck(not high.is_empty(),"dry site offers high mesh "+key)
		if high.is_empty():continue
		var grid:int=World.GRID*2
		ck(high.ground_vertices.size()==1089 and high.ground_indices.size()==6144,"4 m mesh 1089 vertices, 2048 faces "+key)
		var max_delta:=0.0
		var changed:=0
		for z in range(grid+1):
			for x in range(grid+1):
				var i:= (z>>1)*(World.GRID+1)+(x>>1)
				var h:=z*(grid+1)+x
				var v:Vector3=high.ground_vertices[h]
				var color:Color=high.ground_colors[h]
				var cond:Vector2=high.ground_conditions[h]
				if x%2==0 and z%2==0:
					ck(v==base.ground_vertices[i] and color==base.ground_colors[i] and cond==base.ground_conditions[i],"coarse point exact "+key)
				elif x==0 or x==grid or z==0 or z==grid:
					var next:=i+1 if x%2 else i+World.GRID+1
					var a:Vector3=base.ground_vertices[i];var b:Vector3=base.ground_vertices[next]
					var ac:Color=base.ground_colors[i];var bc:Color=base.ground_colors[next]
					var au:Vector2=base.ground_conditions[i];var bu:Vector2=base.ground_conditions[next]
					ck(v==a.lerp(b,.5) and color==ac.lerp(bc,.5) and cond==au.lerp(bu,.5),"coarse edge midpoint exact "+key)
				else:
					var f:Dictionary=w.local_sample(v.x,v.z,180)
					ck(is_equal_approx(v.y,f.height-w.anchor_height) and color.is_equal_approx(f.surface_color),"authoritative new interior sample "+key)
					# At half-grid sites, the old triangle interpolation is the
					# midpoint of one coarse edge or its b–d diagonal.
					var a_idx:int
					var b_idx:int
					if x%2 and z%2:a_idx=i+1;b_idx=i+World.GRID+1
					elif x%2:a_idx=i;b_idx=i+1
					else:a_idx=i;b_idx=i+World.GRID+1
					var old:float=(base.ground_vertices[a_idx].y+base.ground_vertices[b_idx].y)*.5
					var delta:=absf(v.y-old)
					max_delta=maxf(max_delta,delta)
					if delta>.001:changed+=1
		ck(changed>0,"actually adds geometric relief "+key)
		start=Time.get_ticks_usec()
		var mesh:ArrayMesh=w.mesh_from_prepared(high,false)
		var mesh_us:=Time.get_ticks_usec()-start
		var arrays:=mesh.surface_get_arrays(0)
		ck(arrays[Mesh.ARRAY_INDEX].size()==6144,"actual high ArrayMesh triangles "+key)
		for j in range(arrays[Mesh.ARRAY_VERTEX].size()):
			var v:Vector3=arrays[Mesh.ARRAY_VERTEX][j]
			var x:=roundi(v.x/4.0);var z:=roundi(v.z/4.0)
			if not (x==0 or x==grid or z==0 or z==grid):continue
			var i:=(z>>1)*(World.GRID+1)+(x>>1)
			var normal:Vector3=base.ground_coarse_normals[i]
			if x%2:normal=normal.lerp(base.ground_coarse_normals[i+1],.5).normalized()
			elif z%2:normal=normal.lerp(base.ground_coarse_normals[i+World.GRID+1],.5).normalized()
			ck(normal.distance_to(arrays[Mesh.ARRAY_NORMAL][j])<.002,"retained coarse edge shading "+key)
		measured.append({"site":key,"base_prepare_us":base_us,"detail_prepare_us":high_us,"high_mesh_commit_us":mesh_us,"changed_interior_vertices":changed,"max_old_interpolation_delta_m":max_delta})
func run()->void:
	var w=World.new();ck(w.load_atlas(),"reference atlas")
	if failures>0:quit(1);return
	var ah:String=w.atlas_hash();var eh:String=w.environment_hash()
	pure(w)
	ck(w.atlas_hash()==ah and w.environment_hash()==eh,"pure geometry preserves hashes")
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(World.SEED,false);root.add_child(scene)
	await await_stream(scene,90.0)
	ck(scene.chunks.size()==25 and scene.living.ready_for_life and scene.workshop.ready,"real baseline stream ready")
	if failures>0:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(await await_owner_boundary(scene,45.0),"Paused actual ecology, plants and workshop completed boundary before visual test")
	if failures>0:scene.queue_free();quit(1);return
	# Existing material must be the same shared material, and medium/low
	# must never allocate high terrain. Freeze simulated time for comparison.
	var ecology:String=scene.living.ecology.state_hash()
	var plants:Dictionary=scene.living.plants.snapshot()
	var inventory:Dictionary=scene.workshop.production.snapshot()
	var construction:Dictionary=scene.workshop.construction.snapshot()
	ck(live_count(scene)==0,"balanced initially coarse")
	scene.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60})
	var start:=Time.get_ticks_msec()
	await await_stream(scene,90.0)
	var elapsed:=Time.get_ticks_msec()-start
	var count:=live_count(scene)
	ck(count>0 and count<=9 and scene.terrain_detail_pending.is_empty(),"real high near ring bounded")
	for c:Vector2i in scene.chunks.keys():
		var holder:Node3D=scene.chunks[c];var g:=holder.get_node("TerrainSurface") as MeshInstance3D
		if g.mesh!=holder.get_meta("terrain_base_mesh"):
			ck(scene._terrain_detail_wanted(c) and g.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==6144 and g.material_override==scene.material,"live detailed geometry exact high ring")
	scene.target.x+=World.CHUNK_M*2
	scene._refresh_terrain_detail()
	ck(live_count(scene)<count and live_count(scene)<=9,"moving focus immediately evicts out-of-ring meshes")
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":35})
	ck(live_count(scene)==0 and scene.terrain_detail_pending.is_empty(),"Performance immediately restores original meshes and cancels queued high work")
	scene.set_graphics_preferences({"schema":1,"profile":"balanced","fps_cap":60})
	ck(live_count(scene)==0,"Balanced remains original geometry")
	ck(scene.living.ecology.state_hash()==ecology and scene.living.plants.snapshot()==plants and scene.workshop.production.snapshot()==inventory and scene.workshop.construction.snapshot()==construction,"live quality and local render focus preserve all owners")
	ck(scene.world.atlas_hash()==ah and scene.world.environment_hash()==eh,"live authoritative geography unchanged")
	print("TERRAIN GEOMETRY checks=",checks," failures=",failures," high_chunks=",count," live_high_elapsed_ms=",elapsed," max_live_mesh_apply_ms=",scene.max_terrain_detail_apply_ms," measured=",JSON.stringify(measured))
	scene.queue_free();await process_frame;quit(1 if failures else 0)
