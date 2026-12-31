extends SceneTree
const Profiles=preload("res://game/scripts/preview_quality_profiles.gd")
const NativeCover=preload("res://game/scripts/native_decorative_cover.gd")
var checks:=0
var failures:=0
var now:=0
const PREFS:={"schema":2,"profile":"high","fps_cap":60,"auto_quality":true}
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=5)->void:
	for _i in n:await process_frame
# Synthetic timestamps drive real scene render transitions, not a device
# performance measurement.
func feed(scene:Node,gap:int,seconds:float)->void:
	for _i in range(ceili(seconds*1000000.0/float(gap))):
		now+=gap;scene._observe_auto_quality(now,true)
func verify_independent(scene:Node,profile:String)->void:
	var expected:Dictionary=Profiles.describe(profile)
	ck(scene.graphics_preferences.profile==profile and scene.graphics_requested.profile=="high","independent actual tier and retained selected ceiling "+profile)
	ck(is_equal_approx(root.scaling_3d_scale,expected.scale) and is_equal_approx(scene.camera.far,expected.camera_far),"actual independent viewport/camera "+profile)
	var cap:int=mini(int(expected.animal_near),6) if scene._is_virtual_world() and scene.world.virtual_contract()=="originfall.virtual_square.v2" else int(expected.animal_near)
	ck(scene.living.presenter.max_near==cap,"actual animal detail cap "+profile)
	ck(scene._flora_lod_profile==profile,"actual flora LOD routing "+profile)
func cover_ready(scene:Node)->Dictionary:
	var result:Dictionary=scene.decorative_cover.view_snapshot()
	var deadline:=Time.get_ticks_msec()+15000
	while int(result.pending)>0 and Time.get_ticks_msec()<deadline:
		scene.decorative_cover.service()
		await process_frame
		result=scene.decorative_cover.view_snapshot()
	return result
func verify_native(scene:Node,profile:String)->void:
	var expected:Dictionary=Profiles.describe(profile)
	ck(scene.graphics_preferences.profile==profile and scene.graphics_requested.profile=="high","native actual tier and retained ceiling "+profile)
	ck(is_equal_approx(root.scaling_3d_scale,expected.scale),"actual native viewport resolution "+profile)
	ck(scene._camera.far==12000.0,"native geographic camera far retained")
	var visual:Dictionary=await cover_ready(scene)
	ck(visual.profile==profile and visual.pending==0 and visual.failed.is_empty(),"actual native cover switched to "+profile)
	var policy:Dictionary=NativeCover.QUALITY[profile]
	ck(visual.instances<=policy.instances and visual.triangles<=policy.triangles,"native cover strict tier budget "+profile)
func run()->void:
	var original_time:=Engine.time_scale
	var scene:Node=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(20261227,false)
	scene.set_graphics_preferences(PREFS)
	root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+100000
	while Time.get_ticks_msec()<deadline:
		if scene.living!=null and scene.living.ready_for_life:scene.living.game_speed=0.0
		if scene.workshop!=null and scene.workshop.ready and scene.living.ready_for_life and scene.worker==null and not scene.chunks.is_empty() and scene.chunks.size()==scene.needed_cells.size() and scene.pending.is_empty() and scene.decoration_queue.is_empty() and scene.pack_requests.is_empty() and scene.living._at_boundary() and scene.workshop.synchronized(scene._current_game_day()):break
		await create_timer(.03).timeout
	ck(scene.workshop!=null and scene.workshop.ready and scene.living.ready_for_life,"actual independent world ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();await frames();quit(1);return
	scene.living.game_speed=0.0;scene.set_process(false);scene.auto_graphics.reset_observation()
	var snapshot:Dictionary=scene.workshop.snapshot(scene.living.ecology)
	ck(not snapshot.is_empty(),"actual combined world snapshot")
	var before:String=JSON.stringify(snapshot).sha256_text()
	verify_independent(scene,"low")
	feed(scene,16667,22.0);verify_independent(scene,"balanced")
	feed(scene,16667,27.0);verify_independent(scene,"high")
	ck(not scene.terrain_detail_pending.is_empty(),"Detail requests actual nearby finer terrain through bounded queue")
	feed(scene,60000,10.0);verify_independent(scene,"balanced")
	ck(scene.terrain_detail_pending.is_empty(),"degrade removes pending fine terrain work")
	feed(scene,60000,10.0);verify_independent(scene,"low")
	ck(JSON.stringify(scene.workshop.snapshot(scene.living.ecology)).sha256_text()==before,"independent presentation transitions preserve combined gameplay snapshot")
	ck(Engine.time_scale==original_time and scene.living.game_speed==0.0 and Engine.max_fps==60,"independent clocks and requested cap unaffected")
	scene.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":45})
	feed(scene,100000,25.0)
	ck(not scene.auto_graphics.enabled() and scene.graphics_preferences.profile=="high" and Engine.max_fps==45,"actual manual choice never adapted")
	scene.queue_free();await frames()
	var native:Node=load("res://native_canonical_preview.tscn").instantiate()
	native.set_graphics_preferences(PREFS);root.add_child(native);await frames()
	ck(native.start_world("20261227",true).ok,"actual five-founder native world")
	await frames()
	native.set_process(false);native.auto_graphics.reset_observation()
	var hash_before:String=native.session.last_state.hash
	var camera_before:Vector3=native._camera_focus
	await verify_native(native,"low")
	feed(native,16667,22.0);await verify_native(native,"balanced")
	feed(native,16667,27.0);await verify_native(native,"high")
	feed(native,60000,10.0);await verify_native(native,"balanced")
	feed(native,60000,10.0);await verify_native(native,"low")
	ck(native.session.refresh_state().hash==hash_before and native.session.last_state.day==0 and native._camera_focus==camera_before,"native authoritative state, day and camera cell unchanged")
	ck(native._time_caption.text.contains("Auto: Performance"),"native actual runtime auto label")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	root.size=Vector2i(720,480);await frames()
	var drawer:Control=native.management_panel
	ck(Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(drawer.panel.get_global_rect()) and not drawer.panel.get_global_rect().intersects(drawer._top_bar.get_global_rect()),"runtime auto status retains smallest landscape drawer layout")
	ck(Engine.time_scale==original_time and Engine.max_fps==60,"native clock scale and requested cap unaffected")
	# Save and focus notifications discard partial recovery timing without
	# changing the current effective tier.
	feed(native,16667,18.0)
	var save:Dictionary=native.save_world(ProjectSettings.globalize_path("user://auto_quality_native_checkpoint"))
	ck(save.ok and native.auto_graphics._last_us==-1 and native.session.last_state.hash==hash_before,"actual save resets observation and preserves native hash")
	native.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	ck(not native._auto_quality_eligible() and native.auto_graphics._last_us==-1,"background suspends actual auto observation")
	native.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	ck(native._graphics_focused and native.auto_graphics._last_us==-1,"foreground starts fresh timing")
	native.set_graphics_preferences({"schema":1,"profile":"balanced","fps_cap":35})
	feed(native,100000,25.0)
	ck(not native.auto_graphics.enabled() and native.graphics_preferences.profile=="balanced" and Engine.max_fps==35,"native explicit manual settings remain fixed")
	native.queue_free();await frames()
	print("AUTO_GRAPHICS_SCENE checks=",checks," failures=",failures," synthetic_timestamps_actual_visual_transitions=true")
	quit(1 if failures else 0)
