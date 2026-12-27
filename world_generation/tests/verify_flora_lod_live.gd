extends SceneTree
const World=preload("res://planet_world.gd")
const Graphics=preload("res://game/scripts/preview_quality_profiles.gd")
const Pick=preload("res://game/scripts/asset_pick.gd")
var checks:=0
var failures:=0
func expect(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func tri_count(mesh:Mesh)->int:
	var n:=0
	for s in range(mesh.get_surface_count()):
		var a=mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_INDEX]!=null:n+=int(a[Mesh.ARRAY_INDEX].size()/3)
		else:n+=int(a[Mesh.ARRAY_VERTEX].size()/3)
	return n
func _initialize()->void:call_deferred("run")
func wait_settled(scene,timeout_ms:int=120000)->bool:
	var deadline:=Time.get_ticks_msec()+timeout_ms
	while Time.get_ticks_msec()<deadline:
		if scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.chunks.size()==25 and scene.pending.is_empty() and scene.chunk_worker==null and scene.decoration_queue.is_empty() and scene.pack_requests.is_empty() and scene.dirty_chunks.is_empty() and scene._flora_lod_swaps.is_empty() and scene.living._at_boundary():return true
		await create_timer(.05).timeout
	print("LOD settle timeout chunks=",scene.chunks.size()," decorations=",scene.decoration_queue.size()," swaps=",scene._flora_lod_swaps.size()," packs=",scene.pack_requests.size())
	return false
func capture(scene)->Dictionary:
	var rows:Dictionary={}
	var tiers:Dictionary={"R0":0,"R1":0,"R2":0}
	var tris:=0;var count:=0;var pick_rows:Dictionary={};var transforms:=0;var buffered:=0
	for c in scene.chunks:
		for node in scene.chunks[c].get_children():
			if not node is MultiMeshInstance3D or node.is_queued_for_deletion() or not node.has_meta("inspect_items"):continue
			var items:Array=node.get_meta("inspect_items")
			if items.is_empty() or not str(items[0].id).begins_with("PLANT:"):continue
			var mm:MultiMesh=node.multimesh
			if mm==null or mm.mesh==null:continue
			var ids:Array=[]
			for item in items:ids.append(item.id)
			var tier:String=node.get_meta("flora_lod_tier","R1")
			var eligible:bool=node.has_meta("flora_lod_asset")
			var expected:String=scene.flora_lod.select(items[0].asset,scene.graphics_preferences.profile,c,scene._flora_lod_focus,true) if eligible else "R1"
			expect(tier==expected,"Actual live tier "+str(c)+" "+items[0].asset)
			var key:int=node.get_instance_id()
			var triangle_count:int=tri_count(mm.mesh)*mm.instance_count
			rows[key]={"cell":c,"mm":mm.get_instance_id(),"ids":ids,"buffer":mm.buffer,"metadata":items.duplicate(true),"tier":tier,"asset":items[0].asset,"triangles":triangle_count,"instances":mm.instance_count}
			tiers[tier]+=mm.instance_count;tris+=triangle_count;count+=mm.instance_count
			if not mm.buffer.is_empty():buffered+=1
			for i in range(mm.instance_count):
				var xf:Transform3D=mm.get_instance_transform(i)
				if xf.origin!=Vector3.ZERO:transforms+=1
	for row in scene._inspect_candidates():
		if row.kind=="natural" and str(row.id).begins_with("PLANT:"):pick_rows[row.id]=row
	expect(count>0 and pick_rows.size()==count,"Rendered plant cardinality and unique picked candidates")
	if DisplayServer.get_name().to_lower()!="headless":expect(buffered==rows.size() and transforms>0,"Real display renderer supplies actual instance buffers")
	return {"rows":rows,"tiers":tiers,"triangles":tris,"count":count,"picks":pick_rows,"nonzero_transforms":transforms,"buffered_groups":buffered}
func compare(a:Dictionary,b:Dictionary)->void:
	expect(a.rows.size()==b.rows.size() and a.count==b.count and a.picks.size()==b.picks.size(),"Same live plant group and instance counts")
	var picked:=false
	for id in a.rows:
		expect(b.rows.has(id),"Existing node not rebuilt "+str(id))
		if not b.rows.has(id):continue
		var x:Dictionary=a.rows[id];var y:Dictionary=b.rows[id]
		expect(x.mm==y.mm and x.ids==y.ids and x.metadata==y.metadata and x.buffer==y.buffer,"Exact MultiMesh identity / immutable item metadata / available buffer")
		if x.tier!=y.tier and not picked:
			var key:String=x.ids[0]
			var row:Dictionary=b.picks[key]
			var center:Vector3=row.transform*row.bounds.get_center()
			var hit:Dictionary=Pick.nearest(center+Vector3.UP*100,Vector3.DOWN,[row])
			expect(hit.get("id","")==key,"Actual post-swap bounds pick retains exact plant identity")
			picked=true
	for id in a.picks:
		expect(b.picks.has(id) and a.picks[id].transform==b.picks[id].transform,"Exact existing pick transform")
	expect(picked,"At least one real LOD swap")
