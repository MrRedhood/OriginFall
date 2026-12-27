extends SceneTree
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	var initial_deadline:=Time.get_ticks_msec()+120000
	while scene.worker!=null and Time.get_ticks_msec()<initial_deadline:
		await process_frame
	if scene.worker!=null or scene.world.atlas.is_empty():
		push_error("initial reference world preparation failed");quit(1);return
	var old_seed:int=scene.world.world_seed
	# Use the same button path as the user-facing preview.
	scene.new_button.pressed.emit()
	var deadline:=Time.get_ticks_msec()+120000
	while scene.worker!=null and Time.get_ticks_msec()<deadline:
		await process_frame
	if scene.worker!=null or scene.world.world_seed==old_seed:
		push_error("new planet UI did not switch geography");quit(1);return
	var stream_deadline:=Time.get_ticks_msec()+60000
	while (scene.chunks.size()<25 or not scene.decoration_queue.is_empty() or not scene.pack_requests.is_empty()) and Time.get_ticks_msec()<stream_deadline:
		await create_timer(.05).timeout
	var count:=[0,0,0,0]
	for i in range(0,scene.world.atlas.size(),8):count[scene.world.atlas[i]]+=1
	if count!=[375000,25000,35000,65000] or scene.chunks.size()!=25 or not scene.decoration_queue.is_empty() or not scene.pack_requests.is_empty():
		push_error("UI seed or chunk budget");quit(1);return
	print("PREVIEW PASS seed=",scene.world.world_seed," chunks=",scene.chunks.size()," atlas=",scene.world.atlas_hash()," peak_main_apply_ms=",scene.max_chunk_apply_ms," peak_decoration_apply_ms=",scene.max_decoration_apply_ms," missing_packs=",scene.pack_failures.size())
	scene.queue_free();quit()
