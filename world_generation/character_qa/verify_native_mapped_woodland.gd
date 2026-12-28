extends SceneTree
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const Layout=preload("res://game/scripts/native_mapped_woodland_layout.gd")
const Cover=preload("res://game/scripts/native_decorative_cover.gd")
const W=preload("res://native_generated_geographic_preview.tscn")
var checks:=0
var failures:=0
var peak_instances:={"low":0,"balanced":0,"high":0}
var peak_triangles:={"low":0,"balanced":0,"high":0}
var peak_attempts:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func wait_ready(w:Node,day:int=0)->bool:
	var until:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<until:
		if w._geo_worker==null and w.session.last_state.get("day",-1)==day and w.terrain_stream.pending.is_empty() and not w._camera_view_dirty and not w.terrain_nodes.is_empty() and w.decorative_cover.view_snapshot().pending==0:return true
		await process_frame;OS.delay_msec(2)
	return false
func fingerprint(snapshot:Dictionary)->Array:
	var keys:Array=[]
	for r in snapshot.rows:keys.append("%s:%s:%s:%s:%s"%[r.cell,r.kind,r.offset,r.yaw,r.scale])
	keys.sort()
	return keys

func verify_source(seed:String)->Dictionary:
	# Independent source regeneration and exact provenance mask at all vertices.
	var result:=Relief.enrich(Generated.generate.bind(seed,Generated.Cancellation.new()))
	ck(result.ok,"actual generated source "+seed)
	if not result.ok:return {}
	var relief:=Relief.new()
	ck(relief.bind(result,result.digest),"actual source relief and woodland bind")
	var planet:RefCounted=result.planet
	var r:Dictionary=result.receipt
	var lat:=float(r.latitude_prad)/Generated.Frame.PICORAD;var lon:=float(r.longitude_prad)/Generated.Frame.PICORAD
	for z in Relief.SIDE:
		for x in Relief.SIDE:
			var p:Array[float]=planet.geodesic(lat,lon,float(Relief.MIN_M+x*Relief.STEP)-50.0,-(float(Relief.MIN_M+z*Relief.STEP)-50.0))
			var s:Dictionary=planet.sample(p[0],p[1],0)
			var mask:=0
			if s.water=="none" and s.biome in [1,2,3]:
				mask=1
				if int(s.forest_id)>0:mask|=2
				if int(s.biome)==3:mask|=4
				for model in s.vegetation_pool:
					mask|=int({147:8,149:16,155:32,156:64}.get(model,0))
			ck(relief.woodland_vertex(x,z)==mask,"independent dry biome/named/pool mask")
	var bad:=result.duplicate(true);bad.presentation_relief.woodland.resize(3)
	ck(not Relief.new().bind(bad,result.digest),"reject malformed source mask")
	bad.clear()
	var info:=relief.woodland_snapshot()
	print("WOODLAND_SOURCE seed=",seed," ",info," height=",relief.snapshot().grid_sha256)
	ck(info.forest_vertices>0,"actual source wooded")
	var chunks:Dictionary={}
	for row in r.chunks:chunks[Vector2i(int(row.x),int(row.y))]=2 if row.classification=="Forest" else 1
	result.clear();planet=null
	return {"relief":relief,"info":info,"chunks":chunks}

