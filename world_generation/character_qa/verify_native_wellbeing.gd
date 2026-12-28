extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func step_day(s)->bool:
	var r:Dictionary=s.step(1,32)
	while r.ok and r.pending_days>0:r=s.step(0,32)
	return r.ok
func offer_recipe(s,recipe:int)->String:
	for i in 100:
		for actor in ["1","2","3","4","5"]:
			var r:Dictionary=s.propose_processing(actor,"1",recipe,100)
			if r.ok:return r.job
		if not step_day(s):return ""
	return ""
func finish_recipe(s,id:String)->bool:
	for i in 100:
		var page:Dictionary=s.processing_page()
		for row in page.get("rows",[]):
			if row.id==id and row.state==2:return true
			if row.id==id and row.state==3:return false
		if not step_day(s):return false
	return false
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227",true).ok,"Canonical arrival")
	var s=scene.session;var desk=scene.native_wellbeing_panel
	scene.management_panel.show_page(1);await process_frame;desk.refresh(true)
	ck(desk.offer.disabled and desk.cancel.disabled,"No camp no cleanup")
	var hash_before:String=s.last_state.hash
	ck(not s.offer_sanitation("4","1").ok and s.refresh_state().hash==hash_before,"Absent site rejected")
	for i in 3:ck(step_day(s),"Actual day")
	scene._refresh_complete();ck(scene.select_site("1") and scene.select_citizen("4"),"Actual voluntary camp")
	desk.refresh(true);var r:Dictionary=s.wellbeing_status("1","4")
	ck(r.ok and int(r.global_disease[0])==5 and int(r.global_disease[1])==0 and int(r.global_disease[2])==0 and int(r.global_disease[3])==0 and r.resident.health==100 and r.resident.stage==1 and r.global_aid=="0","Actual native health, no invented aid")
	ck(desk.health.text.contains("health 100/100") and desk.health.text.contains("susceptible 5") and desk.events.text.contains("events: 0"),"Real public health visible")
	ck(int(r.potable)==0 and desk.offer.disabled and desk.status.text.contains("Missing treated water"),"Real absent stock condition")
	hash_before=s.last_state.hash
	ck(not s.offer_sanitation("4","1").ok and s.refresh_state().hash==hash_before,"Native missing stock rejection")
	var queries:int=s.wellbeing_queries
	for i in 10:desk.refresh()
	ck(s.wellbeing_queries==queries and s.refresh_state().hash==hash_before,"Read-only and bounded")
	scene.management_panel.show_page(2);desk.refresh(true)
	ck(s.wellbeing_queries==queries,"Hidden panel no read")
	scene.management_panel.show_page(1);desk.refresh()
	for resource in [1,2,3,4]:
		var posted:=false
		for actor in ["1","2","3","4","5"]:
			var q:Dictionary=s.propose_supply(actor,"1",resource,7 if resource==2 else 2,100)
			if q.ok:posted=true;break
		ck(posted,"Voluntary native supply "+str(resource))
	for recipe in [0,1,1,4,15]:
		var id:=offer_recipe(s,recipe)
		ck(not id.is_empty(),"Native production offer "+str(recipe))
		ck(not id.is_empty() and finish_recipe(s,id),"Actual production elapsed "+str(recipe))
		if id.is_empty():scene.queue_free();quit(1);return
	r=s.wellbeing_status("1","2")
	ck(r.ok and r.potable==2 and int(s.last_state.day)==52,"Actual complete supply and production chain")
	scene._refresh_complete();scene.select_site("1");scene.select_citizen("2");desk.refresh(true)
	ck(not desk.offer.disabled,"Eligible local adult and genuine treated water")
	var stock:int=r.potable
	desk.offer.pressed.emit()
	var first_id:String=desk._selected
	r=s.wellbeing_status("1","2")
	ck(r.reserved==1 and r.potable==stock-1 and r.global_spent=="0" and r.jobs[0].worker=="0","Reservation not consumption or assignment")
	ck(desk.job.text.contains("not assigned") and not desk.cancel.disabled,"Actual open job in UI")
	hash_before=s.last_state.hash
	ck(not s.offer_sanitation("2","1").ok and s.refresh_state().hash==hash_before,"Duplicate prevented")
	ck(not s.cancel_sanitation("999",first_id).ok and s.refresh_state().hash==hash_before,"Invalid cancel rejected")
	desk.cancel.pressed.emit()
	r=s.wellbeing_status("1","2")
	ck(r.potable==stock and r.reserved==0 and r.jobs[0].status==3 and r.global_spent=="0","Cancel returns exact reserved unit")
	hash_before=s.last_state.hash
	ck(not s.cancel_sanitation("2",first_id).ok and s.refresh_state().hash==hash_before,"No double refund")
	desk.offer.pressed.emit()
	var second_id:String=desk._selected
	ck(first_id!=second_id and s.sanitation_status(second_id).job.status==1,"New actual cleanup job")
	var save_path:=ProjectSettings.globalize_path("user://wellbeing_checkpoint")
	var saved:Dictionary=scene.save_world(save_path)
	ck(saved.ok,"Open escrow checkpoint")
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual partial day")
	hash_before=s.last_state.hash;queries=s.wellbeing_queries;desk.refresh(true)
	ck(desk.offer.disabled and desk.cancel.disabled and desk.lookup_button.disabled and s.wellbeing_queries==queries,"No pending UI reads/work")
	ck(s._request("sanitation_status "+second_id).get("status")==3 and s._request("sanitation_cancel 2 "+second_id).get("status")==3 and s._request("wellbeing_status 1 2").get("status")==3 and s.refresh_state().hash==hash_before,"Pending native guards")
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	ck(partial.ok,"Complete pending day")
	var ended:Dictionary=s.sanitation_status(second_id)
	for i in 7:
		if ended.job.status!=1:break
		step_day(s);ended=s.sanitation_status(second_id)
	ck(ended.ok and ended.job.status==2 and ended.job.worker!="0","Actual voluntary worker completes")
	r=s.wellbeing_status("1","2")
	var done_day:int=s.last_state.day
	ck(r.potable==stock-1 and r.global_spent=="1" and r.reserved==0 and not r.service_today and r.service_next,"Exactly one consumed unit and next-day service")
	scene._refresh_complete();scene.select_site("1");scene.management_panel.show_page(1);desk.refresh(true)
	ck(desk.job.text.contains("Completed") and desk.status.text.contains("next day: active"),"Native completion receipt shown")
	hash_before=s.last_state.hash
	ck(not s.offer_sanitation("2","1").ok and s.refresh_state().hash==hash_before,"No duplicate service during active window")
	for i in 3:
		step_day(s);r=s.wellbeing_status("1","2")
		ck(r.service_today==(i<2) and r.service_next==(i<1),"Exact two subsequent days of game service")
	var final_hash:String=s.last_state.hash
	print("WELLBEING canonical completed day ",done_day," final day ",s.last_state.day," hash ",final_hash," receipt ",r)
	ck(scene.load_world(save_path).ok and scene.session.last_state.hash==saved.hash,"Checkpoint restores real escrow")
	s=scene.session
	while int(s.last_state.day)<done_day+3:step_day(s)
	ck(s.last_state.hash==final_hash,"Exact save continuation incl service")
	scene._refresh_complete();scene.select_site("1");scene.management_panel.show_page(1);desk.refresh(true)
	desk.lookup.text=first_id;desk.lookup_button.pressed.emit()
	ck(desk.job.text.contains("Cancelled"),"Actual older job recovered by exact ID")
	# Separate alternate canonical checkpoint continuation, not a UI retry.
	var alt=Session.new()
	ck(alt.load_checkpoint(save_path).ok and alt.cancel_sanitation("2",second_id).ok,"Separate cancellation continuation")
	var q:Dictionary=alt.offer_sanitation("2","1")
	ck(q.ok and q.job=="3","Actual independent alternative cleanup proposal")
	ck(step_day(alt),"Alternative actual day")
	var declined:Dictionary=alt.sanitation_status(q.job)
	ck(declined.ok and declined.job.refusals==3 and declined.job.status==2 and declined.job.worker=="5","Three actual refusals, different volunteer")
	var alt_receipt:Dictionary=alt.wellbeing_status("1","2")
	ck(alt_receipt.global_spent=="1" and alt_receipt.potable==1 and alt.last_state.hash=="3dfbd47b1c0da6e290a58eecd2b60c7368c9e921adfd7c2d89d866834c1872a8","No double spend and measured alternate outcome")
	var alt_path:=ProjectSettings.globalize_path("user://wellbeing_refusal_checkpoint")
	ck(alt.save_checkpoint(alt_path).ok and scene.load_world(alt_path).ok,"Restore alternate actual result")
	scene._refresh_complete();scene.select_site("1");scene.management_panel.show_page(1);desk.refresh(true)
	desk.lookup.text=q.job;desk.lookup_button.pressed.emit()
	ck(desk.job.text.contains("refusals 3") and desk.job.text.contains("worker #5"),"Actual refusal/worker receipt displayed")
	scene.queue_free();await process_frame
	print("NATIVE WELLBEING checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
