extends "res://game/tests/verify_construction.gd"
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_care.gd")
const Facilities=preload("res://game/scripts/city_hygiene_catalog.gd")
const Network=preload("res://game/scripts/city_sewer_network.gd")
const TECHS=["masonry","research.family_5_civic"]
func _safe(w)->Array:
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var pt:Array=w.from_global_meters(float(x),float(z))
			if Camp.site(w,pt[0],pt[1]).is_empty():return pt
	return []
func _build(w,c,p,center:Array,id:String,index:int)->String:
	var d:Dictionary=c.definition(id)
	check(not d.is_empty(),"Actual exact existing service asset definition "+id)
	if d.is_empty():return ""
	add_materials(p,d,"sewer:"+id,100)
	for distance in [35,55,75,100,125]:
		for i in 24:
			var angle:=float(i+index*4)*TAU/24.0
			var pt:Array=w.geodesic(center[0],center[1],distance*cos(angle),distance*sin(angle))
			var q:Dictionary=c.assess(id,pt[0],pt[1],0,TECHS,"Industrial")
			if not q.get("ok",false):continue
			var row:Dictionary=c.place(id,pt[0],pt[1],0,TECHS,true,"Industrial")
			if row.ok:
				check(c.set_crew(row.instance.id,6).ok,"Real construction crew "+id)
				return str(row.instance.id)
	return ""
