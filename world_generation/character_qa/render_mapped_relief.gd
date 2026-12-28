extends SceneTree
const Generated=preload("res://native_generated_geographic_preview.tscn")
func _initialize()->void:call_deferred("run")
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND;root.size=Vector2i(1280,720)
	var w:=Generated.instantiate();root.add_child(w);current_scene=w
	for i in 10:await process_frame
	var r:Dictionary=w.start_world("42891",true)
	if not r.ok:print(r);quit(1);return
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		if w._geo_worker==null and w.session.last_state.get("day",-1)==0 and w.terrain_stream.pending.is_empty() and not w.terrain_nodes.is_empty():break
		await process_frame
	if w.session.last_state.is_empty():print("No generated world");quit(1);return
	var dir:=OS.get_environment("RELIEF_RENDER")
	for size in [1400.0,300.0]:
		w._camera.size=size;w.focus_native_cell(Vector2i(0,0))
		for i in 120:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("view_%d.png"%size))
	print("RELIEF_RENDER day=",w.session.last_state.day," hash=",w.session.last_state.hash," source=",w.geographic_binding.metadata.source_digest," chunks=",w.terrain_nodes.size())
	w.queue_free();await process_frame;quit()
