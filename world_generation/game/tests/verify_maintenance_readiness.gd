extends "res://game/tests/verify_city_blueprint_planning.gd"
## Genuine actual site readiness projection; no automatic repair, new stock,
## promised willing labor, or payment from a separate ledger.
func verify_partition(owner,report:Dictionary)->void:
	var count:=0
	for n in report.blocked.values():count+=int(n)
	check(report.ok and report.total+count==report.worn_total and report.rows.size()<=owner.MAX_MAINTENANCE_ROWS,"Bounded exact partition of all worn completed sites by first reason")
	for row in report.rows:
		var quote:Dictionary=owner.maintenance_repair_quote(row.id)
		check(quote.ok and quote.missing.is_empty() and quote.available_requested_slots>0 and (quote.receipt_capacity==null or quote.receipt_capacity>0),"Every filtered row meets its actual individual current repair quote")

func dense_readiness()->void:
	# Twenty actual paid finished shelters, separate bounded construction-
	# owner fixture. No claim of natural population or willing labor here.
	var w:=FlatWorld.new();check(w.configure_virtual(20261233),"Actual dense ready-filter V2 fixture")
	var session:=Session.new();check(session.configure(w),"Actual authored definitions")
	if not session.ready:return
	var stock:=Stock.new(session.catalog);var owner:=Owner.new()
	check(owner.configure(w,stock,session.definitions,0,16),"Bounded construction-owner fixture")
	owner.require_site_clearance(_clear)
	var d:Dictionary=owner.definition("BLD-000001");var materials:Dictionary={}
	for stage in d.stages:
		for resource in stage.materials:materials[resource]=int(materials.get(resource,0))+int(stage.materials[resource])*20
	for resource in materials:check(stock.credit_external(resource,int(materials[resource]),"fixture:ready-dense:"+str(resource)),"Actual finite paid dense construction materials")
	var ids:Array=[]
	for i in 20:
		var location:Array=w.from_global_meters(750500+(i%10)*6,750500+floori(float(i)/10)*5)
		var planned:Dictionary=owner.place("BLD-000001",location[0],location[1],0,Session.TECHS,true,"Stone Age")
		check(planned.ok,"Dense paid ordinary blueprint")
		if not planned.ok:return
		ids.append(str(planned.instance.id))
	var day:=0
	while day<10 and not ids.all(func(id):return owner.structurally_ready(id)):
		var available:int=owner.workforce_snapshot().available
		for id in ids:
			if available<=0:break
			var row:Dictionary=owner.get_instance(id)
			if row.status in ["planned","building"] and int(row.crew)==0 and owner.set_crew(id,1).ok:available-=1
		day+=1
		var result:Dictionary=owner.advance_budget(day,1000)
		check(result.ok and not result.pending,"Actual dense paid stage completion")
		if not result.ok or result.pending:return
	check(ids.all(func(id):return owner.structurally_ready(id)),"Twenty actual completed paid sites")
	day+=1;var aged:Dictionary=owner.advance_budget(day,1000);check(aged.ok and not aged.pending,"Actual dense site wear")
	var report:Dictionary=owner.maintenance_backlog(10000,true);verify_partition(owner,report)
	check(report.worn_total==20 and report.total==0 and report.blocked.materials==20,"All twenty actual worn shelters are blocked by missing owned inputs")
	var req:Dictionary=owner.maintenance_repair_quote(ids[0]).materials
	for resource in req:check(stock.credit_external(resource,int(req[resource]),"fixture:ready-dense-one-kit:"+str(resource)),"Finite shared one-repair kit")
	var before:=JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true).sha256_text()
	report=owner.maintenance_backlog(10000,true);verify_partition(owner,report)
	check(report.worn_total==20 and report.total==20 and report.rows.size()==16 and report.truncated,"Bounded sixteen of twenty individually ready with one shared kit, no promise of twenty repairs")
	for i in range(1,report.rows.size()):
		var a:Dictionary=report.rows[i-1];var b:Dictionary=report.rows[i]
		check(int(a.condition)<int(b.condition) or (a.condition==b.condition and str(a.id)<str(b.id)),"Exact lowest-condition-first stable identity order")
	check(JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true).sha256_text()==before and stock.audit().valid and ids.all(func(id):return int(owner.get_instance(id).repair_serial)==0),"Dense ready report preserves exact finite stock and all existing site state")
	print("CITY_MAINTENANCE_READINESS_BOUNDED total=",report.total," displayed=",report.rows.size()," state=",before)

