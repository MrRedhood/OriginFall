extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Stream=preload("res://game/scripts/native_chunk_stream.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")

func settle(scene:Node)->bool:
	var deadline:=Time.get_ticks_msec()+12000
	var previous:int=scene.session.chunk_queries
	var max_delta:=0
	# Process the camera-coalesced citizen page and one chunk query per frame.
	while Time.get_ticks_msec()<deadline:
		await process_frame
		var now:int=scene.session.chunk_queries
		max_delta=maxi(max_delta,now-previous);previous=now
		if not scene._camera_view_dirty and scene.terrain_stream.pending.is_empty() and scene._pending_chunk_detail==null:
			ck(max_delta<=1,"bounded camera stream native query/frame")
			ck(scene.terrain_nodes.size()<=Stream.MAX_NODES and scene.terrain_stream.max_resident<=Stream.MAX_NODES,"bounded streamed mesh cache")
			return true
	ck(false,"stream did not settle");return false

func check_chunks(scene:Node)->void:
	for c in scene.terrain_nodes:
		var tile:Node3D=scene.terrain_nodes[c]
		var r:Dictionary=scene.session.chunk(c.x,c.y)
		ck(Stream.valid_chunk(c) and r.ok and tile.get_meta("native_terrain")==int(r.terrain) and tile.get_meta("native_travel_cost")==int(r.travel_cost) and tile.get_meta("native_world_key")==scene.session.world_key,"actual native chunk terrain/travel classification")
		ck(tile.material_override is ShaderMaterial and tile.material_override.get_shader_parameter("detail_texture")!=null,"original native terrain grain material")
		var expected:Vector3=scene.render_position(c*32)+Vector3(1550,-0.1,1550)
		ck(tile.position.is_equal_approx(expected),"render chunk exact native class extent")
func cleanup(path:String):
	var dir:=DirAccess.open(path)
	if dir!=null:
		for file in dir.get_files():dir.remove(file)
