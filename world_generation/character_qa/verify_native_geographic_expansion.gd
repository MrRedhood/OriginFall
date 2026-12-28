extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Binding=preload("res://game/scripts/originai_local_geographic_binding.gd")
const Expanded=preload("res://game/scripts/originai_expanded_geographic_binding.gd")
const Fixed=preload("res://native_mapped_preview.tscn")
const Generated=preload("res://native_generated_geographic_preview.tscn")
const FIXED_EXPANDED="f2d388323c922940ab6fcbba16f82e3c8ad9dacfc1490461faa14b1bd0155d94"
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func wait_source(scene:Node)->bool:
	var deadline:=Time.get_ticks_msec()+240000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(5)
		if scene._geo_worker==null:return true
	ck(false,"actual geography worker timed out");return false
func settle(scene:Node)->void:
	for i in 80:
		await process_frame
		if scene.terrain_stream.pending.is_empty() and not scene._camera_view_dirty:break
func advance(scene:Node)->void:
	var p:Dictionary=scene.advance_day(32)
	while p.get("ok",false) and int(p.get("pending_days",0))>0:p=scene.advance_day(32)
	ck(p.get("ok",false),"completed real native simulation day")
func run()->void:
	ck(Session.local_expansion_available(),"actual schema2 native ABI available")
	if failures:quit(1);return
	var scene:=Fixed.instantiate();root.add_child(scene);await process_frame
	ck(scene._load_wide_button.is_visible_in_tree() and not scene._load_wide_button.disabled,"expanded save load accessible before new world")
	ck(scene.start_world(Binding.NATIVE_SEED).ok,"native v1 fixed actual source start")
	if not await wait_source(scene) or not scene.geo_last_result.get("ok",false):print(scene.geo_last_result);quit(1);return
	var initial_hash:String=scene.session.last_state.hash
	# Deliberately malformed sample payload for negative-path testing;
	# no class is ever installed from this synthetic invalid request.
	var malformed_rows:Array=[]
	var fake_mask:Dictionary={}
	for x in range(-2,3):
		for y in range(-2,3):
			malformed_rows.append({"x":x,"y":y,"classification":"Forest"})
			fake_mask[Vector2i(x,y)]=true
	var invalid_payload:=JSON.stringify({"schema":2,"parent_sha256":Binding.SOURCE_DIGEST,"chunks":malformed_rows},"",false)
	ck(not scene.session.extend_local(invalid_payload,Binding.SOURCE_DIGEST,invalid_payload.sha256_text(),fake_mask).ok and scene.session.last_state.hash==initial_hash,"native malformed expansion rejected with verified unchanged receipt")
	var partial:Dictionary=scene.session.step(1,1)
	ck(partial.get("ok",false) and int(partial.get("pending_days",0))>0 and not scene.expand_world().ok,"pending day blocks extension")
	await advance(scene)
	var old_state:Dictionary=scene.session.last_state.duplicate(true)
	var old_key:String=scene.session.world_key
	var old_source:String=scene.session.local_terrain_hash
	var pre_stock:Dictionary=scene.session.chunk(0,0)
	var old_residents:Array=[]
	for id in ["1","2","3","4","5"]:old_residents.append(scene.session.entity_stats(id))
	var prior_path:=ProjectSettings.globalize_path("user://expansion_qa_v1")
	var expanded_path:=ProjectSettings.globalize_path("user://expansion_qa_v2")
	ck(scene.save_world(prior_path).ok,"save prior native state independently")
	var prior_manifest:=FileAccess.get_file_as_string(prior_path.path_join(Binding.META_FILE))
	ck(not scene.session.chunk(2,0).ok and not scene.focus_native_cell(Vector2i(80,0)),"v1 outer chart blocked")
	# Cancellation must not install a candidate or modify the active state.
	ck(scene.expand_world().ok,"scheduled actual expansion")
	scene._cancel_verification()
	if not await wait_source(scene):quit(1);return
	ck(scene.session.last_state.hash==old_state.hash and scene.session.local_terrain_hash==old_source,"cancelled extension leaves exact native state")
	var start_ms:=Time.get_ticks_msec()
	ck(scene.expand_world().ok,"scheduled actual expansion again")
	if not await wait_source(scene):quit(1);return
	print("EXPANSION_FIXED_RESULT ",scene.geo_last_result)
	ck(scene.geo_last_result.get("ok",false) and scene.session.local_terrain_schema==2 and scene.session.local_terrain_hash==FIXED_EXPANDED,"native expanded exact fixed actual source")
	if not scene.geo_last_result.get("ok",false):quit(1);return
	ck(scene.session.world_key==old_key and scene.session.last_state.day==old_state.day and scene.session.last_state.humans==old_state.humans and scene.session.last_state.records==old_state.records,"same native world/time/population")
	ck(scene.geographic_binding.metadata.parent_sha256==old_source and scene.geographic_binding.allowed.size()==25 and scene.geographic_binding.metadata.sample_count==25600,"actual exact parent lineage and 25 receipt chunks")
	var new_stock:Dictionary=scene.session.chunk(0,0)
	ck(new_stock.available==pre_stock.available and new_stock.capacity==pre_stock.capacity,"old authoritative native stock and capacities unchanged")
	for i in 5:
		var now:Dictionary=scene.session.entity_stats(str(i+1));var old:Dictionary=old_residents[i]
		ck(now.ok and now.cell_x==old.cell_x and now.cell_y==old.cell_y and now.resources==old.resources,"existing founder identity/location/owned stock preserved")
	var new_chunk:Dictionary=scene.session.chunk(2,0)
	ck(new_chunk.ok and new_chunk.terrain==2 and new_chunk.capacity[2]=="10000","new actual source class uses native capacity only")
	ck(not scene.session.chunk(3,0).ok,"unmapped beyond 16km blocked")
	ck(scene._mapped_relief.snapshot().sample_count==6561 and scene._mapped_relief.mesh(Vector2i(2,0))!=null,"new 81x81 actual relief and valid outer mesh")
	ck(scene.focus_native_cell(Vector2i(80,0),false),"camera navigates actual expanded region")
	await settle(scene)
	ck(scene.terrain_nodes.size()<=9 and scene.terrain_stream.failed_queries==0,"bounded normal camera streaming")
	ck(scene.open_regional_map() and scene.regional_map.side_count()==9,"actual wider context map")
	scene.regional_map.close_map()
	ck(not scene.expand_world().ok and not scene.focus_native_cell(Vector2i(96,0)),"one expansion only and camera remains bounded")
	var expanded_hash:String=scene.session.last_state.hash
	ck(scene.save_world(expanded_path).ok and scene.geographic_binding.verify_directory(expanded_path),"expanded native checkpoint and exact separate sidecar")
	ck(FileAccess.get_file_as_string(prior_path.path_join(Binding.META_FILE))==prior_manifest,"prior v1 checkpoint untouched")
	ck(not scene.save_world(prior_path).ok,"expanded cannot replace prior v1 identity")
	var prior:=Session.new()
	var old_approved:=Binding.approved()
	ck(prior.load_local_checkpoint(prior_path.path_join("native"),old_source,old_approved.allowed).ok and prior.last_state.hash==old_state.hash,"original v1 still resumes exactly")
	var wrong:=Session.new()
	ck(not wrong.load_local_checkpoint(expanded_path.path_join("native"),old_source,old_approved.allowed).ok,"wrong source refuses expanded checkpoint")
	ck(scene.load_expanded_world(expanded_path).ok,"expanded checkpoint independently verifies actual source")
	if not await wait_source(scene):quit(1);return
	ck(scene.geo_last_result.get("ok",false) and scene.session.last_state.hash==expanded_hash and scene.session.local_terrain_hash==FIXED_EXPANDED and scene.session.world_key!=old_key,"expanded exact native restore")
	print("EXPANSION_FIXED_CHECKPOINT verification_ms=",Time.get_ticks_msec()-start_ms," state=",expanded_hash," source=",FIXED_EXPANDED)
	scene.queue_free();await process_frame;await process_frame
	# Actual seeded source (distinct selection); no fabricated source or raw game stock.
	var seeded:=Generated.instantiate();root.add_child(seeded);await process_frame
	ck(seeded.start_world("-72931").ok,"actual generated source negative seed")
	if not await wait_source(seeded) or not seeded.geo_last_result.get("ok",false):print(seeded.geo_last_result);quit(1);return
	var seeded_old:String=seeded.session.local_terrain_hash
	ck(seeded.expand_world().ok,"actual generated source explicit expansion")
	if not await wait_source(seeded):quit(1);return
	ck(seeded.geo_last_result.get("ok",false) and seeded.session.local_terrain_schema==2 and seeded.geographic_binding.metadata.parent_sha256==seeded_old and seeded.geographic_binding.metadata.planet_seed=="-72931" and seeded.session.local_terrain_hash=="2e71908f66c404eb5d8ab8accda8b924b7fc2a0f561ac1458cc28f26d2f09e49","actual distinct generated source lineage")
	print("EXPANSION_SEEDED_RESULT ",seeded.geo_last_result," source=",seeded.session.local_terrain_hash)
	seeded.queue_free();await process_frame;await process_frame
	print("NATIVE_GEOGRAPHIC_EXPANSION checks=",checks," failures=",failures);quit(1 if failures else 0)
