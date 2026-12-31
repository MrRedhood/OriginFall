extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func day(s,budget:int=32)->bool:
	var r:Dictionary=s.step(1,budget)
	while r.ok and r.pending_days>0:r=s.step(0,budget)
	return r.ok
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	var desk=scene.native_work_panel
	ck(not desk.body.visible and desk.toggle.custom_minimum_size.y>=48,"Collapsed work dashboard")
	ck(scene.start_world("20261227",true).ok,"Actual canonical founder arrival")
	var s=scene.session
	scene.management_panel.show_page(3);desk.refresh(true);ck(s.work_queries==0,"Collapsed no work projection")
	desk.toggle.pressed.emit();desk.refresh(true)
	var r:Dictionary=s.work_status()
	ck(r.ok and not r.enabled and r.profiles==0 and r.domains.size()==17 and r.threshold==6,"Exact default policy and native domains")
	ck(r.domains.map(func(v):return int(v))==[0,0,0,0,1,1,1,1,3,3,3,3,2,2,2,4,4],"Exact native recipe-domain classification")
	ck(desk.review_recipe.disabled and desk.overview.text.contains("Choose an actual camp"),"No fabricated site or workplace")
	var hash_before:String=s.last_state.hash
	ck(not s.propose_processing("4","1",0).ok and s.refresh_state().hash==hash_before,"Actual absent camp rejection")
	for i in 3:ck(day(s),"Actual camp day")
	scene._refresh_complete();ck(scene.select_site("1") and scene.select_citizen("4"),"Real native camp and selected adult")
	desk.refresh(true)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	for screen in [Vector2i(720,480),Vector2i(960,600),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=screen
		for i in 4:await process_frame
		var drawer:Control=scene.management_panel
		ck(drawer.panel.size.x<=380 and Rect2(Vector2.ZERO,Vector2(screen)).grow(1).encloses(drawer.panel.get_global_rect()) and drawer.scroll.size.y>30,"Expanded work desk responsive at "+str(screen))
	ck(desk.overview.text.contains("shelter absent, storage absent") and desk.readiness.text.contains("Missing Wood"),"Actual facility absence and native recipe blocker")
	desk.recipe_choice.select(1);desk.recipe_choice.item_selected.emit(1)
	ck(desk.readiness.text.contains("Hand tool") and desk.readiness.text.contains("Material craft"),"Real exact tool condition and domain")
	hash_before=s.last_state.hash
	desk.review_recipe.pressed.emit()
	ck(scene.native_recipe_guide._selected_recipe==1 and s.refresh_state().hash==hash_before,"Review navigates existing Craft owner, no order")
	desk.policy.button_pressed=true
	ck(s.work_status("4").enabled and desk.policy.button_pressed,"Actual opt-in processing practice")
	hash_before=s.last_state.hash;var reads:int=s.work_queries
	for i in 10:desk.refresh()
	ck(s.work_queries==reads and s.refresh_state().hash==hash_before,"Bounded read-only stable state")
	scene.management_panel.show_page(1);desk.refresh(true)
	ck(s.work_queries==reads,"Hidden no work read")
	for item in [[2,4,80],[3,3,75],[4,3,70]]:
		ck(scene.post_supply_selected(item[0],item[1],item[2]).ok,"Genuine voluntary raw supply")
	# Day 32 is the first verified actual starter recipe stock, no injection.
	for i in range(3,32):ck(day(s),"Actual elapsed supply day")
	scene._refresh_complete();scene.select_site("1");scene.management_panel.show_page(3);desk.refresh(true)
	var posted:=false;var proposer:=""
	for id in ["4","1","2","3","5"]:
		if not scene.rows.has(id):continue
		scene.select_citizen(id);desk.refresh(true)
		desk.recipe_choice.select(0);desk.recipe_choice.item_selected.emit(0)
		desk.review_recipe.pressed.emit()
		if scene.native_recipe_guide._offer.disabled:continue
		var before:Dictionary=s.processing_page()
		scene.native_recipe_guide._offer.pressed.emit()
		var after:Dictionary=s.processing_page()
		if int(after.total)==int(before.total)+1:
			posted=true;proposer=id;break
	ck(posted,"Actual native recipe proposed via existing Craft control")
	if not posted:scene.queue_free();quit(1);return
	var jobs:Dictionary=s.processing_page()
	var id:String=jobs.rows.back().id
	var job:Dictionary=jobs.rows.back()
	ck(job.state==1 and job.worker=="0" and job.progress==0,"Native proposal doesn't assign worker or finish")
	desk.refresh(true)
	ck(desk.overview.text.contains("1 open requests") and desk.job_detail.text.contains("Awaiting voluntary worker"),"Actual open lease dashboard")
	hash_before=s.last_state.hash
	desk.review_job.pressed.emit()
	ck(scene.native_recipe_guide._selected_job==id and s.refresh_state().hash==hash_before,"Review exact job without native write")
	var saved_path:=ProjectSettings.globalize_path("user://work_practice_pending")
	var saved:Dictionary=scene.save_world(saved_path)
	ck(saved.ok,"Actual pending native processing checkpoint")
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual partial day")
	hash_before=s.last_state.hash;reads=s.work_queries;desk.refresh(true)
	ck(desk.policy.disabled and desk.review_recipe.disabled and desk.review_job.disabled and s.work_queries==reads,"Pending read/actions withheld")
	ck(s._request("work_status 4").get("status")==3 and s._request("work_policy 0").get("status")==3 and s.refresh_state().hash==hash_before,"Native pending guard")
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	var actual_worker:=""
	var saw_work:=false
	for i in 30:
		job=s.processing_page(int(id),1).rows[0]
		if job.state==1 and job.worker!="0":
			actual_worker=job.worker
			scene._refresh_complete();scene.select_site("1");scene.select_citizen(actual_worker);desk.refresh(true)
			saw_work=desk.job_detail.text.contains("Recorded worker #"+actual_worker)
		if job.state==2:break
		day(s)
	ck(job.state==2 and saw_work and not actual_worker.is_empty(),"Real worker and completed job")
	r=s.work_status(actual_worker)
	ck(r.ok and r.profiles>=1 and r.resident.practice!=null and int(r.resident.practice.days[0])>=1 and int(r.resident.practice.work[0])>=1 and r.resident.practice.last_job==id,"Actual recorded worker practice")
	scene._refresh_complete();scene.select_site("1");scene.select_citizen(actual_worker);desk.refresh(true)
	ck(desk.experience.text.contains("Last real work") and desk.experience.text.contains("job #"+id) and desk.job_detail.text.contains("Completed"),"Actual practice and completion shown")
	ck(s.production_site("1").goods[0]==1,"Actual owned tool output")
	var final_hash:String=s.last_state.hash
	var finish_day:int=s.last_state.day
	ck(scene.load_world(saved_path).ok and scene.session.last_state.hash==saved.hash,"Restore real pending work")
	s=scene.session
	while int(s.last_state.day)<finish_day:day(s,13)
	ck(s.last_state.hash==final_hash and s.work_status(actual_worker).resident.practice==r.resident.practice,"Exact different-budget work profile replay")
	ck(s.set_work_proficiency(false).ok and not s.work_status(actual_worker).enabled and s.work_status(actual_worker).resident.practice==r.resident.practice,"Policy disabled without erasing real practice")
	print("WORK canonical Day ",finish_day," hash ",final_hash," worker ",actual_worker," proposer ",proposer," receipt ",r)
	scene.queue_free();await process_frame
	print("NATIVE WORK PANEL checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
