extends SceneTree
## Real lightweight entry, requested scene, failure/back, new world and resume.
## Run with isolated XDG user-data. No player's save files are touched.
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const SEED:=20270101
var checks:=0
var failures:=0
var phases:Array[String]=[]
var metrics:Dictionary={}
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func wait_until(predicate:Callable,timeout_ms:int=180000)->bool:
	var end:=Time.get_ticks_msec()+timeout_ms
	while not predicate.call() and Time.get_ticks_msec()<end:await create_timer(.04).timeout
	return bool(predicate.call())
func _run()->void:
	var started:=Time.get_ticks_msec()
	var bootstrap:=load("res://game/ui/startup_bootstrap.tscn") as PackedScene
	change_scene_to_packed(bootstrap)
	await process_frame;await process_frame
	ck(current_scene!=null and current_scene.scene_file_path.ends_with("startup_bootstrap.tscn"),"Actual opening surface precedes menu")
	if current_scene!=null and current_scene.scene_file_path.ends_with("startup_bootstrap.tscn"):
		ck(current_scene.loading.is_showing(),"Visible immediate lightweight loading surface")
	var menu_ready:=await wait_until(func():return current_scene!=null and current_scene.scene_file_path.ends_with("world_menu_controller.tscn"))
	ck(menu_ready,"Bootstrap switches to actual menu")
	if not menu_ready:quit(1);return
	var c=current_scene
	metrics.menu_ms=Time.get_ticks_msec()-started
	ck(c.world==null and c.menu.visible and c._injected_scene==null,"No world scene instantiated or injected on Home")
	# Wrong scene contract exercises failure+retry+back without provoking
	# a Godot missing-resource error or touching any save data.
	c._request_world({"path":"res://game/ui/main_menu.tscn","native":true,"restore":false,"graphics":{}})
	ck(await wait_until(func():return c._loading_failed,30000),"Invalid scene bridge exposes failure")
	ck(c._loading.is_showing() and c._loading._retry.visible and c._loading._back.visible and c.world==null,"Failure presents real retry and back")
	ck(c.render_resource_warm_snapshot().retained==0 and not c.render_resource_warm_snapshot().pending,"Failed bridge retains no warmed resource ownership")
	c._loading._retry.pressed.emit()
	ck(await wait_until(func():return c._loading_failed,30000),"Retry repeats selected load; no fabricated success")
	ck(c.render_resource_warm_snapshot().retained==0,"Retried failure also releases all warmed references")
	c._loading._back.pressed.emit()
	ck(c.menu.visible and c._pending.is_empty() and not c.is_loading_world(),"Back restores live menu after failure")
	c.menu.show_play();c.menu.seed_editor.text=str(SEED);c.menu.seed_editor.text_changed.emit(str(SEED))
	var t:=Time.get_ticks_msec()
	c.menu._start_new()
	ck(c.world==null and c.is_loading_world(),"New game returns immediately; real threaded resource request pending")
	metrics.request_ms=Time.get_ticks_msec()-t
	c.menu.start_requested.emit(SEED+1,false)
	ck(c._pending.seed==SEED,"Second tap cannot replace selected seed")
	ck(await c.await_world_instance(),"Selected world scene materialized")
	var warm:Dictionary=c.render_resource_warm_snapshot()
	var expected_paths:Array[String]=[]
	for path in c.MAIN_THREAD_RENDER_RESOURCES:
		if ResourceLoader.exists(path):expected_paths.append(path)
	ck(warm.usec.size()==expected_paths.size() and not warm.pending and warm.retained==0 and expected_paths.all(func(path):return warm.usec.has(path) and int(warm.usec[path])>=0),"Exact present renderer resources warmed once; temporary references released after scene ownership")
	metrics.render_resource_warm_usec=warm.usec
	if c.world==null:quit(1);return
	var w=c.world
	ck(w.requested_start_seed==SEED and w.worker!=null,"Exact seed and actual geography worker")
	ck(w.workshop==null and w.chunks.is_empty(),"No temporary owner or chunks before join")
	var deadline:=Time.get_ticks_msec()+180000
	while c.is_loading_world() and not c._loading_failed and Time.get_ticks_msec()<deadline:
		var state:Dictionary=w.startup_loading_snapshot()
		var title:String=str(state.get("title",""))
		if not title.is_empty() and title not in phases:phases.append(title)
		if state.has("fraction"):
			var n:float=state.fraction
			if n>=0.0:
				var want:float=-1.0
				match title:
					"Streaming local terrain…":want=float(w.chunks.size())/float(w.needed_cells.size())
					"Preparing the surrounding view…":
						var coarse:Dictionary=w.virtual_horizon.metrics()
						var coarse_needed:int=int(coarse.coarse_requested) if w.zoom>=500.0 else mini(1,int(coarse.coarse_requested))
						want=float(coarse.coarse_loaded)/float(coarse_needed)
					"Publishing nearby wildlife…":want=float(w.living.placed_animals)/float(mini(w.living.actor_snapshots.size(),w.living.presenter.max_entities))
					"Publishing nearby residents…":
						var citizens:Dictionary=w._startup_citizen_counts()
						want=float(citizens.published)/float(citizens.expected)
				ck(want>=0.0 and is_equal_approx(n,want),"Numeric progress reflects actual published work")
		await create_timer(.05).timeout
	ck(not c.is_loading_world() and not c._loading_failed and w.workshop!=null and w.workshop.ready and w.world.world_seed==SEED,"Actual terrain and owner complete before input")
	metrics.new_world_ms=Time.get_ticks_msec()-t
	if c._loading_failed or c.is_loading_world():quit(1);return
	ck(await CampStart.place(self,w),"Real campfire tap after loading")
	if w.workshop.camp==null:quit(1);return
	w.clock_picker.select(0);w.clock_picker.item_selected.emit(0)
	w._queue_world_save()
	ck(await wait_until(func():return w.workshop_save=="" and FileAccess.file_exists(c.storage.save_path(SEED)),45000),"Actual save with settlement")
	var before:=FileAccess.get_sha256(c.storage.save_path(SEED))
	c._return_to_menu();await process_frame;await process_frame
	c._start_world(SEED,true)
	ck(c.world==null and c.is_loading_world(),"Resume also requests asynchronously")
	ck(await c.await_world_instance(),"Saved world scene materialized")
	var resume_warm:Dictionary=c.render_resource_warm_snapshot()
	ck(resume_warm.usec.size()==expected_paths.size() and not resume_warm.pending and resume_warm.retained==0 and expected_paths.all(func(path):return resume_warm.usec.has(path)),"Resume uses same bounded resource warm and releases temporary references")
	metrics.resume_resource_warm_usec=resume_warm.usec
	if c.world==null:quit(1);return
	var restored=c.world
	ck(await wait_until(func():return not c.is_loading_world() and not c._loading_failed),"Resume overlay waits for actual restored world")
	ck(restored.workshop!=null and restored.workshop.camp!=null and restored.workshop.camp.residents.size()==30 and restored._startup_restore_handled,"Exact saved population restored")
	ck(FileAccess.get_sha256(c.storage.save_path(SEED))==before,"Resume leaves saved bytes unchanged")
	c._return_to_menu();await process_frame;await process_frame
	# Actual app teardown during the bounded warm must not leave any loader
	# work or temporary render-resource ownership behind. No save mutation.
	c._start_world(SEED,false)
	var cancelled_warm:bool=false
	for i in range(100):
		await process_frame
		var state:Dictionary=c.render_resource_warm_snapshot()
		if state.pending and int(state.retained)>0:
			cancelled_warm=c.world==null and not c._resource_pending and int(state.retained)<=1
			break
	ck(cancelled_warm,"Actual app teardown during first main-thread resource frame, before packed scene request")
	current_scene=null;c.queue_free();await process_frame;await process_frame
	ck(not is_instance_valid(c),"Controller released during render warmth; no live owner")
	print("STARTUP_PROGRESS_QA checks=",checks," failures=",failures," phases=",JSON.stringify(phases)," metrics=",JSON.stringify(metrics))
	quit(0 if failures==0 else 1)
