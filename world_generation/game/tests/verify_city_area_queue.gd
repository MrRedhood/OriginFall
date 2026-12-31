extends "res://game/tests/verify_city_communal_leisure_session.gd"
const CultivationPanel=preload("res://game/scripts/cultivation_panel.gd")

func _accessible_rect(w,s,camp:Array,width:int,height:int,exclude:Array)->Array:
	var m:Array=w.global_meters(camp[0],camp[1]);var cx:=floori(float(m[0])/32.0);var cz:=floori(float(m[1])/32.0)
	# Bounded deterministic local search through distinct real map cells.
	for dz in range(-10,11):
		for dx in range(-10,11):
			var x:=cx+dx*7;var z:=cz+dz*7
			if Vector2i(x,z) in exclude or x<0 or z<0 or (x+width)*32>w.side_length_m or (z+height)*32>w.side_length_m:continue
			var good:=true
			for row in height:
				for col in width:
					var p:Array=w.from_global_meters((x+col)*32+16,(z+row)*32+16)
					if p.size()!=2 or not Ecology.AnimalSites.accessible(w,p[0],p[1],1) or not s.construction.vegetation_occupation(p[0],p[1],2.0).is_empty():good=false;break
				if not good:break
			if good:return [x,z]
	return []

func _queue(s,w,cell:Array,task:String,width:int,height:int,day:int)->Dictionary:
	var p:Array=w.from_global_meters(int(cell[0])*32+16,int(cell[1])*32+16)
	return s.queue_area(task,p[0],p[1],width,height,day)

func _shift_proof(s,e,day:int,seen:Dictionary)->Dictionary:
	var snap:Dictionary=s.snapshot(e)
	var shift:Dictionary=snap.get("area_shift",{})
	if shift.is_empty():return {}
	var unique:Dictionary={};var tasks:Dictionary={}
	for id in shift.workers:
		ck(not unique.has(id) and s.survival.families.adult(id,day),"Actual distinct adult worker")
		unique[id]=true
		if s.search_walks.has(id):tasks[s.search_walks[id].task]=true
	ck(int(shift.day)==day and shift.workers.size()<=s.survival.living_count(),"Bounded actual calendar shift proof")
	ck(s.careers.view().actual_shifts.keys().all(func(id):return not unique.has(id)),"No overlap with paid actual career shifts")
	ck(int(shift.last_receipt)-int(shift.first_receipt)+1<=Session.MAX_AREA_VISITS_PER_DAY*3,"Bounded actual finite source receipt range")
	var new_receipts:=0
	for n in range(int(shift.first_receipt),int(shift.last_receipt)+1):
		var receipt:Dictionary=snap.loose.receipts["manual:"+str(n)]
		var source:String=str(receipt.source_id)
		ck(int(receipt.day)==day and not seen.has(source),"Exact source visited only once across pending orders")
		seen[source]=true;new_receipts+=1
	return {"workers":shift.workers.size(),"tasks":tasks.size(),"receipts":new_receipts}

