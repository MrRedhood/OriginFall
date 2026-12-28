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
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate()
	root.add_child(scene);await process_frame
	ck(scene.start_world("20261227",true).ok,"Canonical start")
	var s=scene.session;var desk=scene.native_knowledge_panel
	scene.management_panel.show_page(2);await process_frame;desk.refresh(true)
	ck(desk.offer.disabled and desk.clear.disabled,"No camp no proposal")
	var hash_before:String=s.last_state.hash
	ck(not s.configure_knowledge("4","1",Vector2i.RIGHT,3).ok and s.refresh_state().hash==hash_before,"Absent camp rejected")
	for i in 3:ck(step_day(s),"Advance native day")
	scene._refresh_complete()
	ck(scene.select_site("1") and scene.select_citizen("4"),"Voluntary canonical camp and local resident")
	desk.refresh(true)
	var before:Dictionary=s.knowledge_status("1")
	ck(before.ok and before.agenda==null and before.technology==null and before.archive_count==0 and before.survey_days==2,"Exact initial knowledge")
	hash_before=s.last_state.hash
	var stock_before:Array=s.settlement_page().rows[0].raw
	ck(not s.configure_knowledge("4","1",Vector2i.ZERO,3).ok and s.refresh_state().hash==hash_before,"Same cell rejected")
	ck(not s.configure_knowledge("4","1",Vector2i(33,0),3).ok and s.refresh_state().hash==hash_before,"Out of radius rejected")
	ck(not s.configure_knowledge("1","1",Vector2i.RIGHT,3).ok and s.refresh_state().hash==hash_before,"Nonmember rejected")
	desk.nearby_target.pressed.emit()
	ck(not desk.offer.disabled and desk.target_label.text.contains("1 cells"),"Valid touch target")
	desk.offer.pressed.emit()
	var status:Dictionary=s.knowledge_status("1")
	ck(status.ok and status.agenda!=null and status.agenda.proposer=="4" and status.agenda.resource==3 and int(status.agenda.x)==1,"Real native priority")
	ck(status.expeditions.is_empty() and status.research.is_empty() and status.technology==null and s.settlement_page().rows[0].raw==stock_before,"No assignment, research, resource mint")
	ck(desk.status.text.contains("Stone") and desk.status.text.contains("2 station day"),"Visible exact agenda")
	hash_before=s.last_state.hash
	var queries:int=s.knowledge_queries
	for i in 10:desk.refresh()
	ck(s.knowledge_queries==queries and s.refresh_state().hash==hash_before,"Bounded same-context and read-only")
	scene.management_panel.show_page(0);desk.refresh(true)
	ck(s.knowledge_queries==queries,"Hidden desk no reads")
	scene.management_panel.show_page(2);desk.refresh()
	var part:Dictionary=s.step(1,1)
	ck(part.ok and part.pending_days>0,"Actual partial day")
	hash_before=s.last_state.hash;queries=s.knowledge_queries
	desk.refresh(true)
	ck(desk.offer.disabled and desk.clear.disabled and s.knowledge_queries==queries,"Partial day blocks UI")
	ck(s._request("knowledge_status 1").get("status")==3 and s._request("knowledge_clear 4 1").get("status")==3 and s.refresh_state().hash==hash_before,"Native pending guards")
	while part.ok and part.pending_days>0:part=s.step(0,32)
	ck(part.ok,"Complete partial day")
	var refusal:=false;var transit:=false;var returned:=false;var open_research:=false;var validated:=false
	var saved_path:=ProjectSettings.globalize_path("user://knowledge_checkpoint")
	var saved_hash:=""
	for i in range(70):
		status=s.knowledge_status("1")
		if not status.ok:ck(false,"Native status malformed "+str(status));break
		for e in status.expeditions:
			if e.status==1:
				refusal=true
				ck(e.consent==0 and e.food_used==0 and e.water_used==0,"Actual refused expedition spends no supplies")
			elif int(e.status) in [2,3,4]:transit=true
			elif e.status==5:
				returned=true
				ck(e.consent==1 and e.food_used>0 and e.water_used>0 and e.progress==e.required,"Actual completed survey consumed supplies and time")
		for r in status.research:
			if r.status==1:
				if not open_research:
					ck(status.archive_count>=2 and r.reserved[3]==2 and r.reserved[4]==2,"Two returns and actual experiment escrow")
					saved_hash=s.last_state.hash
					ck(scene.save_world(saved_path).ok,"Mid-research save")
				open_research=true
			if r.status==2:validated=true
		if validated:break
		if not step_day(s):ck(false,"Step failure");break
	ck(refusal and transit and returned and open_research and validated,"Actual refusals, travel, returns, trials, validation")
	ck(status.technology!=null and status.survey_days==1 and status.archive_count==2 and s.last_state.day==29,"Exact default seed validated Day 29")
	var final_hash:String=s.last_state.hash
	print("KNOWLEDGE day ",s.last_state.day," hash ",final_hash," receipt ",status)
	scene._refresh_complete();scene.select_site("1");scene.management_panel.show_page(2);desk.refresh(true)
	ck(desk.status.text.contains("validated Day 29") and desk.detail.text.contains("Refused") and desk.detail.text.contains("Validated"),"Actual outcome in UI")
	ck(scene.load_world(saved_path).ok and scene.session.last_state.hash==saved_hash,"Restore exact in-progress research")
	s=scene.session
	while int(s.last_state.day)<29:
		if not step_day(s):break
	ck(s.last_state.hash==final_hash,"Identical deterministic continuation")
	# Clear in independent fresh native world before first expedition.
	var alternative=Session.new()
	ck(alternative.start("20261227",true).ok,"Separate canonical clear test")
	for i in 3:step_day(alternative)
	ck(alternative.configure_knowledge("4","1",Vector2i.RIGHT,3).ok and alternative.clear_knowledge("4","1").ok,"Valid agenda clear")
	ck(alternative.knowledge_status("1").agenda==null and alternative.knowledge_status("1").global_expeditions==0,"Clear does not fabricate record")
	for i in 30:step_day(alternative)
	ck(alternative.knowledge_status("1").global_expeditions==0 and alternative.knowledge_status("1").technology==null,"No future agenda proposals after clear")
	scene.queue_free();await process_frame
	print("NATIVE KNOWLEDGE checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
