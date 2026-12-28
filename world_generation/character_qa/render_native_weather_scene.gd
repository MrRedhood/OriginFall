extends SceneTree
const Scene=preload("res://native_canonical_preview.tscn")
const Mapped=preload("res://native_generated_geographic_preview.tscn")
func _initialize()->void:call_deferred("run")
func wait_ready(w:Node,mapped:bool)->bool:
	var until:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<until:
		if (not mapped or w._geo_worker==null) and w.session.last_state.get("day",-1)==0 and w.terrain_stream.pending.is_empty() and not w._camera_view_dirty and not w.terrain_nodes.is_empty() and w.decorative_cover.view_snapshot().pending==0:
			for _i in 8:await process_frame
			return true
		await process_frame
	return false
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND;root.size=Vector2i(1280,720)
	var mapped:=OS.get_environment("WEATHER_MAPPED")=="1"
	var w:=Mapped.instantiate() if mapped else Scene.instantiate();root.add_child(w);current_scene=w
	for _i in 3:await process_frame
	var seed:=OS.get_environment("WEATHER_SEED")
	if seed.is_empty():seed="12"
	var output:=OS.get_environment("WEATHER_RENDER")
	var baseline:=OS.get_environment("WEATHER_BASELINE")=="1"
	if not w.start_world(seed).ok or not await wait_ready(w,mapped):print("WEATHER_START_FAILURE");quit(1);return
	w.set_graphics_preferences({"schema":1,"profile":"balanced","fps_cap":60})
	for zoom in [80.0,220.0,900.0]:
		w._camera.size=zoom;w.focus_native_cell(Vector2i.ZERO)
		if not await wait_ready(w,mapped):print("WEATHER_CAMERA_FAILURE");quit(1);return
		var receipt:Dictionary={} if baseline else w.native_weather.receipt
		if not baseline and receipt.is_empty():print("WEATHER_NATIVE_RECEIPT_MISSING");quit(1);return
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output.path_join("view_%d.png"%zoom))
		var count:=0 if baseline or not is_instance_valid(w.native_weather.effects.particles) else int(w.native_weather.effects.particles.multimesh.visible_instance_count)
		print("WEATHER_RENDER seed=",seed," mapped=",mapped," baseline=",baseline," zoom=",zoom," particles=",count," receipt=",receipt," draws=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," tris=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," hash=",w.session.last_state.hash)
		# Actual backend optical isolation: same authoritative receipt/light/
		# fog and camera, only the already-visible precipitation batch hidden
		# for one QA capture. No simulated weather state is changed.
		if count>0:
			w.native_weather.effects.particles.hide()
			for _i in 3:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output.path_join("view_%d_particles_hidden.png"%zoom))
			w.native_weather.effects.particles.show()
	if not baseline:
		w.city_hud._open_details()
		for _i in 4:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output.path_join("weather_details.png"))
	w.queue_free();await process_frame;quit()
