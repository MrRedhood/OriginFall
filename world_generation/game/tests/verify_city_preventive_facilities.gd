extends "res://game/tests/verify_city_blueprint_planning.gd"
const Preventive=preload("res://game/scripts/city_preventive_care.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_care.gd")
class ModernSession extends Session:
	func current_era()->String:return "Modern"

func run()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20270102),"Controlled city")
	var s:=ModernSession.new();check(s.configure(w),"Real session")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual settlement")
	s.camp.rank=8;s.research.earned=200
	var supplies:Dictionary={"hazelnut":10000,"rainwater":10000}
	for id in Preventive.IDS:
		var d:Dictionary=s.construction.definition(id);var spec:=Preventive.spec(id)
		check(Preventive.matches(d),"Exact original blueprint "+id+" "+str(d.name))
		check(Classifier.building(d,s.catalog,s.construction).effects==["staffed_targeted_preventive_wash"],"True preventive facility")
		check(_fixture_buy(s.research,str(s.research.gates[id]),8) and _fixture_buy(s.research,spec.gate,8),"Ordered existing construction and medicine research")
		for stage in d.stages:
			for res in stage.materials:supplies[res]=int(supplies.get(res,0))+int(stage.materials[res])
	for res in supplies:check(s.production.credit_external(res,int(supplies[res]),"fixture:preventive:"+str(res)),"Explicit finite test stock")
	var sites:Array=[]
	for i in Preventive.IDS.size():
		var p:=place(s,Preventive.IDS[i],750028+i*24,750040)
		check(p.ok,"Actual paid construction")
		if p.ok:
			sites.append(p.instance)
			check(s.command({"api":1,"action":"set_crew","instance_id":p.instance.id,"workers":4},0).ok,"Actual workers")
	if sites.size()!=3:quit(1);return
	var day:=0
	while day<40 and not sites.all(func(b):return s.construction.is_operational(b.id)):
		day+=1;check(_advance(s,day),"Actual construction day")
	for site in sites:
		check(s.construction.is_operational(site.id),"Actual completed facility")
		for stage in s.construction.definition(site.definition_id).stages.size():
			check(s.production.reservation(s.construction._stage_receipt(site.id,stage)).status=="consumed","Paid construction stage")
	var employed:=0
	for site in sites:
		# Controlled prior-day sanitation exposure only. The actual owner,
		# stock and daily survival integration perform every subsequent change.
		for other in sites:s.construction._records[other.id].condition=10000 if other.id==site.id else 0
		var spec:=Preventive.spec(site.definition_id)
		var no_gate:Array=s.current_techs().filter(func(id):return id!="research."+spec.gate)
		check(not s.hygiene._sites(no_gate,s.current_era()).any(func(row):return row.station==site.id),"Missing medicine research blocks service")
		for id in s.survival.states:
			if s.survival.states[id].death_day>=0:continue
			s.survival.states[id].sanitation_exposure=8;s.survival.states[id].illness_days=0;s.survival.states[id].wellbeing=97
		day+=1
		check(_advance(s,day),"Actual live owner advances sanitation and worker day")
		var view:Dictionary=s.hygiene.view()
		var visits:Array=view.visits.filter(func(row):return row.definition_id==site.definition_id)
		check(visits.size()>0 and visits.size()<=int(spec.seats),"Targeted preventive wash ignores wellbeing cutoff for actual exposed citizens")
		for v in visits:
			check(v.station==site.id and v.entity_id in s.hygiene.washed_ids(),"Exact named paid completed wash")
			check(int(s.survival.sanitation_need(v.entity_id).exposure)==6,"Actual survival exposure reduced by two")
		if not visits.is_empty():employed+=1
		var ledger:Dictionary=s.hygiene.snapshot();var history:Dictionary=ledger.history[str(day)]
		check(history.get("preventive",0)==visits.size() and history.get("wash",0)==0 and not history.has("wash_sites"),"Distinct paid preventive lane never creates bathhouse wastewater")
		var receipt:Dictionary=s.production.reservation(s.hygiene._receipt(day,history))
		check(receipt.status=="consumed" and receipt.requirements=={"rainwater":2*visits.size()} and s.production.audit().valid,"Exact finite water debit")
		var restored:=Hygiene.new(w,s.production,s.construction,s.camp)
		check(restored.restore(JSON.parse_string(JSON.stringify(ledger)),day,s.survival,s.production.snapshot()),"Typed preventive owner restores")
		check(restored.validate_research(s.research.purchased),"Exact historical paid site, gate and receipt")
		var malformed:Dictionary=ledger.duplicate(true);malformed.history[str(day)].preventive_sites[site.id]+=1
		check(not Hygiene.new(w,s.production,s.construction,s.camp).restore(malformed,day,s.survival,s.production.snapshot()),"Reject falsified preventive site count")
	check(employed==3,"All three genuine preventive service owners operated")
	var drain:int=s.production.available("rainwater")-s.survival.living_count()
	if drain>0:check(s.production.reserve_inputs({"rainwater":drain},"fixture:reserve-pressure") and s.production.consume_reservation("fixture:reserve-pressure"),"Controlled reserve pressure")
	for id in s.survival.states:
		if s.survival.states[id].death_day<0:s.survival.states[id].sanitation_exposure=8
	day+=1
	check(_advance(s,day) and s.hygiene.washed_ids().is_empty(),"Protect the living-resident water ration; no unfunded washes")
	print("CITY_PREVENTIVE_FACILITIES_QA checks=",checks," failures=",failures," served=",employed," day=",day)
	s.close_site_clearance();quit(1 if failures else 0)