func run()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Actual V2 maintenance readiness fixture")
	var s:=Session.new();check(s.configure(w),"Actual independent session")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var home:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(home[0],home[1]),"Genuine thirty-person settlement")
	if s.camp==null:quit(1);return
	var specs:Array=[[Routes.ID,750080,750120],[Routes.ID,750100,750120],["BLD-000001",750120,750120],["BLD-000001",750140,750120],["BLD-000001",750160,750120]]
	var ids:Array=[];var bill:Dictionary={"hazelnut":1200,"spring_water":1200}
	for spec in specs:
		var plan:=place(s,spec[0],spec[1],spec[2]);check(plan.ok,"Actual site planned")
		if not plan.ok:quit(1);return
		ids.append(str(plan.instance.id));var id:String=ids[-1]
		if ids.size()>=4:
			check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":0},0).ok,"Leave one genuine unstaffed unfinished site")
			continue
		check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":4},0).ok,"Actual requested construction workers")
		for stage in s.construction.definition(spec[0]).stages:
			for resource in stage.materials:bill[resource]=int(bill.get(resource,0))+int(stage.materials[resource])
	for resource in bill:check(s.production.credit_external(resource,int(bill[resource]),"fixture:readiness:"+str(resource)),"Finite labelled construction inputs and rations")
	var owner=s.construction;var before:=_state(s)
	check(owner.maintenance_backlog(10000,true).worn_total==0 and _state(s)==before,"No unfinished project or mutation in ready filter")
	var day:=0
	while day<15 and not ids.slice(0,3).all(func(id):return owner.structurally_ready(id)):
		day+=1;check(_advance(s,day),"Actual willing builder calendar")
	if not ids.slice(0,3).all(func(id):return owner.structurally_ready(id)):check(false,"Required paid fixture completed");quit(1);return
	day+=1;check(_advance(s,day),"Real completed day applies ordinary wear")
	var route:String=ids[0];var other_route:String=ids[1];var unfinished:String=ids[3];var unfinished2:String=ids[4];var baseline:Dictionary=owner.maintenance_backlog()
	var report:Dictionary=owner.maintenance_backlog(10000,true);verify_partition(owner,report)
	check(report.worn_total==3 and baseline.total==3 and report.rows.all(func(row):return row.id!=route) and report.blocked.materials>=1,"Actual route is worn but excluded while its exact repair materials missing")
	check(owner.maintenance_repair_quote(route).missing=={"river_gravel":2} and not owner.maintenance_backlog(0,true).ok,"Exact real quote and invalid threshold rejection")
	before=_state(s);var money_before:Dictionary=s.money.snapshot();var commands:Array=[]
	var panel=preload("res://game/scripts/construction_panel.gd").new();root.add_child(panel)
	panel.size=Vector2(300,300);panel.set_mobile_touch_style(48,14)
	check(panel.bind(owner,s.production,func():return s.context(home[0],home[1]),func(raw):commands.append(raw.duplicate(true));return s.command(raw,owner.current_day())),"Actual Projects maintenance panel binds authoritative owner")
	panel._switch_tab(1);panel.show();panel.refresh();panel._maintenance_open.pressed.emit()
	check(panel._maintenance_report.rows==baseline.rows and not panel._maintenance_report.has("ready_only"),"Existing default backlog meaning and shape unchanged")
	panel._maintenance_filter.select(4);panel._maintenance_filter.item_selected.emit(4)
	check(panel._maintenance_report.ready_only and panel._maintenance_filter.custom_minimum_size.y>=48 and panel._maintenance_info.text.contains("Shared stock is not promised") and panel._maintenance_info.text.contains("missing materials"),"Actual touch filter clarifies shared stock, blocked reason and requested position only")
	check(_state(s)==before and commands.is_empty() and s.money.snapshot()==money_before,"Readiness inspection no action or ledger mutation")
	check(s.production.credit_external("river_gravel",2,"fixture:readiness:repair"),"Actual owned repair stock added")
	panel._maintenance_refresh.pressed.emit();report=panel._maintenance_report;verify_partition(owner,report)
	var index:int=report.rows.map(func(row):return str(row.id)).find(route)
	check(index>=0 and report.rows.any(func(row):return row.id==other_route) and s.production.available("river_gravel")==2,"Both exact individual routes appear ready against the same two owned units; no double promise or reservation")
	if index<0:panel.free();quit(1);return
	panel._maintenance_picker.select(index);panel._maintenance_picker.item_selected.emit(index)
	check(s.production.reserve_inputs({"river_gravel":2},"fixture:readiness:other-owned-work"),"Actual separate stock reservation makes ready view stale")
	panel.refresh()
	check(panel._maintenance_select.disabled and owner.is_operational(route) and commands.is_empty(),"Stale same-day stock invalidates UI, no suspension")
	check(s.production.release_reservation("fixture:readiness:other-owned-work"),"Actual reserved supply released")
	panel._maintenance_refresh.pressed.emit();report=panel._maintenance_report
	index=report.rows.map(func(row):return str(row.id)).find(route);check(index>=0,"Replenished exact ready row refresh")
	panel._maintenance_picker.select(index);panel._maintenance_picker.item_selected.emit(index)
	var slots:int=owner.workforce_snapshot().available;var first_slots:=mini(slots,owner.MAX_CREW);var second_slots:=slots-first_slots
	check(slots>0 and second_slots<=owner.MAX_CREW and s.command({"api":1,"action":"set_crew","instance_id":unfinished,"workers":first_slots},day).ok and s.command({"api":1,"action":"set_crew","instance_id":unfinished2,"workers":second_slots},day).ok and owner.workforce_snapshot().available==0,"Actual other projects occupy all requested positions within per-project cap")
	panel._maintenance_select.pressed.emit()
	check(panel._maintenance_report.rows.is_empty() and panel._maintenance_report.blocked.crew_slots==3 and panel._maintenance_info.text.contains("Conditions changed") and owner.is_operational(route) and commands.is_empty(),"Same-day crew change revalidates selection even without stock revision; no automatic repair")
	check(s.command({"api":1,"action":"set_crew","instance_id":unfinished,"workers":0},day).ok and s.command({"api":1,"action":"set_crew","instance_id":unfinished2,"workers":0},day).ok,"Return requested position capacity")
	panel._maintenance_refresh.pressed.emit();report=panel._maintenance_report;verify_partition(owner,report)
	index=report.rows.map(func(row):return str(row.id)).find(route);check(index>=0,"Genuine ready route selectable after crew release")
	if index<0:panel.free();quit(1);return
	panel._maintenance_picker.select(index);panel._maintenance_picker.item_selected.emit(index);before=_state(s)
	panel._maintenance_select.pressed.emit();check(panel._current_instance==route and _state(s)==before and commands.is_empty(),"Select only navigates; exact ordinary repair review still required")
	panel._repair.pressed.emit();check(panel._repair_ticket.ok and panel._repair_ticket.missing.is_empty() and panel._repair.text=="Confirm repair" and _state(s)==before,"Fresh existing exact quote and explicit suspension warning")
	var stock_before:Dictionary=s.production.inventory_snapshot();panel._repair.pressed.emit()
	check(commands.size()==1 and commands[0].action=="repair" and owner.get_instance(route).status=="repairing" and s.production.inventory_snapshot()==stock_before,"Only explicit manual confirm begins existing repair; no instant stock debit")
	check(_advance(s,day+1) and owner.is_operational(route) and owner.get_instance(route).repair_log.size()==1 and s.production.reservation("build:"+route+":repair:1").status=="consumed" and s.production.available("river_gravel")==0,"Actual elapsed named repair consumes correct two finite materials and resumes site")
	check(owner.maintenance_backlog(10000,true).rows.all(func(row):return row.id!=other_route) and owner.get_instance(other_route).repair_serial==0,"Other route no longer ready after real shared stock use; never auto repairs")
	check(s.production.audit().valid and s.money.audit().valid and s.careers.snapshot().shifts.values().any(func(row):return row.role=="builder" and row.station==route),"Real willing labor and stock conservation")
	panel.free();dense_readiness();print("CITY_MAINTENANCE_READINESS_EVIDENCE day=",day+1," repaired=",route," state=",_state(s))
	print("CITY_MAINTENANCE_READINESS_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
