extends "res://game/tests/verify_starter_craft_routes.gd"
## Actual independent world, finite harvest, two completed station exteriors,
## real manual policy commands and the existing production ledger.
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
const NeedsPanel=preload("res://game/scripts/world_needs_panel.gd")
const Prod=preload("res://production_engine.gd")
const FUEL="starter_hand_split_oak_log"
const GRAVEL="starter_hand_grade_river_gravel"
func set_rule(s,station:String,recipe:String,output:String,target:int)->Dictionary:
	return s.command({"api":1,"action":"quota_set","station":station,"recipe":recipe,"output":output,"target":target,"workers":1},s.construction.current_day())
func policy(s,station:String,action:String)->Dictionary:
	return s.command({"api":1,"action":action,"station":station},s.construction.current_day())
func advance_ecology(e,day:int)->void:
	var n:=0
	while int(e.tick)/e.DAY_TICKS<day and n<2000:e.advance_days(day,128);n+=1
	ck(n<2000,"Actual ecology calendar bounded")
func finish_day(s,day:int,budget:int)->void:
	var n:=0
	while not s.synchronized(day) and n<10000:
		var r:Dictionary=s.advance(day,budget);ck(r.ok,"Exact quota/calendar budget continuation")
		if not r.ok:return
		ck(int(r.get("work",0))<=budget,"Call budget remains enforced")
		n+=1
	ck(s.synchronized(day),"Completed quota boundary")
func active_for(s,station:String)->String:
	for id in s.production.active_jobs():
		if s.production.job(id).station_instance==station:return id
	return ""
