extends SceneTree
const Scene=preload("res://native_generated_geographic_preview.tscn")
const Ordinary=preload("res://native_canonical_preview.tscn")
func _initialize()->void:call_deferred("run")
func wait_ready(w:Node,mapped:bool)->bool:
	var until:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<until:
		if (not mapped or w._geo_worker==null) and w.session.last_state.get("day",-1)==0 and w.terrain_stream.pending.is_empty() and not w._camera_view_dirty and not w.terrain_nodes.is_empty() and w.decorative_cover.view_snapshot().pending==0:
			for _i in 6:await process_frame
			return true
		await process_frame
	return false
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND;root.size=Vector2i(1280,720)
	var mapped:=OS.get_environment("GROUND_MAPPED")!="0"
	var w:=Scene.instantiate() if mapped else Ordinary.instantiate();root.add_child(w);current_scene=w
	for _i in 3:await process_frame
	var seed:=OS.get_environment("GROUND_SEED")
	if seed.is_empty():seed="42891"
	var out:=OS.get_environment("GROUND_RENDER")
	if not w.start_world(seed).ok or not await wait_ready(w,mapped):print("GROUND_START_FAILURE");quit(1);return
	for profile in ["high","balanced","low"]:
		w.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":60})
		for zoom in ([8.0,24.0,80.0,220.0,900.0] if profile=="high" else [24.0,220.0]):
			w._camera.size=zoom;w.focus_native_cell(Vector2i(4,-3))
			if not await wait_ready(w,mapped):print("GROUND_CAMERA_FAILURE");quit(1);return
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%d.png"%[profile,zoom]))
			print("GROUND_RENDER seed=",seed," mapped=",mapped," profile=",profile," zoom=",zoom," draws=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," tris=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," hash=",w.session.last_state.hash," tiles=",w.terrain_nodes.size())
	w.queue_free();await process_frame;quit()
