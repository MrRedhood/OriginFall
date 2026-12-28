extends SceneTree
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	if not ok:failures+=1;push_error(label)
func frames(n:int)->void:
	for i in n:await process_frame;await RenderingServer.frame_post_draw
func statistics(values:Array[float])->Dictionary:
	values.sort()
	return {"n":values.size(),"median":values[values.size()/2],"p95":values[mini(values.size()-1,int(ceil(values.size()*.95))-1)],"max":values[-1]}
func camera_stats(n:int)->Dictionary:
	var draw:Array[float]=[];var prim:Array[float]=[];var elapsed:Array[float]=[]
	var start:=Time.get_ticks_usec()
	var last:=start
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw
		draw.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		prim.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var now:=Time.get_ticks_usec();elapsed.append(float(now-last));last=now
	return {"draw_calls":statistics(draw),"primitives":statistics(prim),"frame_intervals_us":statistics(elapsed),"elapsed_us":last-start}
func click(c:Control)->void:
	var p:=Geometry.point(c,c.size*.5)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
		root.push_input(e,false)
	await frames(5)
func state(s:Node)->Dictionary:
	var coords: Array=s.chunks.keys();coords.sort()
	return {"ecology":s.living.ecology.state_hash(),"workshop":JSON.stringify([s.workshop.construction.snapshot(),s.workshop.production.snapshot()]).sha256_text(),
		"atlas":s.world.atlas_hash(),"environment":s.world.environment_hash(),"revision":s.stream_revision,"chunks":str(coords),"tick":s.living.ecology.tick}
func run()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Requires actual graphical GLES renderer");quit(1);return
	root.content_scale_size=Vector2i(960,600)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(640,320)
	var s=load("res://planet_preview.tscn").instantiate()
	s.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	root.add_child(s)
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		if s.workshop!=null and s.workshop.ready and s.living!=null and s.living.ready_for_life and s.living.focus_job==null and s.workshop.synchronized(s._current_game_day()):
			s.living.game_speed=0
			if s.chunks.size()==25 and s.chunk_worker==null and s.pending.is_empty() and s.decoration_queue.is_empty() and s.pack_requests.is_empty():break
		await create_timer(.06).timeout
	ck(s.living.ready_for_life and s.chunks.size()==25 and s.pending.is_empty(),"Actual fully prepared local terrain")
	if failures:quit(1);return
	await frames(8)
	var original:=state(s)
	await click(s.hud_layout._map_button)
	var m=s.map
	ck(not root.disable_3d,"Split atlas retains visible underlying terrain")
	await click(m.expand_button)
	ck(m.expanded and root.disable_3d,"Production expanded render gate active")
	# Test-only baseline, same expanded opaque CanvasItem UI and same state.
	m._restore_hidden_world()
	ck(not root.disable_3d,"Baseline draws hidden authentic world")
	await frames(6)
	var before:=await camera_stats(60)
	var before_img:=root.get_texture().get_image()
	m._gate_hidden_world()
	ck(root.disable_3d,"Measured candidate skips only hidden 3D")
	await frames(6)
	var after:=await camera_stats(60)
	var after_img:=root.get_texture().get_image()
	var same_pixels:=before_img.get_data()==after_img.get_data()
	ck(same_pixels,"Opaque map framebuffer is byte-identical")
	var after_state:=state(s)
	ck(original==after_state,"Ecology, workshop, atlas and all local chunk identities unchanged")
	ck(float(after.draw_calls.median)<float(before.draw_calls.median) and float(after.primitives.median)<float(before.primitives.median),"Actual graphical draw/primitive submission reduced")
	var out:=OS.get_environment("MAP_RENDER_CAPTURE")
	if not out.is_empty():
		before_img.save_png(out+"/expanded_atlas_before.png")
		after_img.save_png(out+"/expanded_atlas_after.png")
	await click(m.close_button)
	ck(not root.disable_3d and not s.map_open,"Explicit real Close restores visible world renderer")
	await frames(6)
	var restored:=await camera_stats(20)
	ck(restored.draw_calls.median>after.draw_calls.median and restored.primitives.median>after.primitives.median,"Actual 3D world drawing resumes after close")
	if not out.is_empty():root.get_texture().get_image().save_png(out+"/expanded_atlas_restored_world.png")
	print("EXPANDED_ATLAS_RENDER ",JSON.stringify({"before":before,"after":after,"restored":restored,"pixel_identical":same_pixels,"authority_identical":original==after_state,
		"world_chunks":s.chunks.size(),"profile":s.graphics_preferences.profile,"state":after_state,"failures":failures}))
	s.queue_free();await frames(2);quit(1 if failures else 0)
