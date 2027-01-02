extends "res://game/tests/verify_partial_construction_delivery_session.gd"
## Regression: no requested slot on placement is not an implicit player pause.
## Actual current city owner, finite starter stock and named daily work.
func toggle(s,id:String,enabled:bool,day:int)->Dictionary:
	var q:Dictionary=s.construction.automatic_work_quote(id)
	if not q.get("ok",false):return q
	return s.command({"api":1,"action":"set_automatic_work","instance_id":id,"day":day,"expected_crew":q.crew,"expected_waiting":q.waiting,"enabled":enabled},day)

func _initialize()->void:call_deferred("run")
func run()->void:
	var w:=V.new()
	ck(w.configure_virtual(SEED,Coords.SIDE_M,7,World.FLORA_INDUSTRIAL_FIELDS,"mild"),"Actual seeded tile world")
	var point:Array=Starts.point(w)
	var s:=Session.new();var e:=Ecology.new()
	ck(point.size()==2 and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual session and stock")
	if not s.ready:quit(1);return
	s.set_site_async_generation(false)
	ck(s.found_camp(point[0],point[1],"normal",true),"Current automatic settlement")
	for i in 32:
		if s.poll_site_clearance() and not s.construction.starter_yard_id.is_empty():break
	var starter:String=s.construction.starter_yard_id
	ck(not starter.is_empty() and day_to(e,s,2) and s.construction.is_operational(starter),"Starter yard constructed")
	if starter.is_empty() or not s.construction.is_operational(starter):quit(1);return
	var donors:Array=[]
	for i in 4:
		if s.construction.workforce_snapshot().available==0:break
		var site:=actual_site(w,s,2,6)
		var r:=place(s,site,6,2) if site.size()==2 else {}
		ck(r.get("ok",false),"Actual donor site")
		if not r.get("ok",false):quit(1);return
		var id:String=r.instance.id
		var reserve:=mini(16,int(s.construction.workforce_snapshot().available)+int(r.instance.crew))
		ck(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":reserve},2).ok,"Allocate existing requested positions")
		donors.append(id)
	ck(s.construction.workforce_snapshot().available==0,"All ordinary requested slots occupied")
	var site:=actual_site(w,s,2,6)
	var q:=place(s,site,6,2) if site.size()==2 else {}
	ck(q.get("ok",false),"New automatic plan queues even without requested slot")
	if not q.get("ok",false):quit(1);return
	var id:String=q.instance.id
	ck(q.instance.crew==0 and q.instance.get("automatic_waiting",false) and s.construction.automatic_work_quote(id).enabled,"Queued site is active, not paused")
	var saved:=checkpoint(w,s,e)
	var loaded:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.construction.automatic_work_quote(id).waiting,"Queued intent lives through actual save/load")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology
	var forged:=saved.duplicate(true)
	for row in forged.construction.buildings:
		if row.id==id:row.automatic_waiting=false
	ck(s.load_snapshot(forged).is_empty(),"Malformed saved waiting marker rejected")
	for donor in donors:ck(toggle(s,donor,false,2).ok,"Explicitly pause other sites and release requested slots")
	ck(s.construction.workforce_snapshot().used==0,"No phantom requested crew")
	ck(day_to(e,s,3),"Actual queued workday")
	var p:Dictionary=s.construction.progress(id)
	ck(p.material_done>0 and p.labor_done==0,"Queued zero-request site receives exact real materials before any hammer labor")
	var routes:Dictionary=s.careers.construction_visual_assignments(3)
	var actual_row:Dictionary=s.construction.get_instance(id)
	var carriers:int=0
	for person in routes:
		var route:Dictionary=routes[person]
		if route.get("action")=="collect" and route.get("site",[]).size()==2 and w.distance_m(route.site[0],route.site[1],actual_row.lat,actual_row.lon)<0.001:
			carriers+=1
	ck(carriers>0 and pickup_units(routes)==p.material_done,"Named carriers at the exact queued site, with conserved route quantity")
	var pre:Dictionary=s.construction.get_instance(id)
	var staged_receipt:String=pre.receipt
	ck(toggle(s,id,false,3).ok and not s.construction.automatic_work_quote(id).enabled,"One-tap pause")
	ck(not s.command({"api":1,"action":"set_automatic_work","instance_id":id,"day":3,"expected_crew":0,"expected_waiting":true,"enabled":true},3).ok,"Stale toggle rejected")
	ck(day_to(e,s,4),"Paused day")
	var after:Dictionary=s.construction.get_instance(id)
	ck(after.delivered_units==pre.delivered_units and after.stage_labor==pre.stage_labor and after.receipt==staged_receipt and same(after.delivery_rows,pre.delivery_rows),"Pause preserves exact escrow and work")
	for donor in donors:ck(s.construction.get_instance(donor).stage_labor==0 and s.construction.get_instance(donor).delivered_units==0,"Paused donor remains unworked")
	saved=checkpoint(w,s,e)
	loaded=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and not s.construction.automatic_work_quote(id).enabled,"Deliberate pause persists across save/load")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology
	ck(toggle(s,id,true,4).ok and s.construction.automatic_work_quote(id).waiting,"One-tap resume rejoins named automatic queue")
	ck(day_to(e,s,5) and s.construction.is_operational(id),"Actual named hammer labor completes same project")
	var hammer:Dictionary=s.careers.construction_visual_assignments(5)
	ck(hammer.values().any(func(a):return a.get("action")=="build" and a.get("site",[]).size()==2 and w.distance_m(a.site[0],a.site[1],actual_row.lat,actual_row.lon)<0.001),"Actual named hammer at the same queued site")
	ck(not s.construction.get_instance(id).has("automatic_waiting") and s.production.reservation(staged_receipt).status=="consumed","Completion removes waiting marker and consumes exact original escrow once")
	ck(s.production.audit().valid and s.survival.living_count()==30,"Stock and population conserved")
	s.close_site_clearance()
	print("AUTOMATIC_CONSTRUCTION_QUEUE_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
