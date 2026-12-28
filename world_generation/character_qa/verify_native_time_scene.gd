extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
var leaves:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func cleanup(path:String)->void:
	var d:=DirAccess.open(path)
	if d!=null:
		for file in d.get_files():d.remove(file)
func _frame(scene:Node,delta:float=0.1)->void:
	await process_frame
	scene._process(delta)
func _wait_manual(scene:Node)->bool:
	for _i in range(120):
		if not scene.pending_step:return true
		await _frame(scene)
	return false
func _layout_check(scene:Node)->void:
	var viewport:=scene.get_viewport().get_visible_rect()
	for n in ["NativeTimeToggle","NativeAdvanceDay","NativeTimeSpeed"]:
		var button:=scene.find_child(n,true,false) as Control
		ck(button!=null and button.is_visible_in_tree() and button.size.y>=48.0,n+" touch target at "+str(viewport.size))
		if button!=null:
			var rect:=button.get_global_rect()
			ck(rect.position.x>=0 and rect.end.x<=viewport.size.x+1 and rect.position.y>=0 and rect.end.y<=viewport.size.y+1,n+" viewport containment")
func run()->void:
	ck(Session.available(),"Actual native canonical extension")
	if failures:quit(1);return
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate()
	root.add_child(scene);await process_frame
	scene.set_process(false) # inject explicit real-time frame deltas; actual native state never mocked
	_layout_check(scene)
	root.size=Vector2i(1600,720);await process_frame;_layout_check(scene)
	root.size=Vector2i(960,600);await process_frame
	ck(scene.start_world("20261227").ok,"Actual canonical start")
	ck(scene.time_controller.snapshot().mode=="paused" and scene._advance.text=="+1 day" and not scene._advance.disabled,"New founders start paused")
	ck("Completed day 0" in scene._time_caption.text and "no pending day" in scene._time_caption.text,"Explicit completed/pending caption")
	var initial_page:Dictionary=scene.current_page.duplicate(true)
	var partial:Dictionary=scene.advance_day(1)
	ck(partial.ok and partial.pending_days==1 and scene.pending_step and scene.current_page.day==initial_page.day,"Manual real pending work leaves completed view unchanged")
	ck("pending day 1" in scene._time_caption.text and "view day 0" in scene._time_caption.text,"Pending day and actual visible completed day separately identified")
	scene._time_toggle.pressed.emit()
	var paused_hash:String=scene.session.last_state.hash
	var chunk_calls:int=scene.session.chunk_queries
	ck(scene._advance.text=="Finish day" and not scene._advance.disabled and scene._time_toggle.text=="Play","Paused unfinished day resume action")
	for i in range(5):await _frame(scene,10.0)
	ck(scene.session.last_state.hash==paused_hash and scene.session.last_state.day==0 and scene.pending_step and scene.session.chunk_queries==chunk_calls,"Pause blocks native advancement and mid-day terrain reads")
	var dir:=ProjectSettings.globalize_path("user://native_time_scene_pending")
	cleanup(dir)
	var saved:Dictionary=scene.save_world(dir)
	ck(saved.ok and saved.day==0 and saved.pending_days==1 and saved.hash==paused_hash,"Actual UI checkpoint includes pending native state")
	ck(not scene.save_world("relative-invalid").ok and scene.session.last_state.hash==paused_hash,"Failed save preserves paused world")
	var diagnostic:=Session.new()
	ck(diagnostic.load_checkpoint(dir).ok and diagnostic.last_state.hash==paused_hash,"Independent native pending checkpoint read")
	var clone_result:=diagnostic.step(0,512)
	ck(clone_result.ok and clone_result.day==1 and clone_result.pending_days==0,"Independent native checkpoint resumed by ABI")
	var old_key:String=scene.session.world_key
	ck(scene.load_world(dir).ok and scene.session.world_key!=old_key and scene.session.last_state.hash==paused_hash,"UI restore exact pending native state")
	ck(scene.pending_step and scene.rows.is_empty() and scene.current_page.is_empty() and scene._advance.text=="Finish day" and "view waiting" in scene._time_caption.text,"No previous-world / partial-day rows after pending restore")
	await _frame(scene,20.0)
	ck(scene.session.last_state.hash==paused_hash,"Restored pending remains paused until explicit action")
	var remaining:Dictionary=scene.advance_day(1)
	ck(remaining.ok and int(remaining.day)<=1,"Finish day resumes existing native work exactly")
	ck(await _wait_manual(scene),"Actual manual day continuation completed")
	ck(scene.session.last_state.hash==diagnostic.last_state.hash and scene.current_page.day==1 and scene.time_controller.snapshot().mode=="paused","UI manual continuation matches direct native replay and stops")
	# Deliberate real controller speed, process-frame work limit, coalesced views.
	scene._time_speed.select(3);scene._time_speed.item_selected.emit(3)
	scene._time_toggle.pressed.emit()
	ck(scene.time_controller.is_automatic() and scene._advance.disabled and scene._time_toggle.text=="Pause","Automatic Play and speed option")
	var last_day:int=int(scene.session.last_state.day)
	var last_view:int=int(scene.current_page.day)
	var view_refreshes:=0
	var steps:=0
	var saw_stale:=false
	for i in range(10):
		var calls:int=int(scene.time_controller.snapshot().calls)
		await _frame(scene,1.0/12.0)
		var day:int=int(scene.session.last_state.day)
		var shown:int=int(scene.current_page.get("day",0))
		ck(day>=last_day and day-last_day<=1 and shown<=day,"Contiguous native time and never future/partial view")
		ck(int(scene.time_controller.snapshot().calls)-calls<=1,"At most one native work invocation/frame")
		if shown!=last_view:view_refreshes+=1
		if day>shown:
			saw_stale=true;ck("view day" in scene._time_caption.text,"Explicitly labelled older coalesced completed snapshot")
		last_day=day;last_view=shown;steps+=1
	ck(last_day>1 and saw_stale and view_refreshes<last_day-1,"Fast play coalesces visual refresh rather than rebuilding every day")
	scene._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var background_hash:String=scene.session.last_state.hash
	await _frame(scene,60.0)
	ck(not scene.time_controller.is_advancing() and scene.session.last_state.hash==background_hash and scene._time_toggle.text=="Play","Android background pauses native scheduling without catch-up")
	ck(not scene.load_world(ProjectSettings.globalize_path("user://native_time_missing_checkpoint")).ok and scene.session.last_state.hash==background_hash,"Failed restore preserves previous authority, paused")
	# Save from actively advancing pending work, then exit from the same actual unfinished day.
	ck(scene.time_controller.set_work_budget(1),"Force bounded one-item native slices in scene")
	scene._time_toggle.pressed.emit()
	await _frame(scene,0.25)
	ck(scene.time_controller.is_advancing() and scene.pending_step,"Actual incomplete day while Play is active")
	var active_save_dir:=ProjectSettings.globalize_path("user://native_time_scene_active_pending")
	cleanup(active_save_dir)
	var active_hash:String=scene.session.last_state.hash
	var active_saved:Dictionary=scene.save_world(active_save_dir)
	ck(active_saved.ok and active_saved.pending_days==1 and active_saved.hash==active_hash and not scene.time_controller.is_advancing(),"Save while Play is active pauses and preserves actual pending work")
	scene._time_toggle.pressed.emit()
	await _frame(scene,0.25)
	ck(scene.pending_step,"Pending day still in progress under narrow work budget")
	scene.exit_requested.connect(func():leaves+=1)
	scene._request_exit()
	var exit_hash:String=scene.session.last_state.hash
	ck(scene._leave_dialog.visible and not scene.time_controller.is_advancing() and not scene._save_leave_button.disabled,"Menu return pauses and offers explicit checkpoint/discard")
	await _frame(scene,20.0)
	ck(scene.session.last_state.hash==exit_hash and leaves==0,"No time advancement or exit while deciding")
	scene._leave_dialog.hide();await _frame(scene,10.0)
	ck(not scene.time_controller.is_advancing() and scene.session.last_state.hash==exit_hash,"Cancel return leaves time paused, no hidden catch-up")
	scene._request_exit()
	scene._save_and_leave("bad-relative-path")
	ck(leaves==0 and scene._leave_dialog.visible and scene.session.last_state.hash==exit_hash,"Save-and-leave failure remains in world, paused")
	var leave_dir:=ProjectSettings.globalize_path("user://native_time_scene_leave")
	cleanup(leave_dir);scene._save_and_leave(leave_dir)
	ck(leaves==1 and scene._leaving and not scene.time_controller.is_advancing(),"Save & leave emits only after valid native receipt")
	var exit_read:=Session.new()
	ck(exit_read.load_checkpoint(leave_dir).ok and exit_read.last_state.pending_days==1 and exit_read.last_state.hash==exit_hash,"Save & leave preserved exact pending native checkpoint")
	scene._confirm_leave();await _frame(scene,30.0)
	ck(leaves==1 and scene.session.last_state.hash==exit_hash,"Idempotent exit, no post-confirm advancement")
	cleanup(leave_dir);cleanup(dir);cleanup(active_save_dir)
	scene.queue_free();await process_frame;await process_frame
	print("NATIVE_TIME_SCENE checks=",checks," failures=",failures," fast_completed=",last_day," fast_view_refreshes=",view_refreshes)
	quit(1 if failures else 0)