func verify_layout(w:Node,profile:String,band:int)->Dictionary:
	var snapshot:Dictionary=w.decorative_cover.view_snapshot()
	var stats:Dictionary=snapshot.mapped_woodland
	var q:Dictionary=Layout.QUALITY[profile]
	ck(snapshot.profile==profile and stats.band==band,"actual mapped quality/band")
	ck(snapshot.pending==0 and snapshot.failed.is_empty() and snapshot.instances<=q.instances and snapshot.triangles<=q.triangles and snapshot.cached_packs<=4 and snapshot.batches<=11,"strict mapped caps and shared pack cache")
	ck(stats.near+stats.far+stats.ground==snapshot.instances and stats.near<=q.near and stats.ground<=q.ground,"actual R1/R2/ground counts")
	ck(stats.checked_cells<=Layout.MAX_CELLS and stats.attempts<=q.attempts and stats.work_peak<=q.work and snapshot.mapped_work_peak<=Layout.WORK_PER_FRAME,"bounded resumable source cell and candidate work")
	peak_instances[profile]=maxi(peak_instances[profile],snapshot.instances);peak_triangles[profile]=maxi(peak_triangles[profile],snapshot.triangles);peak_attempts=maxi(peak_attempts,int(stats.attempts))
	var occupied:Dictionary={}
	var forest_cells:Dictionary={}
	var actual_tris:=0
	for row in snapshot.rows:
		var actual_cell:Vector2i=row.cell
		var tile_coord:=Cover.chunk_of(actual_cell)
		ck(w.terrain_nodes.has(tile_coord) and w.terrain_nodes[tile_coord].get_meta("native_world_key")==w.session.world_key and int(w.terrain_nodes[tile_coord].get_meta("native_terrain"))==int(row.terrain),"only actual resident native chunk classes")
		var p:Vector3=row.position
		ck(absf(p.y-w.presentation_ground_height(p.x,p.z))<0.0001,"display transform follows exact relief")
		ck(row.offset.x>0 and row.offset.x<100 and row.offset.y>0 and row.offset.y<100,"bounded cell offset")
		if row.has("tier"):
			var mask:int=w._mapped_relief.woodland_at(float(actual_cell.x)*100+row.offset.x,float(actual_cell.y)*100+row.offset.y)
			ck((mask&Layout.FOREST)!=0 and row.terrain==2 and row.visual_only and row.offset.distance_squared_to(Vector2(50,50))>=Layout.CLEARANCE_M*Layout.CLEARANCE_M,"source dry forest and kept-open cell centre")
			ck(row.source_named_forest==bool(mask&Layout.NAMED),"source named-forest membership truthful")
			var stem:String=str(row.kind).trim_suffix("_far")
			var actual_pool:bool=(mask&120)!=0
			ck(row.source_pool_match==actual_pool and (not actual_pool or (mask&int(Layout.MASKS[stem]))!=0),"actual compatible model mask or explicitly representative fallback")
			var key:="[%s,%s]"%[row.cell,row.offset]
			ck(not occupied.has(key),"no duplicated tree slot")
			occupied[key]=true;forest_cells[row.cell]=true
			var cost:int=Layout.R1_COST[stem] if row.tier=="R1" else 6
			actual_tris+=cost
			ck(row.tier in ["R1","R2"],"only original checked R1/R2 tiers")
		else:actual_tris+=Cover.ART[row.kind].triangles
	ck(actual_tris==snapshot.triangles,"exact triangle accounting")
	for node in w.decorative_cover.get_children():
		if not node is MultiMeshInstance3D:continue
		ck(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and node.get_meta("mapped_woodland_visual_only") and node.get_meta("decorative_cover_only") and node.multimesh.instance_count>0,"all actual delegated batches visual-only and no shadows")
		ck(node.find_children("*","CollisionObject3D",true,false).is_empty(),"no interactive tree colliders")
		if str(node.get_meta("kind")).ends_with("_far"):
			for i in node.multimesh.mesh.get_surface_count():
				var material:Material=node.multimesh.mesh.surface_get_material(i)
				ck(material is BaseMaterial3D and material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"original authored far cards use unlit texture without extra lighting")
	print("WOODLAND_LAYOUT profile=",profile," band=",band," near=",stats.near," far=",stats.far," ground=",stats.ground," cells=",forest_cells.size()," triangles=",snapshot.triangles," attempts=",stats.attempts," radius=",stats.radius)
	return {"snapshot":snapshot,"forest_cells":forest_cells}

