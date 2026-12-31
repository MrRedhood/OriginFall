extends "res://game/tests/verify_commissioned_wrought_iron.gd"
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const ResearchOwner=preload("res://game/scripts/settlement_research.gd")

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual current complete city"):quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual 30 founders"):quit(1);return
	s.set_site_async_generation(false)
	var r=s.research
	var nodes:int=r.nodes.size();var playable:=0;var references:=0;var prerequisites:=0
	var costs:Dictionary={}
	for id in r.nodes:
		var n:Dictionary=r.nodes[id]
		ck(n.cost>=1 and n.cost<=5,"Actual full research cost "+str(id))
		costs[str(n.cost)]=int(costs.get(str(n.cost),0))+1
		if n.playability=="playable":playable+=1
		else:references+=1
		var current:String=str(n.prior);var seen:Array=[id]
		if not current.is_empty():prerequisites+=1
		while not current.is_empty():
			if not ck(r.nodes.has(current) and current not in seen and int(r.nodes[current].rank)<=int(r.nodes[seen.back()].rank),"Actual ordered predecessor "+str(id)):quit(1);return
			seen.append(current);current=str(r.nodes[current].prior)
	ck(r.points()==0 and int(r.fallback_work)==0 and r.active_tiers(s.construction,30).is_empty(),"No opening points, no free school")
	ck(r.buy("medicine_novice",s.camp.rank,0).ok==false,"No early free points")
	if not ck(gather_other_stock(w,s,e) and gather_mineral(w,s,"river_pebble",[43804466,87596256],45) and gather_mineral(w,s,"alluvial_clay",[43804467,87596256],15),"Actual finite collected stock for two paid buildings"):quit(1);return
	# Leave real idle days before any school to demonstrate the fallback.
	var day:=1
	if not ck(day_to(e,s,day) and r.fallback_work==100 and r.tier_work.starter==0,"Actual unaided independent completed day pays 100 work only"):quit(1);return
	var first:=paid_plan(w,s,"BLD-000031",camp,day,8)
	if not ck(not first.is_empty(),"First actual ordinary starter hearth paid placement"):quit(1);return
	while day<15:
		day+=1
		if not ck(day_to(e,s,day),"Actual first construction/work day "+str(day)):quit(1);return
		if s.construction.is_operational(first.id):break
	if not ck(s.construction.is_operational(first.id) and construction_bills(s,first),"First starter building fully paid"):quit(1);return
	var active_day:=day
	ck(r.active_tiers(s.construction,s.living_population(),s.education.practical_staffed_ids()).has("starter"),"Actual starter tier active")
	ck(s.education.teacher_assignments().is_empty(),"Ordinary all-adult hearth currently has no actual pupils/teacher")
	var one_start:int=r.tier_work.starter
	var fallback:int=r.fallback_work
	day+=1
	if not ck(day_to(e,s,day) and r.tier_work.starter-one_start==100 and r.fallback_work==fallback,"Actual ordinary school contributes exactly 100 work, no teacher attendance fabricated"):quit(1);return
	var second:=paid_plan(w,s,"BLD-000031",camp,day,8)
	if not ck(not second.is_empty() and second.id!=first.id,"Second exact ordinary starter paid placement"):quit(1);return
	while day<25:
		var old:int=r.tier_work.starter
		day+=1
		if not ck(day_to(e,s,day) and r.tier_work.starter-old==100 and r.fallback_work==fallback,"Same-tier second construction cannot stack daily research "+str(day)):quit(1);return
		if s.construction.is_operational(second.id):break
	if not ck(s.construction.is_operational(second.id) and construction_bills(s,second),"Second real school fully paid"):quit(1);return
	var two_start:int=r.tier_work.starter
	day+=1
	if not ck(day_to(e,s,day) and r.tier_work.starter-two_start==100 and r.active_tiers(s.construction,s.living_population(),s.education.practical_staffed_ids())=={"starter":true},"Two real completed same-tier buildings produce one daily 100-work clock"):quit(1);return
	ck(r.points()==0 and r.institute_bonus(s.construction,s.living_population())==0,"No premature point or phantom institute bonus")
	var before:=checkpoint(w,s,e,camp)
	var loaded:=s.load_snapshot(before)
	print("RESEARCH_RESTORE empty=",loaded.is_empty()," status=",s.save_status," before=",before.research," after=",s.research.snapshot())
	if not ck(not loaded.is_empty() and JSON.parse_string(JSON.stringify(s.research.snapshot(),"",true,true))==before.research,"Real full city research ledger save roundtrip"):quit(1);return
	e=loaded.ecology
	var clocks:Dictionary={}
	for speed in [1,2,3,4,5,8,30,120]:
		var elapsed:=0.0;var months:=0;var period:=0.0
		for d in 365:
			period+=Calendar.day_seconds(d)/float(speed)
			elapsed+=Calendar.day_seconds(d)/float(speed)
			if Calendar.date(d+1).month!=Calendar.date(d).month:
				ck(absf(period-180.0/float(speed))<.000001,"Exact nominal civil month at speed "+str(speed))
				period=0;months+=1
		ck(months==12 and absf(elapsed-2160.0/float(speed))<.000001,"Exact nominal 12-month year at speed "+str(speed))
		clocks[str(speed)]=elapsed
	# Long-term daily receipts and cap caveat are observable, not a campaign promise.
	print("RESEARCH_ACTUAL_CATALOG total=",nodes," playable=",playable," reference=",references," branches=",r.branches.size()," prerequisites=",prerequisites," costs=",costs)
	print("RESEARCH_ACTUAL_LIVE first_school_day=",active_day," two_school_day=",day," tiers=",s.research.tier_work," fallback_work=",s.research.fallback_work," points=",s.research.points()," teachers=",s.education.teacher_assignments().size()," receipts=",s.production.ledger_capacity_counts().receipts," nominal_year_seconds=",clocks)
	print("RESEARCH_TIER_LIVE_QA checks=",checks," failures=",failures)
	s.close_site_clearance();quit(int(failures>0))
