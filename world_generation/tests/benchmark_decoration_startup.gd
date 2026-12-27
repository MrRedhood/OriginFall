extends SceneTree
class InstrumentedPreview:
	extends "res://planet_preview.gd"
	var durations:Array[int]=[]
	var preview_process_times:Array[int]=[]
	var multi_latency:Array[int]=[]
	var long_decoration_calls:Array=[]
	var preview_max_context:Dictionary={}
	var queue_drain_per_call:Array[int]=[]
	var max_tickets:=0
	var max_pack_cache:=0
	var max_wind_cache:=0
	func _process(delta:float)->void:
		var t:=Time.get_ticks_usec()
		var worker_before:bool=worker!=null
		var chunks_before:=chunks.size()
		var d_before:=durations.size()
		super._process(delta)
		var elapsed:=Time.get_ticks_usec()-t
		preview_process_times.append(elapsed)
		if elapsed>int(preview_max_context.get("elapsed_us",0)):
			preview_max_context={"elapsed_us":elapsed,"decoration_us":durations.back() if durations.size()!=d_before else 0,"world_worker_before":worker_before,"world_worker_after":worker!=null,"chunks_added":chunks.size()-chunks_before,"scene_ready":not world.atlas.is_empty()}
	func _process_decorations()->void:
		var before:=decoration_queue.size()
		var tickets_before:=pack_requests.size()
		var cache_before:=pack_cache.size()
		var wind_before:=wind_cache.size()
		var t:=Time.get_ticks_usec()
		super._process_decorations()
		var elapsed:=Time.get_ticks_usec()-t
		var drained:=maxi(0,before-decoration_queue.size())
		durations.append(elapsed)
		queue_drain_per_call.append(drained)
		if drained>=2:multi_latency.append(elapsed)
		if elapsed>=2000:long_decoration_calls.append({"elapsed_us":elapsed,"drained":drained,"tickets_before":tickets_before,"tickets_after":pack_requests.size(),"pack_cache_before":cache_before,"pack_cache_after":pack_cache.size(),"wind_cache_before":wind_before,"wind_cache_after":wind_cache.size()})
		max_tickets=maxi(max_tickets,pack_requests.size())
		max_pack_cache=maxi(max_pack_cache,pack_cache.size())
		max_wind_cache=maxi(max_wind_cache,wind_cache.size())

func _initialize()->void:call_deferred("run")
func quantile(data:Array[int],q:float)->int:
	var copy:=data.duplicate();copy.sort()
	return copy[mini(copy.size()-1,maxi(0,ceili(copy.size()*q)-1))] if not copy.is_empty() else 0
func latency(data:Array[int])->Dictionary:
	var result={"calls":data.size(),"p50_us":quantile(data,.5),"p95_us":quantile(data,.95),"p99_us":quantile(data,.99),"max_us":data.max() if not data.is_empty() else 0,"over2ms":0,"over8ms":0,"over16ms":0,"total_us":0}
	for x in data:
		result.total_us+=x
		if x>2000:result.over2ms+=1
		if x>8000:result.over8ms+=1
		if x>16000:result.over16ms+=1
	return result
func capture(scene)->Dictionary:
	var nodes:=0
	var instances:=0
	var ids:Dictionary={}
	var groups:Array[String]=[]
	var tiers:Dictionary={}
	for cell in scene.chunks:
		for node in scene.chunks[cell].get_children():
			if not node is MultiMeshInstance3D or not node.has_meta("inspect_items") or node.is_queued_for_deletion():continue
			nodes+=1
			var n:MultiMesh=node.multimesh
			instances+=n.instance_count
			var items:Array=node.get_meta("inspect_items")
			var group_ids:Array[String]=[]
			for item in items:
				if ids.has(str(item.id)):push_error("duplicate rendered ID")
				ids[str(item.id)]=true
				group_ids.append(str(item.id))
			group_ids.sort()
			var tier:String=node.get_meta("flora_lod_tier","R1")
			tiers[tier]=int(tiers.get(tier,0))+n.instance_count
			groups.append(str(cell)+":"+tier+":"+str(items[0].asset)+":"+JSON.stringify(group_ids))
	groups.sort()
	return {"groups":nodes,"instances":instances,"unique_ids":ids.size(),"tiers":tiers,"groups_hash":JSON.stringify(groups).sha256_text()}
