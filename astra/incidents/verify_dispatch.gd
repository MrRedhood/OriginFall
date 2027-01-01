extends "res://game/tests/verify_city_blueprint_planning.gd"
const PanelUI=preload("res://game/astra/watch_panel.gd")
const Response=preload("res://game/astra/city_incident_response.gd")
const Watch=preload("res://game/scripts/city_safety_buildings.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")

class FireGround extends FlatWorld:
	var burning:=false
	var second:=false
	var storm:=false
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var tile:=super.sample(lat,lon,day)
		var meters:Array=global_meters(lat,lon)
		tile.climate["wildfire"]=burning and absf(meters[1]-750069)<3
		tile.climate["storm"]=storm
		if tile.climate.wildfire:tile.climate.temperature_c=39.0
		if second and absf(meters[1]-750040)<3:tile.climate.wildfire=true
		return tile

func run()->void:
	var w:=FireGround.new()
	check(w.configure_virtual(20261231),"Controlled dry flat land")
	var s:=PlotSession.new()
	check(s.configure(w),"Real V2 session")
	if not s.ready:quit(1);return
	var c=s.construction
	c.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Founders")
	s.research.earned=30
	for type in [Routes.ROAD_ID,Watch.WATCH]:
		check(_fixture_buy(s.research,s.research.gates[type],1),"Ordered research with accelerated QA points")
	var ids:Array=[]
	var supply:={"rainwater":2500,"hazelnut":2500}
	for spec in [[Routes.ROAD_ID,80.5,120],[Routes.ID,81,174],["BLD-000001",81,68.5],[Watch.WATCH,81,180],["BLD-000001",48,40]]:
		var plan:=place(s,spec[0],750000+spec[1],750000+spec[2])
		check(plan.ok,"Place "+str(spec)+" "+str(plan.get("reason","")))
		if not plan.ok:quit(1);return
		ids.append(plan.instance.id)
		check(s.command({"api":1,"action":"set_crew","instance_id":plan.instance.id,"workers":3},0).ok,"Named work request")
		for stage in c.placement_definition(spec[0]).stages:
			for res in stage.materials:supply[res]=int(supply.get(res,0))+2*int(stage.materials[res])
	for res in supply:check(s.production.credit_external(res,int(supply[res]),"fixture:dispatch:"+str(res)),"Finite stock "+res)
	var day:=0
	while day<30 and not ids.all(func(id):return c.is_operational(id)):
		day+=1
		if not _advance(s,day):quit(1);return
	check(ids.all(func(id):return c.is_operational(id)),"Completed paid sites")
	var journal:=Journal.new()
	var net:=Response.new(w,c,s.production,s.survival,journal,day,2)
	day+=1
	if not _advance(s,day):quit(1);return
	w.burning=true
	var target:String=ids[2]
	var report:=net.survey(day)
	check(report.get("sites",{}).has(target),"Actual exposed building")
	print("DISPATCH_FIXTURE ",report," ",s.safety.staff_assignments())
	var before:=_state(s)
	w.second=true
	var queue:=net.fire_queue(day)
	check(queue.size()==2 and queue[0].at_risk>=queue[1].at_risk and queue[0].closing,"Two threatened homes in risk order")
	check(net.dispatch(day,ids[4],s.safety,s.careers).is_empty(),"No direct fallback to unserved home")
	check(net.fire_queue(day+1).is_empty() and _state(s)==before,"No future queue or queue-side debits")
	w.second=false
	check(net.settle(day,"bucket_watch",target,s.safety,s.careers).is_empty(),"Direct settlement cannot bypass travel")
	w.flooded=true
	check(net.dispatch(day,target,s.safety,s.careers).is_empty(),"No dispatch across flooded road")
	w.flooded=false
	var panel:=PanelUI.new()
	root.add_child(panel)
	panel.bind(net,day,s.safety,s.careers)
	var safe:=Rect2(0,0,640,320)
	panel.layout(safe)
	await process_frame
	await process_frame
	print("WATCH_PANEL ",panel.get_rect()," ",panel._choices.size," ",panel._send.size," ",panel._observe.size)
	check(panel.visible and safe.encloses(panel.get_rect()) and panel._choices.size.y>=48 and panel._send.size.y>=48 and panel._observe.size.y>=48,"Visible touch-sized watch controls")
	panel._send.pressed.emit()
	var start:=net.travel()
	print("WATCH_START ",start)
	check(not start.is_empty() and start.roads==[ids[1],ids[0]] and start.eta>1,"Two paid segments in order")
	if start.is_empty():quit(1);return
	var eta:int=start.eta
	start.roads.clear()
	check(net.travel().roads.size()==2 and net.dispatch(day,target,s.safety,s.careers).is_empty(),"Detached evidence and one crew slot")
	check(net.advance_response(day+1,1,s.safety,s.careers).is_empty() and net.advance_response(day,eta+1,s.safety,s.careers).is_empty() and net.travel().elapsed==0,"No invalid clock leap")
	w.flooded=true
	check(net.advance_response(day,1,s.safety,s.careers).is_empty() and net.travel().is_empty(),"Interrupted route clears without service")
	w.flooded=false
	check(net.dispatch(day,target,s.safety,s.careers).get("eta")==eta,"Reopen and reassign")
	panel.advance(19)
	var mid:=Response.new(w,c,s.production,s.survival,journal,day-1,2)
	var raw:Dictionary=JSON.parse_string(JSON.stringify(net.pending_snapshot()))
	check(mid.resume_response(raw,day,target,19,s.safety,s.careers) and mid.travel()==net.travel(),"Exact mid-road location rebuilt from integer checkpoint")
	panel.advance(eta-20)
	check(panel._send.disabled and panel._choices.disabled,"Prevent premature service and selection changes")
	var approach:=net.travel()
	check(approach.get("step",{}).get("phase")=="walking" and net.settle(day,"bucket_watch",target,s.safety,s.careers).is_empty() and _state(s)==before,"No early damage or debit")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(net.pending_snapshot(),"",true,true))
	var replay:=Response.new(w,c,s.production,s.survival,journal,day-1,2)
	check(net.fire_queue(day)[0].status=="en_route","Busy service visible")
	for key in ["worker","station","eta","roads","step","elapsed"]:
		var fake:=saved.duplicate(true)
		fake.journey[key]=null
		check(not replay.resume_response(fake,day,target,eta-1,s.safety,s.careers) and replay.travel().is_empty(),"Atomic refusal "+key)
	check(not replay.resume_response(saved,day,target,eta,s.safety,s.careers),"Cannot skip last second")
	check(replay.resume_response(saved,day,target,eta-1,s.safety,s.careers) and replay.travel()==net.travel(),"Restore pending response from replay")
	check(not replay.resume_response(saved,day,target,eta-1,s.safety,s.careers),"No second resume")
	net=replay
	panel.bind(net,day,s.safety,s.careers)
	panel.advance(1)
	check(not panel._send.disabled and panel._result.text.contains(s.survival.career_identity(start.worker).display_name),"Arrived watch identified by name")
	var arrived:=net.travel()
	check(arrived.get("step",{}).get("phase")=="arrived" and _state(s)==before,"Reached target before charging")
	check(net.fire_queue(day)[0].status=="arrived","Queue shows arrival")
	var water:int=s.production.available("rainwater")
	check(s.production.reserve_inputs({"rainwater":water-s.survival.living_count()},"fixture:water-floor"),"Hold all but drinking water")
	check(net.settle(day,"bucket_watch",target,s.safety,s.careers).is_empty() and net.snapshot().is_empty(),"Drinking reserve respected")
	check(s.production.release_reservation("fixture:water-floor"),"Other hold returned")
	panel._send.pressed.emit()
	var acted:Dictionary=net.snapshot().back() if not net.snapshot().is_empty() else {}
	check(not acted.is_empty(),"Response accepted after arrival")
	if acted.is_empty():quit(1);return
	check(acted.worker==arrived.worker and acted.dispatch.elapsed==eta and acted.sites[target].damage==3980 and acted.sites[target].opening-acted.sites[target].closing==3980 and c.is_operational(target),"Named guard halves fire while retaining 180 heat damage")
	check(s.production.available("rainwater")==water-3 and s.production.reservation(acted.receipt).status=="consumed" and s.production.audit().valid,"Exactly one paid receipt")
	check(net.settle(day,"bucket_watch",target,s.safety,s.careers).is_empty() and net.travel().is_empty(),"No repeated service")
	check(journal.entries.size()==2 and journal.entries[0].text.contains(acted.worker) and Journal.valid_snapshot(journal.snapshot(),day),"Journal saves exact response")
	var copy:Array=JSON.parse_string(JSON.stringify(net.snapshot()))
	check(net.matches_replay(copy),"Replay includes arrival evidence")
	copy[0].dispatch.elapsed-=1
	check(not net.matches_replay(copy),"Forged arrival rejected")
	check(panel._result.text.contains("3 rainwater") and not panel._send.visible,"Outcome reflects actual receipt")
	panel._observe.pressed.emit()
	check(not panel.visible and net.snapshot().size()==1,"Close result without resettling")
	w.burning=false
	day+=1
	if not _advance(s,day):quit(1);return
	w.burning=true
	w.storm=true
	panel.bind(net,day,s.safety,s.careers)
	panel._send.pressed.emit()
	check(net.travel().get("eta",0)>eta,"Storm slows the route")
	panel.advance(8)
	var reserve:int=s.production.available("rainwater")
	panel._observe.pressed.emit()
	var last:Dictionary=net.snapshot().back()
	check(last.day==day and last.get("dispatch",{}).get("outcome")=="stood_down" and last.dispatch.elapsed==8,"Stand down records actual travel")
	check(last.receipt.is_empty() and s.production.available("rainwater")==reserve and not c.is_operational(target),"No water spent or protection after stand down")
	check(Journal.valid_snapshot(journal.snapshot(),day) and s.production.audit().valid,"Two-day journal and stock ownership")
	panel.queue_free()
	await process_frame
	print("ASTRA_DISPATCH_QA checks=",checks," failures=",failures)
	quit(int(failures>0))