func run()->void:
	var w:=Virtual.new();ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual full independent workshop")
	var camp:=_safe_camp(w);ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual thirty survivors")
	if camp.is_empty():quit(1);return
	var first:=_accessible_rect(w,s,camp,6,6,[])
	if first.is_empty():ck(false,"First open 36-cell rectangle");quit(1);return
	var second:=_accessible_rect(w,s,camp,6,6,[Vector2i(first[0],first[1])])
	if second.is_empty():ck(false,"Second open 36-cell rectangle");quit(1);return
	var third:=_accessible_rect(w,s,camp,2,2,[Vector2i(first[0],first[1]),Vector2i(second[0],second[1])])
	ck(not third.is_empty(),"Third distinct real area")
	if third.is_empty():quit(1);return
	ck(_queue(s,w,first,"wood",6,6,0).ok,"Queue first legacy-compatible area")
	var old:Dictionary=_checkpoint(w,s,e)
	ck(old.area_order.size()==6 and not old.has("area_queue") and not old.has("area_progress") and not old.has("area_shift"),"Exact legacy single pending save shape")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
	ck(not restored.is_empty() and s.pending_area_count()==1 and s.area_order==old.area_order,"Existing one-order save reload")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	ck(not _queue(s,w,first,"stone",1,1,0).ok,"Overlapping different-task area rejected")
	ck(_queue(s,w,second,"stone",6,6,0).ok and _queue(s,w,third,"herbs",2,2,0).ok and s.pending_area_count()==3,"Three distinct pending actual resource searches")
	ck(not _queue(s,w,third,"animals",1,1,0).ok,"Animal escort remains separate exclusive order")
	var queued:Dictionary=_checkpoint(w,s,e)
	var before_stock:Dictionary=s.production.snapshot();var before_progress:Dictionary=s.area_progress.duplicate(true)
	var unavailable:Array=s._idle_searchers(1,[])
	var blocked:Array=unavailable.duplicate();s._area_shift(1,unavailable,blocked)
	ck(s.pending_area_count()==3 and s.area_progress==before_progress and s.production.snapshot()==before_stock,"No unavailable/busy worker can consume pending area or stock")
	# Isolate the single-worker scheduler limit at the actual stock owner;
	# restore the untouched checkpoint before running real game days below.
	var serial_before:int=s.loose_serial
	var crew:Array=[unavailable[0]];var busy:Array=unavailable.slice(1)
	s._area_shift(1,crew,busy.duplicate())
	ck(s.area_progress.get(s._area_key(s.area_order),0)==1 and s.search_walks.size()==1 and s.loose_serial-serial_before<=3,"One worker can inspect at most one cell, never grant all 36")
	s._area_shift(2,crew,busy.duplicate())
	ck(s.area_progress.get(s._area_key(s.area_queue[0]),0)==1 and s.area_progress.get(s._area_key(s.area_order),0)==1 and s.loose_serial-serial_before<=6,"Daily rotation fairly admits the second area with only one available worker")
	restored=s.load_snapshot(queued)
	ck(not restored.is_empty() and s.production.snapshot()==before_stock and s.area_progress.is_empty(),"Restore untouched real checkpoint after isolated scheduler probe")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	# Add real distinct pending rectangles until the hard cap, then test
	# the actual mobile control's cancellation without undoing work.
	var added:=0
	for delta in range(1,50):
		var c:=[int(first[0])+delta,int(first[1])-3]
		if _queue(s,w,c,"seeds",1,1,0).ok:added+=1
		if s.pending_area_count()==Session.MAX_AREA_ORDERS:break
	ck(added==5 and s.pending_area_count()==8 and not _queue(s,w,[int(first[0])+60,int(first[1])-3],"stone",1,1,0).ok,"Hard queue cap and no ninth order")
	var panel:=CultivationPanel.new();root.add_child(panel)
	panel.bind(func():return s.cultivation_view(camp[0],camp[1],0),func(_cmd):return {})
	panel.area_control=func(action:String,_task:String):return s.cancel_area_orders(0) if action=="cancel_pending" else {"ok":false,"reason":"not used"}
	panel.refresh()
	ck(panel.area_cancel_pending.visible and panel.area_cancel_pending.text.contains("8") and panel.pasture_report.text.contains("8/8 pending"),"Actual mobile panel exposes queue count and pending cancel")
	panel.area_cancel_pending.pressed.emit()
	ck(s.pending_area_count()==0 and s.production.snapshot()==before_stock and not panel.area_cancel_pending.visible,"Actual cancel signal clears pending orders only")
	panel.free()
	restored=s.load_snapshot(JSON.parse_string(JSON.stringify(queued,"",true,true)))
	ck(not restored.is_empty() and s.pending_area_count()==3 and s.area_queue.size()==2,"Exact additive multiple-order JSON checkpoint")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	day_to(e,s,1)
	ck(s.synchronized(1),"Actual scheduled named workday")
	var seen:Dictionary={};var first_shift:=_shift_proof(s,e,1,seen)
	ck(not first_shift.is_empty() and int(first_shift.tasks)==3 and int(first_shift.receipts)>0,"Three actual parallel tasks with distinct workers and finite receipts")
	ck(s.area_progress.size()>=2 and s.pending_area_count()==2,"Large partially searched areas persist; small area completed")
	for cursor in s.area_progress.values():ck(int(cursor)>0 and int(cursor)<36,"Actual bounded visited prefix leaves unsurveyed cells pending")
	ck(s.production.available("oak_branch")>0 and s.production.available("cobble")>0 and s.production.audit().valid,"Real finite wilderness stock and conservation")
	var partial:Dictionary=_checkpoint(w,s,e);var partial_hash:String=JSON.stringify(partial,"",true,true).sha256_text()
	var reuse:Array=[];s._area_shift(1,s._idle_searchers(1,[]),reuse)
	ck(reuse==partial.area_shift.workers and JSON.stringify(_checkpoint(w,s,e),"",true,true).sha256_text()==partial_hash,"Same-day retry reuses actual worker proof without duplicate yields")
	var bad:=partial.duplicate(true);bad.area_queue[0]=bad.area_order.duplicate(true)
	ck(s.load_snapshot(bad).is_empty(),"Overlapping pending save rejected")
	bad=partial.duplicate(true);bad.area_progress[bad.area_progress.keys()[0]]=36
	ck(s.load_snapshot(bad).is_empty(),"Out-of-range pending cursor rejected")
	bad=partial.duplicate(true);bad.area_shift.workers.append(bad.area_shift.workers[0])
	ck(s.load_snapshot(bad).is_empty(),"Duplicate actual daily worker proof rejected")
	bad=partial.duplicate(true);bad.erase("area_shift")
	ck(s.load_snapshot(bad).is_empty(),"New partial queue cannot silently drop daily allocation proof")
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true).sha256_text()==partial_hash,"Failed restore preserves complete authoritative session")
	restored=s.load_snapshot(JSON.parse_string(JSON.stringify(partial,"",true,true)))
	ck(not restored.is_empty() and s.area_progress==partial.area_progress and s.area_queue==partial.area_queue,"Exact full partial queue and worker proof reload")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	var day:=1;var days_worked:=1;var total_workers:=int(first_shift.workers)
	while day<6 and s.pending_area_count()>0:
		day+=1;day_to(e,s,day)
		if not s.synchronized(day):ck(false,"Actual queued search day synchronized");quit(1);return
		var info:=_shift_proof(s,e,day,seen)
		if not info.is_empty():days_worked+=1;total_workers+=int(info.workers)
	ck(s.pending_area_count()==0 and s.area_progress.is_empty() and days_worked>=2,"All three real queued areas complete through bounded shifts")
	var complete:Dictionary=_checkpoint(w,s,e);var final_hash:String=JSON.stringify(complete,"",true,true).sha256_text()
	ck(s.production.audit().valid and s.loose.validate_snapshot(complete.loose,complete.production,complete.ecology),"All collected resources have valid finite source receipts")
	restored=s.load_snapshot(partial);ck(not restored.is_empty(),"Replay exact partial checkpoint")
	if restored.is_empty():quit(1);return
	e=restored.ecology;day_to(e,s,day)
	ck(s.pending_area_count()==0 and JSON.stringify(_checkpoint(w,s,e),"",true,true).sha256_text()==final_hash,"Exact full-session parallel queue save/resume replay")
	print("CITY_AREA_QUEUE_METRICS first_day_workers=",first_shift.workers," first_day_tasks=",first_shift.tasks," first_day_receipts=",first_shift.receipts," unique_sources=",seen.size()," completed_day=",day," worker_shifts=",total_workers," final_sha256=",final_hash)
	_worker_clearance_test(w,s,e,camp,old)
	print("CITY_AREA_QUEUE_QA checks=",checks," failures=",failures)
	s.close_site_clearance();quit(1 if failures else 0)