func run():
	ck(Session.available(),"actual native canonical extension")
	if failures:quit(1);return
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate()
	root.add_child(scene);await process_frame
	var started:Dictionary=scene.start_world("20261227")
	ck(started.ok and scene.session.last_state.humans==5,"actual canonical start")
	ck(scene.terrain_nodes.size()==4 and scene.terrain_stream.queries==4 and scene.render_origin_cell==Vector2i.ZERO,"bounded initial four native chunks")
	check_chunks(scene)
	var before:Dictionary=scene.session.refresh_state()
	var calls:int=scene.session.chunk_queries
	ck(not scene.session.chunk(625000,0).ok and not scene.session.chunk(-625001,0).ok and scene.session.chunk_queries==calls,"invalid chunk arguments never call native")
	ck(not scene.focus_native_cell(Vector2i(20000000,0)),"invalid native focus rejected")
	ck(not scene.terrain_stream.schedule(Vector3(1e30,0,0),1800.0,3.0) and scene.session.chunk_queries==calls,"malformed render focus cannot create unbounded query")
	# Move the presentation only, then rebase on an adjacent native chunk with
	# at least one shared visible tile. Texture phase must not change.
	ck(scene.focus_native_cell(Vector2i(63,0)),"camera focus near a native chunk edge")
	ck(await settle(scene),"first camera stream settled")
	var phases:Dictionary={}
	for key in scene.terrain_nodes:phases[key]=scene.terrain_nodes[key].material_override.get_shader_parameter("chunk_phase")
	ck(scene.focus_native_cell(Vector2i(65,0)),"camera moves past exact rebase threshold")
	ck(await settle(scene),"rebased stream settled")
	ck(scene.render_origin_cell==Vector2i(64,0) and scene.camera_native_cell()==Vector2i(65,0),"integer render anchor preserves exact camera native coordinate")
	var retained:=0
	for key in phases:
		if scene.terrain_nodes.has(key):
			retained+=1
			ck(scene.terrain_nodes[key].material_override.get_shader_parameter("chunk_phase")==phases[key],"shared native chunk texture phase unchanged by rebase")
	ck(retained>0,"retained overlap across native camera rebase")
	check_chunks(scene)
	scene._camera.size=1800.0
	ck(scene.focus_native_cell(Vector2i(16,16)),"zoomed native camera view")
	ck(await settle(scene),"zoomed terrain stream settled")
	ck(scene.terrain_stream.schedule(scene._camera_focus,1800.0,3.0),"controlled ultrawide viewport aspect policy")
	ck(await settle(scene),"ultrawide native terrain stream settled")
	ck(scene.terrain_nodes.size()>4 and scene.terrain_nodes.size()<=Stream.MAX_NODES,"wide camera streams more than original four without exceeding budget")
	scene._camera.size=220.0
	for cell in [Vector2i(1000000,-1000000),Vector2i(19999999,-20000000),Vector2i(-20000000,19999999),Vector2i(0,0)]:
		ck(scene.focus_native_cell(cell),"actual valid distant native camera focus")
		ck(await settle(scene),"bounded distant camera stream")
		ck(scene.camera_native_cell()==cell,"distant native camera cell preserved exactly")
		check_chunks(scene)
	# Repeated far views exercise both presentation cache and authoritative
	# derived native cache, but must not mutate canonical simulation.
	for i in 35:
		ck(scene.focus_native_cell(Vector2i(1000+i*128,-1000-i*128)),"bounded repeated native pan")
		ck(await settle(scene),"repeated stream settled")
	var after_pans:Dictionary=scene.session.refresh_state()
	ck(after_pans.hash==before.hash and after_pans.day==0,"read-only camera and native chunk queries preserve authoritative hash")
	ck(int(after_pans.loaded_chunks)<=int(after_pans.chunk_cache_limit) and int(after_pans.chunk_cache_limit)>0,"actual native derived chunk cache bounded")
	ck(scene.terrain_stream.failed_queries==0,"no invalid native chunk queries")
	# Return to the true founding region and make an actual voluntary offer.
	ck(scene.focus_native_cell(Vector2i.ZERO),"return to arrival neighbourhood")
	ck(await settle(scene),"arrival page restored")
	ck(scene.select_citizen("1"),"select real Om")
	var suggestion:Dictionary=scene.suggest_selected(Vector2i(0,-33))
	ck(suggestion.ok and suggestion.reply==1,"actual accepted cross-boundary voluntary native destination")
	var expected=[Vector2i(0,-11),Vector2i(0,-22),Vector2i(0,-32),Vector2i(0,-33)]
	for native_cell in expected:
		var r:Dictionary=scene.advance_day(512)
		ck(r.ok and r.pending_days==0,"actual native day advanced")
		ck(await settle(scene),"followed native citizen streamed")
		var actual:Dictionary=scene.session.entity_stats("1")
		ck(actual.ok and Vector2i(int(actual.cell_x),int(actual.cell_y))==native_cell,"real native movement, no invented path")
		ck(scene.rows.has("1") and scene.rows["1"].native_cell==native_cell and scene.camera_native_cell()==native_cell,"same native founder visible and followed across chunks")
	ck(scene.terrain_nodes.has(Vector2i(0,-2)) and int(scene.terrain_nodes[Vector2i(0,-2)].get_meta("native_terrain"))==8,"actual new desert terrain outside initial chunks")
	scene.inspect_chunk_here()
	ck(await settle(scene),"actual completed-day chunk detail")
	var details:Dictionary=scene.chunk_detail
	var exact:Dictionary=scene.session.chunk(0,-2)
	ck(details.ok and exact.ok and int(details.day)==4 and details.available==exact.available and details.capacity==exact.capacity and details.travel_cost==exact.travel_cost and details.terrain==exact.terrain,"actual native stock/capacity and traversal receipt")
	ck(details.storm_inundation==null or Session.Adapter._integer(details.storm_inundation,0,3),"no invented weather proxy")
	var hash_before_save:String=scene.session.refresh_state().hash
	var path:=ProjectSettings.globalize_path("user://native_chunk_stream_test")
	cleanup(path)
	var saved:Dictionary=scene.save_world(path);ck(saved.ok and saved.hash==hash_before_save,"actual native save after crossing")
	# Queue a real pending native day without allowing presentation to resume
	# it; camera movement must not make any native chunk query mid-step.
	var pending:Dictionary=scene.session.step(1,1)
	ck(pending.ok and pending.pending_days>0,"actual pending day for query guard")
	var count_before_pending:int=scene.session.chunk_queries
	ck(scene.focus_native_cell(Vector2i(1000,1000)),"camera may move while native work pending")
	await process_frame;await process_frame;await process_frame
	ck(scene.session.chunk_queries==count_before_pending,"no native chunk calls while native day incomplete")
	var old_key:String=scene.session.world_key
	var loaded:Dictionary=scene.load_world(path)
	ck(loaded.ok and scene.session.last_state.hash==saved.hash and old_key!=scene.session.world_key,"exact native restore and fresh world binding")
	ck(await settle(scene),"restored native chunk stream")
	ck(scene.rows.has("1") and scene.rows["1"].native_cell==Vector2i(0,-33) and scene.camera_native_cell()==Vector2i(0,-33),"restore finds actual displaced founder, no origin reset")
	for tile in scene.terrain_nodes.values():ck(tile.get_meta("native_world_key")==scene.session.world_key,"stale previous-world chunk removed")
	cleanup(path);scene.queue_free();await process_frame;await process_frame
	print("NATIVE_CHUNK_STREAM checks=",checks," failures=",failures," native_cache=",after_pans.loaded_chunks,"/",after_pans.chunk_cache_limit)
	quit(1 if failures else 0)
