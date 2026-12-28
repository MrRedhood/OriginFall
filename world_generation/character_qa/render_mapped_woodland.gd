extends SceneTree
const W=preload("res://native_generated_geographic_preview.tscn")
func _initialize()->void:call_deferred("run")
func prepare(w:Node,wait_day:int=0)->bool:
	var until:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<until:
		if w._geo_worker==null and w.session.last_state.get("day",-1)==wait_day and w.terrain_stream.pending.is_empty() and not w._camera_view_dirty and not w.terrain_nodes.is_empty() and w.decorative_cover.view_snapshot().pending==0:return true
		await process_frame
	return false
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND;root.size=Vector2i(1280,720)
	var w:=W.instantiate();root.add_child(w);current_scene=w
	for i in 4:await process_frame
	var seed:=OS.get_environment("WOODLAND_SEED")
	if seed.is_empty():seed="42891"
	var r:Dictionary=w.start_world(seed,true)
	if not r.ok or not await prepare(w):print("WOODLAND_START_FAILED ",r," ",w.geo_last_result);quit(1);return
	var output:=OS.get_environment("WOODLAND_RENDER")
	var quality:=OS.get_environment("WOODLAND_QUALITY")
	if quality.is_empty():quality="balanced"
	w.set_graphics_preferences({"schema":1,"profile":quality,"fps_cap":60})
	for zoom in [80.0,300.0,900.0,1400.0]:
		w._camera.size=zoom;w.focus_native_cell(Vector2i.ZERO)
		if not await prepare(w):print("WOODLAND_VIEW_TIMEOUT ",zoom);quit(1);return
		for i in 8:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output.path_join("view_%d.png"%zoom))
		var cover:Dictionary=w.decorative_cover.view_snapshot()
		print("WOODLAND_RENDER zoom=",zoom," profile=",quality," count=",cover.instances," triangles=",cover.triangles," batches=",cover.batches," cached=",cover.cached_packs," source=",w.geographic_binding.metadata.source_digest," hash=",w.session.last_state.hash)
	w.queue_free();await process_frame;quit()