func summary(snapshot:Dictionary)->Dictionary:
	return {"instances":snapshot.count,"triangles":snapshot.triangles,"tiers":snapshot.tiers,"nodes":snapshot.rows.size(),"nonzero_transforms":snapshot.nonzero_transforms,"buffered_groups":snapshot.buffered_groups}
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline and (scene.living==null or not scene.living.ready_for_life):await create_timer(.05).timeout
	scene.living.game_speed=0
	expect(await wait_settled(scene),"Actual reference 25 chunks and living decorations")
	if failures:scene.queue_free();quit(1);return
	# Actual accepted tree fall uses the existing life stage instead of
	# attaching an optional mature visual to the falling instance.
	scene.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60})
	expect(await wait_settled(scene),"High before actual verified tree fall")
	var wood_before:int=scene.living.ecology.wood_harvested
	scene.living.cut_nearest()
	var until:=Time.get_ticks_msec()+8000
	while scene.living.fall_ids.is_empty() and Time.get_ticks_msec()<until:await create_timer(.03).timeout
	expect(scene.living.ecology.wood_harvested>wood_before and not scene.living.fall_ids.is_empty(),"Real accepted fall in LOD-enabled scene")
	var fall_until:=Time.get_ticks_msec()+3000
	while scene.falling_nodes.is_empty() and Time.get_ticks_msec()<fall_until:await create_timer(.02).timeout
	expect(not scene.falling_nodes.is_empty(),"Actual falling R1 group created")
	for row in scene.falling_nodes:
		if is_instance_valid(row.node):expect(not row.node.has_meta("flora_lod_asset"),"No optional mature LOD on falling lifecycle mesh")
	scene.set_graphics_preferences({"schema":1,"profile":"balanced","fps_cap":60})
	# Genuine selected terrain whose geometric R2s are explicitly checked;
	# don't fabricate scenery or change canonical geography.
	var chosen:Array=[]
	for i in range(scene.world.environment.provinces.size()):
		if scene.world.environment.provinces[i] not in [42,44]:continue
		var p:Array=scene.world.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:Dictionary=scene.world.sample(p[0],p[1],180)
		if sample.water!="none":continue
		var pool:Array=scene.world.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,p[0])
		for number in pool:
			if scene.flora_lod.low_far.has("PLT-%06d"%int(number)):
				chosen=p;break
		if not chosen.is_empty():break
	expect(not chosen.is_empty(),"Actual Ironroot/mistwood habitat with verified geometric tiers")
	if chosen.is_empty():scene.queue_free();quit(1);return
	scene._jump(chosen[0],chosen[1])
	expect(await wait_settled(scene),"Actual alternate 25 chunks")
	var hash_before:String=scene.living.ecology.state_hash()
	var baseline:=capture(scene)
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	var low_deadline:=Time.get_ticks_msec()
	expect(await wait_settled(scene),"Low quality bounded swaps complete")
	var low_ms:int=Time.get_ticks_msec()-low_deadline
	var low:=capture(scene);compare(baseline,low)
	expect(low.tiers.R2>0 and low.triangles<baseline.triangles and low.tiers.R0==0,"Performance profile actually reduces far geometry")
	expect(scene.living.ecology.state_hash()==hash_before,"Quality alone preserves exact authoritative world")
	scene._refresh_vegetation_lod(scene._flora_lod_focus)
	expect(scene._flora_lod_swaps.is_empty(),"Stationary update schedules no LOD work")
	scene.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60})
	var high_deadline:=Time.get_ticks_msec()
	expect(await wait_settled(scene),"High quality bounded swaps complete")
	var high_ms:int=Time.get_ticks_msec()-high_deadline
	var high:=capture(scene);compare(low,high)
	expect(high.tiers.R0>0 and high.tiers.R2==0 and high.triangles>baseline.triangles,"Actual central high detail only")
	expect(scene.living.ecology.state_hash()==hash_before,"High quality preserves exact authoritative world")
	scene.set_graphics_preferences({"schema":1,"profile":"balanced","fps_cap":60})
	expect(await wait_settled(scene),"Balanced return swaps complete")
	var returned:=capture(scene);compare(high,returned)
	expect(returned.triangles==baseline.triangles and returned.tiers==baseline.tiers,"Balanced original geometry restored")
	expect(scene.living.ecology.state_hash()==hash_before,"Round-trip exact authoritative world")
	# Rapid settings changes cannot leave stale queued variants or duplicate
	# nodes. No render frames between these explicit profile updates.
	for profile in ["low","high","balanced"]:
		scene.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":60})
	expect(scene._flora_lod_swaps.size()<=returned.rows.size(),"Bounded deduplicated pending groups after rapid selection")
	expect(await wait_settled(scene),"Rapid final profile settles")
	var rapid:=capture(scene)
	expect(rapid.rows.keys()==returned.rows.keys() and rapid.triangles==returned.triangles and scene.living.ecology.state_hash()==hash_before,"Rapid final balanced profile exact existing groups")
	# Camera-cell pan drives a bounded event update, not per-frame scan.
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	expect(await wait_settled(scene),"Low before pan")
	scene.target.x+=World.CHUNK_M
	scene._schedule();scene._update_camera()
	expect(await wait_settled(scene),"Actual chunk pan and LOD swaps")
	var panned:=capture(scene)
	expect(scene._flora_lod_focus==Vector2i(1,0),"Camera-cell band moved")
	expect(scene._flora_lod_groups.size()<=25 and scene.pack_cache.size()<=8 and scene.pack_requests.size()<=2 and scene.meshes.size()<=48 and scene.wind_cache.size()<=64,"Existing cache and bounded group caps")

	print("FLORA_LOD_LIVE ",JSON.stringify({"checks":checks,"failures":failures,"baseline":summary(baseline),"low":summary(low),"high":summary(high),"returned":summary(returned),"panned":summary(panned),"low_swap_ms":low_ms,"high_swap_ms":high_ms,"quality_state_hash":hash_before,"pack_failures":scene.pack_failures.size(),"optional_missing":scene._flora_lod_missing.size()}))
	scene.queue_free();await process_frame
	quit(1 if failures else 0)
