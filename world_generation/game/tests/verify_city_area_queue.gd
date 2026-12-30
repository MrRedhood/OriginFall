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
	print("CITY_AREA_QUEUE_QA checks=",checks," failures=",failures)
	s.close_site_clearance();quit(1 if failures else 0)
