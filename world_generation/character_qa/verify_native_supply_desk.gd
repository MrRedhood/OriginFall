extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func step_day(session)->bool:
	var step:Dictionary=session.step(1,32)
	while step.ok and step.pending_days>0:step=session.step(0,32)
	return step.ok
func select_task(desk,id:String)->bool:
	for i in desk.tracked_choice.item_count:
		if desk.tracked_choice.get_item_metadata(i)==id:
			desk.tracked_choice.select(i);desk.tracked_choice.item_selected.emit(i);return true
	return false
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227",true).ok,"Actual native canonical arrival enables voluntary planning")
	var s=scene.session;var desk=scene.native_supply_desk
	scene.management_panel.show_page(1);await process_frame;desk.refresh(true)
	ck(desk.post_button.disabled and desk.fill_button.disabled,"No site, no fabricated supply work")
	var before:String=s.last_state.hash
	ck(not s.propose_supply("1","1",2,1,60).ok and s.refresh_state().hash==before,"Native nonexistent camp rejection")
	for i in 3:ck(step_day(s),"Actual native day")
	scene._refresh_complete()
	ck(scene.settlements.size()==1 and scene.settlements["1"].autonomous and scene.settlements["1"].founded_day==3,"Actual voluntary camp")
	ck(scene.select_site("1") and scene.select_citizen("4"),"Actual local founder at camp")
	desk.refresh(true)
	ck(desk.stock_label.text.contains("Wood 0") and desk.shortage_label.text.contains("Wood 0/10 • missing 10"),"Exact native stock and shelter target")
	ck(not desk.post_button.disabled and not desk.fill_button.disabled,"Selected local actor and actual shortage")
	before=s.last_state.hash
	desk.fill_button.pressed.emit()
	ck(desk.resource_choice.selected==2 and int(desk.amount.value)==10,"Missing material fills quantity only")
	ck(s.refresh_state().hash==before and desk._tracked.is_empty(),"Filling shortage does not post or mint stock")
	desk.target.select(1);desk.target.item_selected.emit(1)
	ck(desk.shortage_label.text.contains("Wood 0/8 • missing 8") and desk.shortage_label.text.contains("Stone 0/6 • missing 6"),"Exact native basic storage material target")
	desk.target.select(2);desk.target.item_selected.emit(2)
	ck(desk.shortage_label.text.contains("Wood 0/1") and desk.shortage_label.text.contains("Stone 0/1") and desk.shortage_label.text.contains("Fiber 0/1"),"Hand-tool target from actual ABI recipe")
	desk.target.select(0);desk.target.item_selected.emit(0);desk.fill_button.pressed.emit()
	desk.priority.value=85
	desk.post_button.pressed.emit()
	var id:String=scene._tracked_task
	var wood:Dictionary=s.supply_status(id)
	ck(wood.ok and wood.resource==2 and wood.required==10 and wood.priority==85 and wood.progress==0 and wood.workers==0,"Real UI request exact amount/priority, not assigned or delivered")
	ck(desk.status_label.text.contains("Priority 85") and desk.status_label.text.contains("0/10") and desk.status_label.text.contains("Waiting for voluntary workers"),"Actual open status and no fabricated assignment")
	ck(s.settlement_page().rows[0].raw[2]==0,"Proposal does not create settlement stock")
	before=s.last_state.hash
	ck(not s.propose_supply("4","1",2,2,60).ok and s.refresh_state().hash==before,"Native duplicate task rejected, no mutation")
	ck(not s.cancel_supply("1",id).ok and s.refresh_state().hash==before,"Nonmember cancellation refused")
	desk.resource_choice.select(3);desk.amount.value=6;desk.priority.value=20;desk.post_button.pressed.emit()
	var low_id:String=scene._tracked_task
	var stone:Dictionary=s.supply_status(low_id)
	ck(stone.ok and stone.priority==20 and stone.resource==3 and stone.progress==0 and stone.workers==0 and low_id!=id,"Second actual lower-priority request")
	ck(desk._tracked.size()==2 and select_task(desk,id),"Both actual requests tracked, older selection via UI")
	ck(desk.status_label.text.contains("#"+id) and desk.status_label.text.contains("Priority 85"),"Tracked older request uses exact receipt")
	desk.lookup.text="9999999";desk.lookup_button.pressed.emit()
	ck(desk.notice.text.contains("No readable native supply task"),"Unknown saved task ID not invented")
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual partial native day")
	var partial_hash:String=s.last_state.hash
	var count:int=desk.status_queries;desk.refresh(true)
	ck(desk.post_button.disabled and desk.cancel_button.disabled and desk.lookup_button.disabled and desk.status_queries==count,"Pending native day blocks UI reads and writes")
	ck(s._request("supply_cancel 4 "+id).get("status")==3 and s._request("supply_status "+id).get("status")==3 and s.refresh_state().hash==partial_hash,"Native bridge rejects pending cancel/read without changing actual partial hash")
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	ck(partial.ok,"Complete partial day")
	scene._refresh_complete();desk.refresh(true)
	# Actual worker choices and deposits across elapsed game days.
	var partial_day:=-1;var delivered:=0;var saw_worker:=false;var low_progress:=0
	for i in range(1,121):
		wood=s.supply_status(id);stone=s.supply_status(low_id)
		if int(wood.workers)>0:saw_worker=true
		if int(wood.progress)>0 and int(wood.progress)<int(wood.required):
			partial_day=int(s.last_state.day);delivered=int(wood.progress);low_progress=int(stone.progress);break
		if not step_day(s):break
	ck(partial_day>3 and delivered>0 and saw_worker,"Voluntary worker lease and actual timed partial delivery")
	ck(low_progress==0,"Actual lower-priority request still deferred when priority85 request receives material")
	if partial_day<0:scene.queue_free();quit(1);return
	scene._refresh_complete();scene.select_site("1");scene.select_citizen("4");desk.refresh(true);select_task(desk,id)
	ck(desk.status_label.text.contains("%d/10"%delivered) and desk.status_label.text.contains("leased workers"),"Actual progress read in UI")
	var available_before:Array=s.settlement_page().rows[0].raw
	ck(int(available_before[2])>=delivered,"Actual delivered wood belongs to communal stock")
	# Verify current valid proposer (test checks native membership; no auto assignment in UI).
	ck(not desk.cancel_button.disabled,"Open selected request cancellation offered to local actor")
	desk.cancel_button.pressed.emit()
	wood=s.supply_status(id)
	ck(wood.ok and wood.state==3 and int(wood.progress)==delivered and wood.workers==0,"Native cancellation releases lease and retains delivered progress")
	ck(s.settlement_page().rows[0].raw==available_before,"Cancelled supply request cannot refund/duplicate actual stock")
	before=s.last_state.hash
	ck(not s.cancel_supply("4",id).ok and s.refresh_state().hash==before,"Already closed request cannot cancel twice")
	# Exact task-id lookup after native checkpoint; local UI list is not game authority.
	var path:=ProjectSettings.globalize_path("user://native_supply_desk_checkpoint")
	var saved:Dictionary=scene.save_world(path)
	ck(saved.ok and scene.load_world(path).ok and scene.session.last_state.hash==saved.hash,"Native task/cancellation exact checkpoint")
	s=scene.session
	scene.select_site("1");scene.select_citizen("4");scene.management_panel.show_page(1);desk.refresh(true)
	ck(desk._tracked.is_empty(),"Local tracked IDs do not leak between native checkpoint handles")
	desk.lookup.text=id;desk.lookup_button.pressed.emit()
	ck(desk._tracked.size()==1 and desk.status_label.text.contains("Cancelled") and desk.status_label.text.contains("%d/10"%delivered),"Exact lookup restores actual cancelled request by native ID")
	desk.lookup.text=low_id;desk.lookup_button.pressed.emit()
	ck(desk._tracked.size()==2 and desk.status_label.text.contains("Priority 20"),"Exact lookup restores open lower-priority request")
	count=desk.status_queries
	for i in 10:desk.refresh()
	ck(desk.status_queries==count and s.refresh_state().hash==saved.hash,"Unchanged visible task UI caches receipt and never mutates native state")
	scene.management_panel.show_page(2);await process_frame
	count=desk.status_queries
	scene.select_citizen("3")
	ck(desk.status_queries==count,"Hidden supply desk does not query on selection")
	scene.management_panel.show_page(1);await process_frame
	# Permit native completion of remaining lower-priority request.
	var complete_day:=-1
	for i in range(1,151):
		stone=s.supply_status(low_id)
		if stone.state==2:complete_day=int(s.last_state.day);break
		if not step_day(s):break
	ck(complete_day>partial_day and stone.progress==stone.required,"Actual remaining voluntary supply task completes")
	ck(not s.cancel_supply("4",low_id).ok,"Completed supply task cannot be cancelled")
	scene._refresh_complete();desk.refresh(true);select_task(desk,low_id)
	ck(desk.status_label.text.contains("Completed") and desk.cancel_button.disabled,"Completed native status displayed, cancellation prohibited")
	var final_hash:String=s.last_state.hash
	# Actual independent replay of the saved state, not dummy IDs or an
	# invented history: post/cancel 26 genuine native supply requests.
	ck(scene.load_world(path).ok and scene.select_site("1") and scene.select_citizen("4"),"Reload actual partially completed scenario for bounded UI history")
	s=scene.session;desk.refresh(true)
	var actual_ids:Array[String]=[]
	var all_closed:=true
	for i in range(26):
		var proposal:Dictionary=scene.post_supply_selected(2,1,60)
		if not proposal.ok:all_closed=false;break
		actual_ids.append(proposal.task)
		if not scene.cancel_supply_selected(proposal.task).ok:all_closed=false;break
	desk.refresh(true)
	ck(all_closed and actual_ids.size()==26 and desk._tracked.size()==24,"Local tracking cap tested with 26 actual native requests")
	if actual_ids.size()==26:
		ck(desk._tracked[0].id==actual_ids[25] and not desk._tracked.any(func(r):return r.id==actual_ids[0]),"Newest real task IDs retained; oldest removed only from UI")
		var evicted:Dictionary=s.supply_status(actual_ids[0])
		ck(evicted.ok and evicted.state==3,"Oldest native task persists after local UI tracking cap eviction")
		desk.lookup.text=actual_ids[0];desk.lookup_button.pressed.emit()
		ck(desk.status_label.text.contains("#"+actual_ids[0]) and desk._tracked.size()==24,"Exact old-task lookup works without unbounded history")
	print("NATIVE SUPPLY DESK checks=",checks," failures=",failures," partial_day=",partial_day," delivered=",delivered," deferred_low=",low_progress," completed_day=",complete_day," hash=",final_hash)

	scene.queue_free();await process_frame
	quit(1 if failures else 0)
