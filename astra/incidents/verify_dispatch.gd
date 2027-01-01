extends "res://game/tests/verify_city_blueprint_planning.gd"
const RecoveryPanel=preload("res://game/astra/recovery_panel.gd")
const Recovery=preload("res://game/astra/household_recovery.gd")
const PanelUI=preload("res://game/astra/watch_panel.gd")
const Response=preload("res://game/astra/city_incident_response.gd")
const Watch=preload("res://game/scripts/city_safety_buildings.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")

class FireGround extends FlatWorld:
	var spark:Array=[]
	var burning:=false
	var second:=false
	var storm:=false
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var tile:=super.sample(lat,lon,day)
		var meters:Array=global_meters(lat,lon)
		tile.climate["wildfire"]=burning and absf(meters[1]-750069)<3
		if not spark.is_empty() and distance_m(lat,lon,spark[0],spark[1])<0.1:tile.climate.wildfire=true
		tile.climate["storm"]=storm
		if tile.climate.wildfire:tile.climate.temperature_c=39.0
		if second and absf(meters[1]-750040)<3:tile.climate.wildfire=true
		return tile

func run()->void:
	var corrupt:={"temperature_c":20,"humidity":0.5,"precipitation_mm_day":0,"storm":"false","drought":1}
	check(Response.hazards({"climate":corrupt}).is_empty(),"Malformed truthy flags cannot create disasters")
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
	var direct:=Response.new(w,c,s.production,s.survival,journal,day-1,2)
	check(direct.resume_response(net.pending_snapshot(),day,target,19,s.safety,s.careers),"Direct checkpoint before JSON conversion")
	var mid:=Response.new(w,c,s.production,s.survival,journal,day-1,2)
	var raw:Dictionary=JSON.parse_string(JSON.stringify(net.pending_snapshot()))
	var fractional:=raw.duplicate(true)
	fractional.journey.elapsed=19.25
	check(not mid.resume_response(fractional,day,target,19,s.safety,s.careers),"Fractional time refused")
	var forged:=raw.duplicate(true)
	forged.journey.extra=true
	check(not mid.resume_response(forged,day,target,19,s.safety,s.careers),"Unknown journey fields refused")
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
	w.flooded=true
	check(net.settle(day,"bucket_watch",target,s.safety,s.careers).is_empty() and net.travel().is_empty() and _state(s)==before,"Road lost after arrival releases slot without payment")
	w.flooded=false
	if net.travel().is_empty():
		panel.bind(net,day,s.safety,s.careers)
		panel._send.pressed.emit()
		panel.advance(eta)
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
	var review:=RecoveryPanel.new()
	root.add_child(review)
	panel.recovery_requested.connect(func(when,home):
		review.bind(net,s,when,home,"BLD-001341",w.from_global_meters(750030,750080),safe)
		panel.hide())
	var reserve:int=s.production.available("rainwater")
	panel._observe.pressed.emit()
	var last:Dictionary=net.snapshot().back()
	check(net.matches_replay(JSON.parse_string(JSON.stringify(net.snapshot()))),"Stand-down JSON replay does not depend on display fractions")
	check(not last.dispatch.step.has("fraction"),"No transient walking fraction in saved receipt")
	check(last.day==day and last.get("dispatch",{}).get("outcome")=="stood_down" and last.dispatch.elapsed==8,"Stand down records actual travel")
	check(last.receipt.is_empty() and s.production.available("rainwater")==reserve and not c.is_operational(target),"No water spent or protection after stand down")
	check(Journal.valid_snapshot(journal.snapshot(),day) and s.production.audit().valid,"Two-day journal and stock ownership")
	check(panel._send.visible and panel._send.text=="Review housing" and not panel._send.disabled,"Housing follow-up available after stand down")
	panel._send.pressed.emit()
	check(review.visible and not panel.visible and review._site==target and review._event==day and review._request.disabled,"Actual incident opens correct household case")
	review.queue_free()
	panel.queue_free()
	await process_frame
	await recovery_trial(s,w,net,day,target)
	print("ASTRA_DISPATCH_QA checks=",checks," failures=",failures)
	quit(int(failures>0))