func run()->void:
	var w:=Virtual.new();check(w.configure_virtual(20261230),"Actual deterministic 1500 km terrestrial V2 world")
	var s:=Session.new(true);check(s.configure(w),"Actual game catalog including currently reference-only sewer assets")
	if not s.ready:quit(1);return
	catalog=s.catalog;def_data=s.definitions
	var p:=Production.new(catalog);var c=make(w,p,0,16)
	var point:=_safe(w);check(not point.is_empty(),"Actual safe camp terrain")
	if point.is_empty():quit(1);return
	var camp:=Camp.new();camp.populate(point[0],point[1]);c.assign_camp(camp.point);c.reconcile_city_workforce(30)
	var citizens:=Survival.new(w,p,c,camp);var h:=Hygiene.new(w,p,c,camp);var net:=Network.new(w,c,p,h)
	check(p.credit_external("rainwater",10000,"fixture:sewer:water") and p.credit_external("hazelnut",10000,"fixture:sewer:food"),"Actual finite dev-fixture stocks")
	var ids:Array=[]
	for i in Network.TYPES.size():ids.append(_build(w,c,p,point,Network.TYPES[i],i))
	check(ids.all(func(id):return not id.is_empty()),"Three real placed service construction records")
	if ids.any(func(id):return id.is_empty()):quit(1);return
	check(not Network.quote(w,c,ids[0],ids[1],ids[2],0).ok,"Incomplete facilities cannot connect")
	check(not net.install(ids[0],ids[1],ids[2],0).ok and net.snapshot().is_empty(),"No premature route or ownership")
	var saw_wash:=false;var installed:=false;var produced:=0;var outflow:=0;var day:=0
	for d in range(1,46):
		day=d
		check(advance(c,day,512,true),"Real construction and stock calendar")
		check(h.advance_day(day,citizens,TECHS,"Industrial").ok,"Named, receipt-backed hygiene day")
		var wash:int=h.view().today.wash
		if wash>0:saw_wash=true
		if installed:
			var before:Dictionary=p.snapshot()
			var r:Dictionary=net.advance_day(day)
			check(r.ok,"Settle actual wastewater owner day")
			if not r.ok:quit(1);return
			check(r.record.inflow==wash*2 and r.record.captured+r.record.uncaptured==r.record.inflow,"Capture bounded by actual selected bathhouse water receipt")
			check(r.record.opening[0]+r.record.opening[1]+r.record.opening[2]+r.record.captured==r.record.closing[0]+r.record.closing[1]+r.record.closing[2]+r.record.outflow,"Daily exact abstract mass balance")
			check(r.record.closing[0]<=Network.LIFT_CAP and r.record.closing[1]<=Network.YARD_CAP and r.record.closing[2]<=Network.FINISHED_CAP,"Finite lift, yard and processed buffers")
			check(p.snapshot()==before and not net.advance_day(day).ok,"No new stock credit/debit or same-day replay")
			produced+=r.record.captured;outflow+=r.record.outflow
		elif ids.all(func(id):return c.structurally_ready(id)):
			var q:=Network.quote(w,c,ids[0],ids[1],ids[2],day)
			check(q.ok,"Actual local bounded dry route "+str(q))
			if not q.ok:quit(1);return
			check(not Network.quote(w,c,ids[1],ids[0],ids[2],day).ok,"Exact role mismatch rejected")
			# Actual session-facing read-only provider, against this isolated constructed fixture.
			s.construction=c;s.production=p
			var old:Dictionary=p.snapshot()
			var readiness:=Network.planning_view(s,point,day)
			check(readiness.route.ok and readiness.route.pipe_units==q.pipe_units and readiness.pipe_stock==0 and readiness.scope.contains("route survey") and readiness.available_stock_credit==0,"Planning view reports actual nearby endpoints, route and free canonical stock without claiming a playable service")
			check(p.snapshot()==old and net.snapshot().is_empty(),"Repeated route planning creates no owner, receipt or stock mutation")
			var far:Array=w.geodesic(point[0],point[1],1000,0)
			check(not Network._leg(w,point,far,day).ok,"Overlong actual world route is bounded")
			check(not net.install(ids[0],ids[1],ids[2],day).ok,"No unowned ceramic pipe stock fabricated")
			check(p.credit_external(Network.PIPE,int(q.pipe_units)+2,"fixture:sewer:pipe"),"Finite fixture-owned canonical ceramic pipe stock")
			var installed_row:Dictionary=net.install(ids[0],ids[1],ids[2],day)
			check(installed_row.ok and p.available(Network.PIPE)==2 and p.reservation(installed_row.receipt).status=="consumed","Exact pipe stock spent once through real receipt")
			if not installed_row.ok:quit(1);return
			check(not net.install(ids[0],ids[1],ids[2],day).ok,"Duplicate installation blocked")
			installed=true
		check(citizens.advance_day(day,0,h.benefits(),h.washed_ids()).ok,"Existing survival owner independent of sewer accounting")
		if installed and produced>20 and outflow>8:break
	check(saw_wash and installed and produced>20 and outflow>8,"Actual funded wash throughput observed after installation")
	check(p.audit().valid,"Production inventory conserved, no treatment stock credits")
	var live_view:=net.view()
	check(live_view.installed and live_view.buffers.lift==net.buffers[0] and live_view.last.day==day and live_view.remaining_history_days==Network.MAX_DAYS-net.history.size(),"Actual bounded network owner view, not hypothetical stock")
	check(not net.advance_day(day+2).ok and net.view()==live_view,"Skipped or unsettled day cannot mutate actual network")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(net.snapshot()))
	var restored:=Network.new(w,c,p,h);check(restored.restore(raw) and restored.snapshot()==net.snapshot(),"Exact JSON receipt-backed owner restoration")
	var invalid:=raw.duplicate(true);invalid.history[0].outflow+=1
	check(not Network.new(w,c,p,h).restore(invalid),"Tampered mass balance rejected")
	invalid=raw.duplicate(true);invalid.route.pipe_units+=1
	check(not Network.new(w,c,p,h).restore(invalid),"Tampered pipe receipt rejected")
	var flooded:=Network._step([16,24,12],16,true)
	check(flooded.captured==0 and flooded.uncaptured==16 and flooded.closing==[16,24,8],"Full buffers reject inflow instead of deleting or inventing mass")
	var blocked:=Network._step([8,4,2],16,false)
	check(blocked.closing==[8,4,2] and blocked.outflow==0 and blocked.uncaptured==16,"Unavailable route freezes owned buffers and rejects fresh inflow")
	var duplicate:=net.snapshot()
	check(not net.restore(raw) and net.snapshot()==duplicate,"Restore cannot overwrite an existing paid owner")
	var visits:Array=h._visits.duplicate(true)
	for v in visits:
		if v.definition_id==Facilities.BATH:
			h._visits.append(v.duplicate(true))
			check(net._wash_inflow(day,ids[0])==-1,"Duplicate named wash rejected even with a valid daily receipt")
			h._visits=visits
			break
	check(not net.advance_day(day).ok and net.snapshot()==duplicate,"Cannot replay the same wash day")
	check(net.close_intake(day).ok and not net.close_intake(day).ok,"One irreversible intake closure")
	var draining:=Network.new(w,c,p,h)
	check(draining.restore(JSON.parse_string(JSON.stringify(net.snapshot()))),"Pending drain survives JSON")
	var drained:=0
	for i in 12:
		if draining.retired():break
		day+=1
		check(advance(c,day,512,true) and h.advance_day(day,citizens,TECHS,"Industrial").ok,"Drain uses real calendar")
		var flow:Dictionary=draining.advance_day(day)
		check(flow.ok and flow.record.inflow==0,"No new intake after disconnect")
		drained+=int(flow.record.outflow)
		check(citizens.advance_day(day,0,h.benefits(),h.washed_ids()).ok,"Survival continues while draining")
	check(draining.retired() and drained==produced-outflow and p.audit().valid,"Entire retained mass drained with conserved inventory")
	check(not draining.advance_day(day).ok and not draining.install(ids[0],ids[1],ids[2],day).ok,"Retired route cannot consume twice")
	var archive:=draining.snapshot()
	check(Network.new(w,c,p,h).restore(archive),"Retired paid route remains auditable")
	archive.drain_day=0
	check(not Network.new(w,c,p,h).restore(archive),"Impossible closure rejected")
	check(not Network.new(w,c,p,h).restore(raw),"Stale active route rejected")
	print("ASTRA_DRAIN remaining=",draining.buffers," drained=",drained," day=",day)
	day=net.last_day
	print("CITY_SEWER_NETWORK_EVIDENCE ",JSON.stringify({"actual_day":day,"captured":produced,"outflow":outflow,"buffers":net.buffers,"pipe_units":net.route.get("pipe_units"),"stock_valid":p.audit().valid,"gameplay_status":"controlled construction and paid route fixture"}))
	print("CITY_SEWER_NETWORK_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