func snapshot(s,e)->Dictionary:return JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference geography")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Ordinary ecosystem")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Ordinary no-fixture independent owner")
	s.set_site_async_generation(false)
	ck(s.production.inventory_snapshot().is_empty(),"No invented starting stock")
	harvest_bank(w,s)
	var oak:=plant_at(w,50718072,40507732,"PLT-000026")
	ck(not oak.is_empty(),"Exact mature generated oak")
	if oak.is_empty():quit(1);return
	var receipt:Dictionary=s.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(receipt.ok and receipt.units>=60,"Actual finite source for several batches")
	var anchor:Dictionary={"lat":-0.48476457217222,"lon":-2.10800875924686}
	var at:=vacant(w,s,anchor,"BLD-000031",0)
	var h1:=place(s,"BLD-000031",at,1)
	at=vacant(w,s,anchor,"BLD-000031",0)
	var h2:=place(s,"BLD-000031",at,1)
	if h1.is_empty() or h2.is_empty():quit(1);return
	day_to(e,s,3)
	ck(s.construction.is_operational(h1) and s.construction.is_operational(h2),"Two actual completed stations")
	var legacy:=snapshot(s,e)
	ck(not legacy.has("quotas") and legacy.schema==Session.SCHEMA,"Old no-quota save contract byte shape retained")
	var legacy_peer=Session.new();ck(legacy_peer.configure(w) and not legacy_peer.load_snapshot(legacy).is_empty() and legacy_peer.quotas.rows.is_empty(),"Actual legacy world restores with no invented policy")
	legacy_peer.close_site_clearance()
	var panel=BuildPanel.new();root.add_child(panel)
	panel.bind(s.construction,s.production,func():return s.context(anchor.lat,anchor.lon),func(cmd):return s.command(cmd,s.construction.current_day()))
	ck(panel.select_building_instance(h1) and panel.select_recipe(FUEL),"Actual craft panel selects exact built station and fuel")
	await process_frame
	var control=panel._quota_panel
	# Actual Craft scroll contents must fit horizontal mobile panel bounds;
	# vertical scrolling remains enabled for genuine touch targets.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	for viewport in [Vector2i(720,480),Vector2i(960,600),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=viewport;panel.size=Vector2(mini(viewport.x-24,360),viewport.y-24)
		panel._switch_tab(2);await process_frame;await process_frame
		ck(control.get_combined_minimum_size().x<=panel.size.x-12 and control.set_button.custom_minimum_size.y>=42 and control.pause_button.custom_minimum_size.y>=42 and control.stop_button.custom_minimum_size.y>=42,"Quota controls fit scrollable mobile workshop "+str(viewport))
	ck(control.visible and not control.set_button.disabled,"Actual repeat target control enabled")
	var selection:=-1
	for i in control.output.item_count:
		if control.output.get_item_metadata(i)=="green_firewood":selection=i
	ck(selection>=0,"Exact valid output option")
	if selection<0:quit(1);return
	control.output.select(selection);control.target.value=11
	var before:int=s.production.available("oak_log")
	control.set_button.pressed.emit()
	ck(s.quotas.rows.has(h1) and s.quotas.rows[h1].target==11 and s.production.available("oak_log")==before and s.production.active_jobs().is_empty(),"Player click creates policy only; no instant reservation/output")
	ck(not set_rule(s,h2,FUEL,"green_firewood",20).ok,"New station with inconsistent shared target refused")
	ck(not set_rule(s,h2,"clay_pot","clay_pot",3).ok and not set_rule(s,h2,GRAVEL,"invented_stock",3).ok,"Unsupported recipe/output denied")
	ck(set_rule(s,h2,GRAVEL,"river_gravel",s.production.available("river_gravel")+7).ok,"Independent second target at second built hearth")
	ck(s.production.active_jobs().is_empty(),"Both stored policies wait for calendar")
	var ui=NeedsPanel.new();root.add_child(ui);ui.configure(func(_key,kind,id):return panel.focus_queue_item(kind,id))
	var view:Dictionary=s.construction.settlement_needs_snapshot();view.quotas=s.quota_view();view.owner_key="test-owner";ui.update_view(view)
	ck(view.quotas.size()==2 and ui.rows.size()==2,"Needs shows actual two policy rows, even without active projects/jobs")
	ui.rows[0].pressed.emit()
	ck(panel.shown_state().instance==h1 and panel.shown_state().recipe==FUEL,"Actual Needs navigation selects exact rule");
	# Force a mid-day repeat-pass boundary with single work-unit calls.
	advance_ecology(e,4)
	var n:=0
	while s.quotas.cursor!=1 and n<10000:
		var r:Dictionary=s.advance(4,1);ck(r.ok and int(r.get("work",0))<=1,"Bounded partial owner step")
		if not r.ok:quit(1);return
		n+=1
	ck(s.quotas.cursor==1 and not s.synchronized(4) and s.production.active_jobs().size()==1,"Only one rule processed; no duplicate reservation")
	ck(not policy(s,h1,"quota_pause").ok and not set_rule(s,h1,FUEL,"green_firewood",12).ok,"Commands denied during unfinished repeat pass")
	var mid:=snapshot(s,e)
	ck(mid.schema==Session.QUOTA_SCHEMA and mid.quotas.cursor==1 and mid.quotas.clock==3,"Actual persisted pending repeat cursor")
	var peer=Session.new();ck(peer.configure(w),"Independent replay owner")
	var file:="user://quota_partial_real.json"
	ck(s.save(e,file),"Actual schema7 pending-repeat save writes through checksummed persistence")
	var resumed:Dictionary=peer.restore_file(file)
	ck(not resumed.is_empty(),"Actual schema7 partial saved file restores")
	if resumed.is_empty():quit(1);return
	var e2=resumed.ecology
	# Invalid cursor and station/recipe/output cannot rewire/replay ownership.
	var invalid:=mid.duplicate(true);invalid.quotas.cursor=2
	ck(peer.load_snapshot(invalid).is_empty(),"Malformed cursor rejected atomically")
	invalid=mid.duplicate(true);invalid.quotas.rows[h1].output="invented"
	ck(peer.load_snapshot(invalid).is_empty(),"Malformed rule output rejected atomically")
	invalid=mid.duplicate(true);invalid.schema=Session.SCHEMA
	ck(peer.load_snapshot(invalid).is_empty(),"Legacy save cannot hide a quota field")
	finish_day(s,4,1);finish_day(peer,4,48)
	ck(s.production.snapshot()==peer.production.snapshot() and s.quotas.snapshot()==peer.quotas.snapshot(),"Exact partial resume without repeated first reservation")
	ck(s.production.active_jobs().size()==2 and s.production.available("oak_log")==before-10,"Precisely one batch reserved per station")
	day_to(e,s,5);day_to(e2,peer,5)
	ck(s.production.snapshot()==peer.production.snapshot() and s.quotas.snapshot()==peer.quotas.snapshot(),"Deterministic daily real replay")
	peer.close_site_clearance()
	ck(s.production.available("green_firewood")==5 and active_for(s,h2).is_empty() and not active_for(s,h1).is_empty(),"One target satisfied; first rule queues next batch")
	panel.refresh();ck(panel.focus_queue_item("quota",h1),"Select actual repeat policy")
	control.pause_button.pressed.emit()
	ck(not s.quotas.rows[h1].enabled and not active_for(s,h1).is_empty(),"Pause stops future batches, not reserved job")
	day_to(e,s,6);day_to(e,s,7)
	ck(s.production.available("green_firewood")==10 and active_for(s,h1).is_empty(),"Reserved job finishes, pause prevents new job")
	var paused:=snapshot(s,e)
	resumed=s.load_snapshot(paused);ck(not resumed.is_empty() and not s.quotas.rows[h1].enabled,"Paused policy persists")
	if resumed.is_empty():quit(1);return
	e=resumed.ecology
	panel.bind(s.construction,s.production,func():return s.context(anchor.lat,anchor.lon),func(cmd):return s.command(cmd,s.construction.current_day()))
	ck(panel.focus_queue_item("quota",h1),"Exact restored rule UI navigates")
	control.pause_button.pressed.emit()
	ck(s.quotas.rows[h1].enabled,"Resume independently queues future attempts")
	day_to(e,s,8)
	var jid:=active_for(s,h1);var oak_before:int=s.production.available("oak_log")
	ck(not jid.is_empty() and s.command({"api":1,"action":"cancel_recipe","job_id":jid},8).ok,"Actual existing owner cancels active job")
	ck(s.production.available("oak_log")==oak_before+10 and not s.quotas.rows[h1].enabled,"Cancel returns input escrow exactly and pauses repeat")
	day_to(e,s,9);ck(active_for(s,h1).is_empty(),"Cancelled batch not silently restarted")
	ck(policy(s,h1,"quota_resume").ok,"Explicit second resume")
	day_to(e,s,10);day_to(e,s,11)
	ck(s.production.available("green_firewood")==15 and active_for(s,h1).is_empty(),"Target11 satisfied by whole batch, bounded overshoot")
	var jobs_before:int=s.production.validation_job_ids().size()
	day_to(e,s,12);ck(s.production.validation_job_ids().size()==jobs_before,"No repeat after target reached")
	# A manual finite fuel-drying job consumes owned green fuel, then the
	# repeat target sees the actual shortage and resumes only after station free.
	ck(s.command({"api":1,"action":"start_recipe","instance_id":h1,"recipe_id":"dry_firewood_hearth_small","workers":1},12).ok,"Ordinary manual job consumes existing target stock")
	ck(s.production.available("green_firewood")==5,"Actual stock shortage, not synthetic")
	day_to(e,s,13);ck(s.production.available("dry_firewood")==0 and s.production.active_jobs().size()==1,"Occupied station does not double-reserve")
	day_to(e,s,14);ck(s.production.available("dry_firewood")==5 and not active_for(s,h1).is_empty(),"Repeat resumes after real station clears")
	day_to(e,s,15);ck(s.production.available("green_firewood")==10 and not active_for(s,h1).is_empty(),"Next real batch reserved")
	panel.refresh();ck(panel.focus_queue_item("quota",h1),"Stop action visible for existing policy");control.stop_button.pressed.emit()
	ck(not s.quotas.rows.has(h1) and not active_for(s,h1).is_empty(),"Stop removes policy but keeps explicit existing job")
	day_to(e,s,16);ck(s.production.available("green_firewood")==15 and active_for(s,h1).is_empty(),"Existing job completes once after stop")
	ck(policy(s,h2,"quota_stop").ok and not snapshot(s,e).has("quotas"),"All stopped policies revert to prior save schema shape")
	var finished:=snapshot(s,e)
	ck(s.production.audit().valid,"Conserved real world production")
	for id in finished.production.external:ck(str(id).begins_with("gather:") or str(id).begins_with("loose:"),"No fabricated external receipt in ordinary game")
	# Dedicated capacity edge fixture only. The normal completed world is
	# restored into a separately labelled fixture owner, then saturated.
	var fixture=Session.new(true);ck(fixture.configure(w),"Explicit synthetic capacity owner")
	resumed=fixture.load_snapshot(finished);ck(not resumed.is_empty(),"Fixture base inherits actual verified world")
	if resumed.is_empty():quit(1);return
	var fe=resumed.ecology
	var needed:int=Prod.MAX_STOCK-fixture.production.available("oak_bark")
	ck(fixture.production.credit_external("oak_bark",needed,"fixture:capacity"),"Synthetic-only capacity saturation")
	ck(set_rule(fixture,h1,FUEL,"green_firewood",20).ok,"Capacity fixture target allowed")
	var pre:int=fixture.production.available("oak_log")
	day_to(fe,fixture,17)
	var q:Array=fixture.quota_view()
	ck(q.size()==1 and q[0].reason.contains("Output stock limit") and fixture.production.active_jobs().is_empty() and fixture.production.available("oak_log")==pre,"Full byproduct stock prevents repeat reservation and all output")
	ck(fixture.production.audit().valid,"Fixture conservation")
	# Also saturate the byproduct after the ordinary owner already reserved
	# a batch. It must remain blocked and never duplicate the reservation.
	var blocked=Session.new(true);ck(blocked.configure(w),"Separate synthetic post-reservation capacity owner")
	resumed=blocked.load_snapshot(finished);ck(not resumed.is_empty(),"Actual base checkpoint for late capacity fixture")
	if resumed.is_empty():quit(1);return
	var be=resumed.ecology
	ck(set_rule(blocked,h1,FUEL,"green_firewood",20).ok,"Post-reservation fixture policy")
	day_to(be,blocked,17)
	var blocked_id:=active_for(blocked,h1)
	ck(not blocked_id.is_empty() and blocked.production.credit_external("oak_bark",Prod.MAX_STOCK-blocked.production.available("oak_bark"),"fixture:late_capacity"),"Capacity fills after actual batch reserves")
	var held_input:int=blocked.production.available("oak_log")
	var job_count:int=blocked.production.validation_job_ids().size()
	day_to(be,blocked,18);day_to(be,blocked,19)
	ck(blocked.production.active_jobs()==[blocked_id] and blocked.production.job(blocked_id).status=="blocked_output" and blocked.production.available("oak_log")==held_input and blocked.production.validation_job_ids().size()==job_count,"Output blocked owned receipt retained, no extra batch")
	ck(blocked.command({"api":1,"action":"cancel_recipe","job_id":blocked_id},19).ok and blocked.production.available("oak_log")==held_input+10 and not blocked.quotas.rows[h1].enabled and blocked.production.audit().valid,"Blocked job cancel returns exact owed stock, pauses rule")
	blocked.close_site_clearance()
	# Multiple real workshops now share one stock threshold, not separate
	# inventories. Start from the same already-paid two-hearth checkpoint.
	var shared=Session.new();ck(shared.configure(w),"Shared target world owner")
	resumed=shared.load_snapshot(finished);ck(not resumed.is_empty(),"Restore actual completed world for shared rules")
	if resumed.is_empty():quit(1);return
	var se=resumed.ecology
	var starting_stock:int=shared.production.available("green_firewood")
	var starting_logs:int=shared.production.available("oak_log")
	var shared_target:=starting_stock+12
	ck(starting_logs>=20 and set_rule(shared,h1,FUEL,"green_firewood",shared_target).ok,"First actual workshop sets shared target")
	var before_rules:Dictionary=shared.quotas.snapshot()
	ck(not set_rule(shared,h2,FUEL,"green_firewood",shared_target+1).ok and shared.quotas.snapshot()==before_rules,"Inconsistent new target rejected atomically")
	panel.bind(shared.construction,shared.production,func():return shared.context(anchor.lat,anchor.lon),func(cmd):return shared.command(cmd,shared.construction.current_day()))
	ck(panel.select_building_instance(h2) and panel.select_recipe(FUEL),"Second real workshop selected in Craft")
	await process_frame
	var shared_output:=-1
	for i in control.output.item_count:
		if control.output.get_item_metadata(i)=="green_firewood":shared_output=i
	ck(shared_output>=0,"Shared output option available")
	if shared_output<0:quit(1);return
	control.output.select(shared_output);control.output.item_selected.emit(shared_output)
	ck(int(control.target.value)==shared_target and not control.set_button.disabled,"Existing target prefilled for second station")
	control.set_button.pressed.emit()
	ck(shared.quotas.rows.has(h2) and shared.quotas.rows[h2].target==shared_target,"Actual second station UI joins same stock target")
	ck(policy(shared,h2,"quota_pause").ok and set_rule(shared,h1,FUEL,"green_firewood",shared_target+1).ok and shared.quotas.rows[h2].target==shared_target+1 and not shared.quotas.rows[h2].enabled,"Explicit shared edit retains other station's paused state")
	ck(policy(shared,h2,"quota_resume").ok,"Resume second station")
	var shared_saved:=snapshot(shared,se)
	var shared_peer=Session.new();ck(shared_peer.configure(w),"Shared-target replay owner")
	var shared_loaded:Dictionary=shared_peer.load_snapshot(shared_saved)
	ck(not shared_loaded.is_empty() and shared_peer.quotas.snapshot()==shared.quotas.snapshot(),"Matching duplicate outputs restore as one shared target")
	if shared_loaded.is_empty():quit(1);return
	var se2=shared_loaded.ecology
	var inconsistent:=shared_saved.duplicate(true);inconsistent.quotas.rows[h2].target+=1
	ck(shared_peer.load_snapshot(inconsistent).is_empty(),"Conflicting shared-target save rejected")
	advance_ecology(se,17);advance_ecology(se2,17)
	var partial_steps:=0
	while shared.quotas.cursor!=1 and partial_steps<10000:
		var step:Dictionary=shared.advance(17,1);ck(step.ok and int(step.get("work",0))<=1,"Shared rule partial work budget")
		if not step.ok:quit(1);return
		partial_steps+=1
	ck(shared.quotas.cursor==1 and shared.production.active_jobs().size()==1,"First station reserves exactly one batch")
	finish_day(shared,17,1);finish_day(shared_peer,17,48)
	ck(shared.production.snapshot()==shared_peer.production.snapshot() and shared.quotas.snapshot()==shared_peer.quotas.snapshot(),"Identical shared-rule continuation across work budgets")
	ck(shared.production.active_jobs().size()==2 and shared.production.available("oak_log")==starting_logs-20,"Both stations reserve actual different inputs, no duplicate stock")
	day_to(se,shared,18);day_to(se2,shared_peer,18)
	ck(shared.production.snapshot()==shared_peer.production.snapshot(),"Shared production deterministic next day")
	var owned:int=shared.production.available("green_firewood")
	var shared_view:Array=shared.quota_view()
	ck(shared_view.size()==2 and shared_view[0].target==shared_target+1 and shared_view[1].target==shared_target+1 and shared_view[0].incoming==shared_view[1].incoming,"Both station views report one common incoming total")
	ck(shared_view[0].incoming+owned>=shared_target+1 and shared.production.active_jobs().size()==1,"Only one further whole batch scheduled when aggregate incoming covers target")
	day_to(se,shared,19);day_to(se,shared,20)
	ck(shared.production.available("green_firewood")==starting_stock+15 and shared.production.active_jobs().is_empty() and shared.production.audit().valid,"Shared target reached with one bounded whole-batch overshoot and exact conserved ledger")
	shared_peer.close_site_clearance();shared.close_site_clearance()
	print("PRODUCTION_QUOTA_QA checks=",checks," failures=",failures," real_day=",s.construction.current_day()," stock=",s.production.inventory_snapshot()," real_jobs=",s.production.validation_job_ids().size()," fixture_blocker=",q[0].reason if not q.is_empty() else "")
	ui.queue_free();panel.queue_free();fixture.close_site_clearance();s.close_site_clearance();await process_frame;quit(1 if failures else 0)