func recovery_trial(s,w,net,day:int,target:String)->void:
	var c=s.construction
	var incident:=day
	var before:=_state(s)
	var first:=Recovery.report(net,s,day,incident,target)
	print("RECOVERY_START ",first)
	check(not first.is_empty() and first.state=="burning" and not first.can_request,"Affected residents attached to exact fire")
	if first.is_empty():return
	check(Recovery.report(net,s,day,incident-1,target).is_empty() and Recovery.report(net,s,day+1,incident,target).is_empty(),"Unrelated day rejected")
	check(Recovery.repair(net,s,first).is_empty() and _state(s)==before,"No repair while burning")
	w.burning=false
	w.storm=false
	day+=1
	if not _advance(s,day):check(false,"Next day");return
	check(not net.settle(day,"observe").is_empty(),"Rain ends fire")
	var current:=Recovery.report(net,s,day,incident,target)
	print("RECOVERY_AFTER ",current)
	var tent:="BLD-001341"
	var point:Array=w.from_global_meters(750030,750080)
	print("SHELTER_GATE ",s.research.gates.get(tent)," ",s.current_era())
	check(Recovery.shelter(net,s,day,incident,target,tent,point).is_empty(),"No bypass of shelter research")
	for gate in ["family_1_industry","portable_shelters"]:
		if not s.research.purchased.has(gate):
			var bought:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":gate},day)
			check(bought.ok,"Existing ordered gate "+gate+" "+str(bought))
	check(Recovery.shelter(net,s,day,incident,target,Watch.WATCH,point).is_empty() and Recovery.shelter(net,s,day,incident,target,tent,[NAN,0]).is_empty(),"Unknown shelter or invalid cursor cannot request a plan")
	check(Recovery.shelter(net,s,day,incident,target,tent,w.from_global_meters(750081,750069)).is_empty(),"Occupied footprint rejected")
	var offer:=Recovery.shelter(net,s,day,incident,target,tent,point)
	print("OFFER ",offer)
	check(not offer.is_empty() and not offer.ready and offer.missing.has("linen_cloth"),"Missing cloth prevents building")
	if offer.is_empty():return
	var ui:=RecoveryPanel.new()
	root.add_child(ui)
	var area:=Rect2(12,8,616,304)
	ui.bind(net,s,incident,target,tent,point,area)
	await process_frame
	await process_frame
	check(ui.visible and area.encloses(ui.get_rect()) and ui._place.size.y>=48 and ui._request.size.y>=48,"Safe recovery controls")
	check(ui._place.disabled and ui._details.text.contains("linen cloth") and ui._details.text.contains(first.rows[0].name),"Affected names and exact missing goods displayed")
	var untouched:=_state(s)
	ui._close.pressed.emit()
	check(not ui.visible and ui._close.size.y>=48 and Recovery.place(net,s,offer).is_empty() and _state(s)==untouched,"Close and underfunded plan cannot change stock")
	ui.bind(net,s,incident,target,tent,point,area)
	for key in offer.missing:
		check(s.production.credit_external(key,int(offer.missing[key]),"fixture:relief:"+key),"Explicit limited supply "+key)
	offer=Recovery.shelter(net,s,day,incident,target,tent,point)
	var fake:=offer.duplicate(true)
	fake.materials.clear()
	check(Recovery.place(net,s,fake).is_empty(),"Edited bill rejected")
	ui.refresh()
	var old_count:int=c.instance_count()
	ui._place.pressed.emit()
	check(c.instance_count()==old_count+1 and ui._place.disabled,"Panel creates a single shelter plan")
	var tent_id:=""
	for row in c.list_instances():
		if row.definition_id==tent:tent_id=row.id
	if tent_id.is_empty():check(false,"No new tent");return
	check(not c.is_operational(tent_id) and Recovery.place(net,s,offer).is_empty(),"No instant shelter or duplicate plan")
	check(s.command({"api":1,"action":"set_crew","instance_id":tent_id,"workers":4},day).ok,"Request four builders")
	var named:=false
	for i in 12:
		day+=1
		if not _advance(s,day):check(false,"Shelter advancement");return
		check(not net.settle(day,"observe").is_empty(),"Settle quiet workday")
		if {"role":"builder","station":tent_id} in s.careers.view().actual_shifts.values():named=true
		if c.is_operational(tent_id):break
	check(named and c.is_operational(tent_id),"Real named labor opens temporary shelter")
	for i in c.definition(tent).stages.size():
		check(s.production.reservation(c._stage_receipt(tent_id,i)).get("status")=="consumed","Exact paid shelter stage "+str(i))
	current=Recovery.report(net,s,day,incident,target)
	print("SHELTER_RESULT ",current," ",s.survival._current_households().sites.get(tent_id))
	check(not current.is_empty() and current.can_request,"Available repair crew and materials")
	if current.is_empty():return
	ui.refresh()
	check(not ui._request.disabled,"Repair available after fire")
	var leaves:int=s.production.available("oak_leaf")
	check(s.production.reserve_inputs({"oak_leaf":leaves},"fixture:relief:held"),"Prior competing order")
	ui._request.pressed.emit()
	check(ui._request.disabled and ui._details.text.contains("Short by") and not c.repair_in_progress(target),"Changed stock refreshes panel and blocks work")
	check(Recovery.repair(net,s,current).is_empty() and not Recovery.report(net,s,day,incident,target).can_request,"Stale repair cannot spend held leaves")
	check(s.production.release_reservation("fixture:relief:held"),"Competing order released")
	current=Recovery.report(net,s,day,incident,target)
	ui.refresh()
	ui._request.pressed.emit()
	check(c.repair_in_progress(target) and ui._request.disabled and Recovery.repair(net,s,current).is_empty(),"One ordinary repair request")
	if not c.repair_in_progress(target):return
	check(s.command({"api":1,"action":"set_crew","instance_id":target,"workers":0},day).ok,"Request no labor")
	day+=1
	check(_advance(s,day) and not net.settle(day,"observe").is_empty() and Recovery.report(net,s,day,incident,target).state=="repairing" and not c.is_operational(target),"No worker, no recovery")
	check(s.command({"api":1,"action":"set_crew","instance_id":target,"workers":3},day).ok,"Request willing repair crew")
	named=false
	for i in 6:
		day+=1
		if not _advance(s,day):check(false,"Repair advance");return
		check(not net.settle(day,"observe").is_empty(),"Settle repair day")
		if {"role":"builder","station":target} in s.careers.view().actual_shifts.values():named=true
		if c.is_operational(target):break
	var final:=Recovery.report(net,s,day,incident,target)
	print("RECOVERED ",final)
	check(named and final.state=="repaired" and final.operational and final.restored_day==day and not final.can_request,"Paid named recovery recorded once")
	check(s.production.reservation(final.receipt).get("status")=="consumed" and s.production.available("oak_leaf")==leaves-3 and s.production.audit().valid,"Ledger confirms exactly one repair")
	check(final.counts.unassigned==2 and current.rows.size()==2,"Building completion alone does not grant a residence")
	var more:Array=[]
	var large:="BLD-001346"
	for stage in c.definition(large).stages:
		for res in stage.materials:
			check(s.production.credit_external(res,int(stage.materials[res])*3,"fixture:district-tents:"+res),"Finite expansion "+res)
	for i in 3:
		var extra:=place(s,large,750110+i*21,750043)
		if not extra.ok:check(false,"Expansion blocked "+str(extra));return
		more.append(extra.instance.id)
		check(s.command({"api":1,"action":"set_crew","instance_id":extra.instance.id,"workers":4},day).ok,"Expansion work request")
	for i in 15:
		day+=1
		if not _advance(s,day):check(false,"Housing expansion day");return
		check(not net.settle(day,"observe").is_empty(),"Paid district workday")
		if more.all(func(id):return c.is_operational(id)):break
	for id in more:
		for i in c.definition(large).stages.size():
			check(s.production.reservation(c._stage_receipt(id,i)).get("status")=="consumed","No free expansion stage")
	var covered:=Recovery.report(net,s,day,incident,target)
	print("RELIEF_COVERED ",covered)
	ui.refresh()
	check(ui._place.disabled and ui._request.disabled and ui._details.text.contains("interim") and ui._details.text.contains("Repair paid"),"Panel separates interim residence and completed work")
	var log:Dictionary=net._journal.snapshot()
	var restored:=Journal.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(log)),day) and restored.snapshot().entries.size()==log.entries.size(),"Household decisions survive journal restore")
	var entries:Array=restored.entries.filter(func(row):return row.kind=="decision")
	check(entries.size()==2 and entries[0].text.contains(tent_id) and entries[1].text.contains(target),"Only successful requests enter the decision record")
	var additions:Array=[]
	var plans:=0
	for i in 35:
		var plan:=place(s,"BLD-000001",749895+(i%7)*11,749900+floori(i/7.0)*11)
		if plan.ok:plans+=1;additions.append(plan.instance.id)
	check(plans>=30,"Dense district fixture")
	var dense:=Response.new(w,c,s.production,s.survival,null,day-1,2)
	w.burning=true
	check(dense.survey(day).get("sites",{}).has(target),"Unfinished plans do not hide completed homes or freeze survey")
	w.burning=false
	ui.queue_free()
	await process_frame
	check(covered.counts.unassigned==0 and covered.counts.planned==0 and covered.counts.interim>0 and s.survival.living_count()==30,"Named displaced residents now have actual registrations")
	for resident in covered.rows:
		var home:Dictionary=s.survival.home_report(resident.person,day)
		check(home.get("settled",false) and home.site==resident.bed and home.residents+home.reserved<=home.capacity and c.is_operational(home.site),"Occupied home has real capacity")
	check(Recovery.shelter(net,s,day,incident,target,tent,point).is_empty() and s.production.audit().valid,"No extra emergency building when covered")
	# Finish the district with normal work. No condition or capacity writes.
	var supplies:Dictionary={}
	for stage in c.definition("BLD-000001").stages:
		for item in stage.materials:supplies[item]=int(supplies.get(item,0))+plans*int(stage.materials[item])
	for item in supplies:check(s.production.credit_external(item,supplies[item],"fixture:overflow:"+item),"Finite construction inventory")
	for i in 24:
		for id in additions:
			var b:Dictionary=c.get_instance(id)
			if b.status in ["planned","building"] and b.crew==0:
				if not s.command({"api":1,"action":"set_crew","instance_id":id,"workers":1},day).ok:break
		day+=1
		if not _advance(s,day):check(false,"Dense workday");return
		if additions.all(func(id):return c.is_operational(id)):break
	check(additions.all(func(id):return c.is_operational(id)) and s.production.audit().valid,"Paid dense district complete")
	var logbook:=Journal.new()
	var busy:=Response.new(w,c,s.production,s.survival,logbook,day-1,1)
	var old:=_state(s)
	var district:Dictionary=busy._district(c.camp_center,day)
	check(district.rows.size()==Response.MAX_SITES and district.deferred>0,"Only 32 completed sites per survey")
	if district.deferred<=0:return
	var spark:Dictionary=district.rows.back()
	w.spark=[spark.lat,spark.lon]
	w.storm=true
	var report:=busy.survey(day)
	check(report==busy.survey(day) and _state(s)==old and report.sites.size()==32,"Stable read-only district survey")
	var card:=PanelUI.new()
	root.add_child(card)
	card.bind(busy,day,s.safety,s.careers)
	card.layout(Rect2(0,0,640,320))
	check(card.visible and card._description.text.contains("%d deferred"%district.deferred),"Partial coverage visible")
	card._observe.pressed.emit()
	check(busy.snapshot().size()==1 and busy.snapshot()[0].get("deferred")==district.deferred,"District advances and retains skipped count")
	check(logbook.entries.back().text.contains("%d deferred"%district.deferred),"Journal includes scope")
	card.queue_free()
	w.spark=[]
	day+=1
	if not _advance(s,day):check(false,"Next dense day");return
	var next:=busy.survey(day)
	var seen:Dictionary=report.sites.duplicate()
	seen.merge(next.sites)
	print("DENSE_WATCH first=",report.sites.size()," deferred=",district.deferred," two_days=",seen.size())
	check(next.sites.has(spark.id) and next.sites.size()==32,"Active fire retained when sector rotates")
	check(seen.size()==32+district.deferred,"Rotation reaches the deferred sites")
	check(not busy.settle(day,"observe").is_empty() and busy.matches_replay(busy.snapshot()),"Dense native replay")