func run()->void:
	# Pure source at positive and negative exact signed seeds.
	var source:=verify_source("42891")
	if source.is_empty():quit(1);return
	var alternate:=verify_source("-72931")
	if alternate.is_empty():quit(1);return
	var same:Dictionary=source.info
	# Actual negative source, real class map, stress wider camera; no
	# scene or synthetic native entities. Compare complete deterministic
	# layout twice and independently validate every tree mask.
	var alt_relief:RefCounted=alternate.relief
	for profile in ["low","balanced","high"]:
		for band in range(5):
			var t:=Time.get_ticks_usec()
			var plan:=Layout.plan(alternate.chunks,Vector2i.ZERO,profile,band,3,alt_relief)
			var elapsed:=Time.get_ticks_usec()-t
			var q:Dictionary=Layout.QUALITY[profile]
			var compare:=Layout.plan(alternate.chunks,Vector2i.ZERO,profile,band,3,alt_relief,97)
			ck(plan.work_peak<=Layout.WORK_PER_FRAME and compare.work_peak<=97 and plan.pumps>0 and compare.pumps>0,"fixed planner work caps across budget sizes")
			var a:=plan.duplicate();var b:=compare.duplicate()
			for key in ["work_peak","pumps"]:a.erase(key);b.erase(key)
			ck(a==b,"actual negative source deterministic layout across permitted work budgets")
			ck(plan.instances<=q.instances and plan.triangles<=q.triangles and plan.attempts<=q.attempts and plan.checked_cells<=Layout.MAX_CELLS,"actual negative wide source bounded")
			var seen:Dictionary={}
			for rows in plan.wanted.values():
				for row in rows:
					var mask:int=alt_relief.woodland_at(float(row.cell.x)*100.0+row.offset.x,float(row.cell.y)*100.0+row.offset.y)
					var stem:String=str(row.kind).trim_suffix("_far")
					ck((mask&Layout.FOREST)!=0 and (mask&int(Layout.MASKS[stem]))!=0 and row.source_pool_match,"actual negative source pool and eligible woodland")
					var slot:="[%s,%s]"%[row.cell,row.offset]
					ck(not seen.has(slot),"negative source no duplicate tree slots");seen[slot]=true
			print("WOODLAND_LAYOUT_HOST_US seed=-72931 profile=",profile," band=",band," us=",elapsed," count=",plan.instances)
	alt_relief=null;alternate.clear();source.clear()
	var w:=W.instantiate();root.add_child(w);await process_frame
	ck(w.start_world("42891",true).ok and await wait_ready(w),"actual mapped local scene")
	if w.session.last_state.is_empty():print(w.geo_last_result);w.queue_free();quit(1);return
	ck(w._mapped_relief.woodland_snapshot()==same,"scene independently reproduces actual source mask")
	var owner_hash:String=w.session.last_state.hash
	var original:Dictionary={}
	for profile in ["low","balanced","high"]:
		w.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":60})
		for z in [80.0,300.0,900.0,1800.0]:
			w._camera.size=z;w.focus_native_cell(Vector2i.ZERO)
			ck(await wait_ready(w),"settled actual woodland view")
			var band:int=Layout.view_context(Vector2i.ZERO,z,root.get_visible_rect().size.x/maxf(1.0,root.get_visible_rect().size.y))[1]
			var info:=verify_layout(w,profile,band)
			if z==80.0:ck(info.snapshot.mapped_woodland.near>0 and info.snapshot.mapped_woodland.far==0,"actual near R1 present without unnecessary far trees")
			if z>=900.0:
				ck(info.snapshot.mapped_woodland.far>0 and info.snapshot.mapped_woodland.near==0 and info.forest_cells.size()>25,"broad view uses far original cutouts across more than old 25 cells")
			if profile=="balanced" and z==300.0:original=info.snapshot
		ck(w.session.refresh_state().hash==owner_hash,"all visual quality/zoom operations preserve native hash")
	w.set_graphics_preferences({"schema":1,"profile":"balanced","fps_cap":60});w._camera.size=300.0;w.focus_native_cell(Vector2i.ZERO)
	ck(await wait_ready(w),"restore view");ck(fingerprint(w.decorative_cover.view_snapshot())==fingerprint(original),"quality/zoom restore same tree slots")
	# Idle and within-band zoom do not rebuild; native query counter unchanged.
	var rebuilds:int=w.decorative_cover.view_snapshot().rebuilds;var calls:int=w.cover_schedule_calls
	var queries:int=w.session.chunk_queries
	w._camera.size=290.0;w.focus_native_cell(Vector2i.ZERO)
	for i in 8:await process_frame
	ck(w.decorative_cover.view_snapshot().rebuilds==rebuilds and w.cover_schedule_calls==calls and w.session.chunk_queries==queries,"same view band/focus does not reallocate or query")
	# Actual map modal and inspect culling remain consistent.
	ck(w.open_regional_map() and not w.decorative_cover.visible,"regional map disables local woodland")
	w.regional_map.close_map();await process_frame
	ck(w.decorative_cover.visible,"return local woodland")
	w._camera.size=8;w.inspect_close=true;w.focus_native_cell(Vector2i.ZERO)
	ck(await wait_ready(w),"actual close inspector settles woodland")
	for i in 40:await process_frame
	ck(w.decorative_cover.culling_snapshot().max_examined_per_frame<=Cover.CULL_SCAN_PER_FRAME,"existing conservative cull work cap")
	w.inspect_close=false
	w._camera.size=300;w.focus_native_cell(Vector2i.ZERO);ck(await wait_ready(w),"return close band")
	ck(fingerprint(w.decorative_cover.view_snapshot())==fingerprint(original),"inspection does not move trees")
	# Real mapped save/load produces same geometry with different runtime key.
	var dir:=ProjectSettings.globalize_path("user://mapped_woodland_qa")
	var save:Dictionary=w.save_world(dir);ck(save.ok and save.hash==owner_hash,"actual native save no cover data")
	# While an actual native day is incomplete, do not advance the pending
	# cosmetic plan. A paused map also suppresses this deferred layout work.
	w._camera.size=1800;w.focus_native_cell(Vector2i.ZERO);w._schedule_cover()
	var pending_job:Dictionary=w.decorative_cover.view_snapshot().mapped_plan_progress
	ck(not pending_job.is_empty(),"real pending broad woodland job")
	ck(w.open_regional_map(),"open map with pending decorative job")
	for i in 4:await process_frame
	ck(w.decorative_cover.view_snapshot().mapped_plan_progress==pending_job,"map-hidden cosmetic job suspended")
	w.regional_map.close_map()
	var pending:Dictionary=w.session.step(1,1)
	ck(pending.ok and pending.pending_days>0,"actual pending native owner work")
	for i in 4:await process_frame
	ck(w.decorative_cover.view_snapshot().mapped_plan_progress==pending_job,"pending native day does not advance cosmetic planning")
	ck(w.load_world(dir).ok and await wait_ready(w),"actual source revalidated on restore")
	w._camera.size=300.0;w.focus_native_cell(Vector2i.ZERO);ck(await wait_ready(w),"restore exact mapped camera")
	ck(w._mapped_relief.woodland_snapshot()==same and fingerprint(w.decorative_cover.view_snapshot())==fingerprint(original) and w.session.last_state.hash==owner_hash,"same source, layout and state after load")
	print("NATIVE_MAPPED_WOODLAND checks=",checks," failures=",failures," peak_instances=",peak_instances," peak_triangles=",peak_triangles," max_attempts=",peak_attempts," hash=",owner_hash)
	w.queue_free();await process_frame;quit(1 if failures else 0)