func run()->void:
	# Exact same seed, assets, graphical preference and authoritative clock state.
	var scene:=InstrumentedPreview.new()
	scene.set_requested_world(20261227,false)
	var profile:=OS.get_environment("DECORATION_BENCH_PROFILE")
	if profile.is_empty():profile="balanced"
	var cap:=int(OS.get_environment("DECORATION_BENCH_CAP"))
	if cap==0:cap=60
	scene.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":cap})
	var t0:=Time.get_ticks_usec()
	root.add_child(scene)
	scene.living.game_speed=0.0
	var deadline:=t0+180000000
	var chunks_at:=-1
	var animals_at:=-1
	var world_at:=-1
	var settled:=false
	var frame_durations:Array[int]=[]
	var last:=t0
	while Time.get_ticks_usec()<deadline:
		await process_frame
		var now:=Time.get_ticks_usec()
		frame_durations.append(now-last);last=now
		if scene.worker==null and not scene.world.atlas.is_empty() and world_at<0:world_at=now-t0
		if scene.chunks.size()==25 and scene.chunk_worker==null and scene.pending.is_empty() and chunks_at<0:chunks_at=now-t0
		if scene.living.placed_animals>0 and animals_at<0:animals_at=now-t0
		if world_at>=0 and chunks_at>=0 and animals_at>=0 and scene.living.ready_for_life and scene.living.focus_job==null and scene.decoration_queue.is_empty() and scene.pack_requests.is_empty() and scene.dirty_chunks.is_empty() and scene._flora_lod_swaps.is_empty() and scene.living._at_boundary():
			settled=true;break
	var elapsed:=Time.get_ticks_usec()-t0
	if not settled:
		print("DECORATION_BENCH TIMEOUT chunks=",scene.chunks.size()," animals=",scene.living.placed_animals," pending=",scene.decoration_queue.size()," packs=",scene.pack_requests.size())
		scene.queue_free();await process_frame;quit(1);return
	var visible:=capture(scene)
	var hashes={"atlas":scene.world.atlas_hash(),"environment":scene.world.environment_hash(),"ecology":scene.living.ecology.state_hash(),"plants":JSON.stringify(scene.living.plants.snapshot()).sha256_text(),"stock":JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"construction":JSON.stringify(scene.workshop.construction.snapshot()).sha256_text()}
	var count_multi:=0
	for n in scene.queue_drain_per_call:
		if n>=2:count_multi+=1
	var result={"variant":OS.get_environment("DECORATION_BENCH_VARIANT"),"world_ready_us":world_at,"chunks_ready_us":chunks_at,"animals_ready_us":animals_at,"settled_us":elapsed,
		"profile":profile,"fps_cap":Engine.max_fps,"tick":scene.living.ecology.tick,"animal_entities":scene.living.ecology.entities.size(),"rendered_animals":scene.living.placed_animals,"plant_entities":scene.living.plants.plants.size(),
		"visible":visible,"hashes":hashes,"decoration_calls":latency(scene.durations),"batched_calls":latency(scene.multi_latency),"long_decoration_calls":scene.long_decoration_calls,"preview_process_calls":latency(scene.preview_process_times),"preview_max_context":scene.preview_max_context,"process_frame_intervals":latency(frame_durations),
		"multi_drained_calls":count_multi,"max_queue_drain_per_call":scene.queue_drain_per_call.max(),"max_pack_tickets":scene.max_tickets,"max_pack_cache":scene.max_pack_cache,"max_wind_cache":scene.max_wind_cache,
		"max_single_operation_ms":scene.max_decoration_apply_ms,"max_chunk_apply_ms":scene.max_chunk_apply_ms,"pack_failures":scene.pack_failures.size()}
	print("DECORATION_BENCH "+JSON.stringify(result))
	var ok:bool=scene.living.ecology.tick==0 and visible.instances==visible.unique_ids and scene.pack_failures.is_empty() and scene.max_tickets<=2 and scene.max_pack_cache<=8 and scene.max_wind_cache<=64
	scene.queue_free();await process_frame;quit(0 if ok else 1)