# A new, genuine V2 camp and ordinary construction obstruction. No fixture
# inventory, named worker insertion, or fictitious source coordinates.
func _worker_clearance_test(w,s,e,_camp:Array,_old:Dictionary)->void:
	# Exact surveyed forest camp from the unchanged seeded world. It differs
	# from the first dry camp used by the existing wilderness area test.
	var camp:Array=w.from_global_meters(800000,50000)
	s=Session.new() # the game creates a new Session for each new world
	e=Ecology.new()
	ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e) and s.found_camp(camp[0],camp[1]),"Fresh actual forest camp and thirty starting citizens")
	s.set_site_async_generation(false)
	var view=w.render_snapshot();view.set_anchor(camp[0],camp[1])
	var site:Dictionary={}
	var definition:="BLD-000031"
	var selected:Dictionary={}
	for z in range(-2,2):
		for x in range(-2,2):
			for tree in view.natural_instances(Vector2i(x,z),180):
				if tree.get("asset","") not in s.gathering.bindings or not s.gathering.bindings[tree.asset].lanes.has("wood") or w.distance_m(camp[0],camp[1],tree.lat,tree.lon)>140.0:continue
				var q:Dictionary=s.construction.assess(definition,tree.lat,tree.lon,0,s.current_techs(),s.current_era())
				if q.get("reason")!="vegetation_clearance_required" or q.vegetation.obstruction_count!=1:continue
				for row in q.vegetation.obstructions:
					if not row.can_attempt_fell or not Ecology.AnimalSites.accessible(w,row.latitude,row.longitude,0):continue
					site=q;selected=row;break
				if not site.is_empty():break
			if not site.is_empty():break
		if not site.is_empty():break
	ck(not site.is_empty(),"Real local seeded mapped tree obstructs starter construction")
	if site.is_empty():return
	var before:Dictionary=s.production.snapshot()
	var before_count:int=s.gathering.receipts.size()
	var panel=load("res://game/scripts/construction_panel.gd").new()
	root.add_child(panel)
	panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),func(cmd):
		if cmd.action=="queue_site_clearance":return s.queue_site_clearance(e,definition,site.lat,site.lon,0)
		if cmd.action=="cancel_site_clearance":return s.cancel_site_clearance(0)
		return {"ok":false,"reason":"Unrelated QA command"}
	)
	ck(panel.select_building_definition(definition) and panel._worker_clearance_button.visible and not panel._worker_clearance_button.disabled and panel._place.disabled,"Actual placement panel presents worker order, not immediate place")
	panel._worker_clearance_button.pressed.emit()
	ck(panel.shown_state().ok and s.clearance_order.get("sources",[]).has(selected.id) and panel._worker_clearance_button.text.contains("Cancel"),"Confirmed exact overlapping tree IDs queued through actual UI")
	root.remove_child(panel);panel.free()
	if s.clearance_order.is_empty():return
	var area:=_accessible_rect(w,s,camp,1,1,[])
	ck(not area.is_empty() and _queue(s,w,area,"wood",1,1,0).ok,"Other ordinary wilderness collection queued alongside site clearance")
	var pending:Dictionary=_checkpoint(w,s,e)
	ck(s.production.snapshot()==before and s.gathering.receipts.size()==before_count and s.construction.list_instances().is_empty(),"Queue grants no stock or project")
	ck(not s.command({"api":1,"action":"place","definition_id":definition,"lat":site.lat,"lon":site.lon,"accept_conditional":true},0).ok,"Placement still blocked until authoritative actual clearance")
	ck(not s.queue_site_clearance(e,definition,site.lat,site.lon,0).ok,"Second pending clearance rejected")
	var bad:=pending.duplicate(true);bad.clearance_order.sources[0]="PLANT:20261230:0:0"
	ck(s.load_snapshot(bad).is_empty(),"Forged pending source identity rejected")
	bad=pending.duplicate(true);bad.clearance_order.tiles.width+=1
	ck(s.load_snapshot(bad).is_empty(),"Forged footprint rejected")
	ck(s.cancel_site_clearance(0).ok and s.production.snapshot()==before,"Cancel pending clearance preserves exact inventory")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(pending,"",true,true)))
	ck(not restored.is_empty() and s.clearance_order==pending.clearance_order,"Actual pending order round-trip")
	if restored.is_empty():return
	e=restored.ecology
	# No actual work until next game day, and caller-supplied workers cannot
	# bypass the existing idle/occupied eligibility filter.
	s._clearance_shift(0,s._idle_searchers(1,[]),[])
	ck(s.production.snapshot()==before,"Same-day command does not cut trees immediately")
	day_to(e,s,1)
	ck(s.synchronized(1),"Real named clearance workday completed")
	var after:Dictionary=_checkpoint(w,s,e);var shift:Dictionary=after.get("clearance_shift",{})
	ck(not shift.is_empty() and shift.assignments.size()>0 and shift.assignments.size()<=Session.MAX_CLEARANCE_WORKERS,"Actual bounded successful names and receipts")
	if shift.is_empty():return
	var workers:Dictionary={};var wood:=0
	for assignment in shift.assignments:
		var receipt:Dictionary=s.gathering.receipts[assignment.receipt]
		ck(assignment.source in pending.clearance_order.sources and receipt.source_id==assignment.source and receipt.kind=="wood" and int(receipt.units)>0,"Exact measured mapped tree transfer")
		ck(not workers.has(assignment.worker) and s.survival.families.adult(assignment.worker,1) and assignment.worker not in s.careers.occupied_work_ids(1),"Named adult worker not double assigned")
		workers[assignment.worker]=true;wood+=int(receipt.units)
		ck(e.plants.view(assignment.source).stage=="felled","Only an actual felled plant credits wood")
	ck(s.gathering.receipts.size()==before_count+shift.assignments.size() and s.production.audit().valid,"Authoritative finite stock remains conserved")
	var other:Dictionary=after.get("area_shift",{})
	ck(not other.is_empty() and other.workers.all(func(id):return not workers.has(id)),"Ordinary area gathering uses only the other willing adults")
	var check_again:Dictionary=_checkpoint(w,s,e);s._clearance_shift(1,s._idle_searchers(1,[]),[])
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true)==JSON.stringify(check_again,"",true,true),"Same-day retry cannot duplicate actual receipts")
	bad=after.duplicate(true);bad.clearance_shift.assignments[0].receipt="manual:999999"
	ck(s.load_snapshot(bad).is_empty(),"Forged clearance shift receipt rejected")
	bad=after.duplicate(true);bad.erase("clearance_shift")
	ck(s.load_snapshot(bad).is_empty(),"Actual clearance credit cannot lose named current-day proof")
	bad=after.duplicate(true);bad.clearance_shift.assignments.append(bad.clearance_shift.assignments[0].duplicate(true))
	ck(s.load_snapshot(bad).is_empty(),"Duplicate clearance assignment rejected")
	restored=s.load_snapshot(JSON.parse_string(JSON.stringify(after,"",true,true)))
	ck(not restored.is_empty(),"Actual completed worker clearance JSON restore")
	if restored.is_empty():return
	e=restored.ecology
	var current:Dictionary=s.construction.assess(definition,site.lat,site.lon,1,s.current_techs(),s.current_era())
	ck(current.get("ok",false) and current.vegetation.status=="clear","Fresh authoritative site review clear after actual felling")
	# Existing ecology JSON reader represents integer counters as numeric
	# floats. Normalize both actual snapshots through the same JSON reader;
	# compare the complete serialized world, not just clearance counters.
	var hash:=JSON.stringify(JSON.parse_string(JSON.stringify(_checkpoint(w,s,e),"",true,true)),"",true,true).sha256_text()
	restored=s.load_snapshot(pending)
	ck(not restored.is_empty(),"Replay pending real work order")
	if restored.is_empty():return
	e=restored.ecology;day_to(e,s,1)
	ck(JSON.stringify(JSON.parse_string(JSON.stringify(_checkpoint(w,s,e),"",true,true)),"",true,true).sha256_text()==hash,"Exact deterministic clearance replay in canonical decoded JSON")
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":definition,"lat":site.lat,"lon":site.lon,"accept_conditional":true},1)
	ck(placed.ok and s.construction.list_instances().size()==1,"Explicit ordinary blueprint now permitted; normal material/labor stages remain authoritative")
	print("CITY_WORKER_CLEARANCE_METRICS workers=",workers.size()," wood_units=",wood," remaining=",s.clearance_order.get("sources",[]).size()," hash=",hash)
