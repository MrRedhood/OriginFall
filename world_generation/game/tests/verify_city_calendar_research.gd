extends "res://game/tests/verify_construction.gd"
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const Cultivation=preload("res://game/scripts/cultivation.gd")
class VirtualFixture extends FixtureWorld:
	func virtual_contract()->String:return "originfall.virtual_square.v2"

func run()->void:
	var month:=0.0;var count:=0
	for d in 365:
		month+=Calendar.day_seconds(d)
		if Calendar.date(d+1).month!=Calendar.date(d).month:
			check(absf(month-180.0)<0.000001,"exact 180-second month at 1x")
			month=0;count+=1
	check(count==12 and Calendar.date(365).year==2,"12 months civil calendar")
	for asset in Calendar.SOW:
		check(Calendar.HARVEST.has(asset),"Crop has sow and harvest windows "+asset)
		for day in [0,49,141,240,364]:
			var start:=Calendar.first_harvest_day(asset,day)
			check(start>=day and start<=day+365 and Calendar.harvest_allowed(asset,start),"Exact next seasonal harvest")
	var crop:=Cultivation.new(null,null,null)
	var row:Dictionary={"id":"PLOT-00001","planted_day":0,"harvest_day":-1,"seasonal_policy":Cultivation.CITY_SEASON_POLICY}
	var mature:=Cultivation.MATURITY_DAYS
	var start:=Calendar.first_harvest_day(Cultivation.ASSET,mature)
	check(crop._window_start(row)==start and crop._state(row,start)=="ready","Mature orchard waits until eligible seasonal harvest")
	if start>mature:check(crop._state(row,mature)=="season_wait","Off-season mature crop cannot be harvested")
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=preload("res://game/scripts/campus_catalog.gd").expand(def_data)
	def_data=preload("res://game/scripts/civic_catalog.gd").expand(def_data)
	var world:=VirtualFixture.new()
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,2)
	owner.assign_camp([0.0,0.0])
	var research:=Research.new();research.bind(owner,catalog,preload("res://game/scripts/independent_session.gd").TECHS)
	check(research.locked_building("BLD-000031").is_empty() and research.locked_building("BLD-910003")=="Novice Medicine" and research.locked_building("BLD-000116")=="Novice Medicine","Starter school free research; shared medicine gate")
	check(not research.buy("medicine_novice",0,0).ok and research.points()==0,"No free technology points")
	var locked:Dictionary=owner.assess("BLD-910003",200.0/world.radius,0.0,0,research.techs(),"Stone Age")
	check(not locked.ok and "research" in " ".join(locked.get("blockers",[])).to_lower(),"Actual clinic placement authority rejects unresearched medicine")
	add_materials(stock,owner.definition("BLD-000031"),"school",8)
	var built:Dictionary=owner.place("BLD-000031",100.0/world.radius,0.0,0,research.techs())
	check(built.ok,"Actual starter education hearth planned")
	if not built.ok:quit(1);return
	var id:String=built.instance.id
	check(owner.set_crew(id,0).ok,"Unassigned actual building")
	var journal:=Journal.new();journal.observe_calendar(0,30,"")
	journal.observe_projects(0,owner.settlement_needs_snapshot(),owner)
	check(journal.pending.get("id","")==id,"Actual project raises decision")
	var assigned:Dictionary=owner.set_crew(id,2)
	journal.resolve(0,"two",assigned)
	check(assigned.ok and journal.pending.is_empty() and owner.get_instance(id).crew==2,"Decision committed actual crew order")
	for day in range(1,7):
		check(advance(owner,day,48,true),"Real day "+str(day))
		research.advance_day(day,owner,30)
		journal.observe_calendar(day,30,"")
		journal.observe_projects(day,owner.settlement_needs_snapshot(),owner)
		var earned:=research.earned;research.advance_day(day,owner,30)
		check(research.earned==earned,"Daily points never double-credit")
	check(owner.is_operational(id) and research.points()>=3,"Operational school earns points on real elapsed days")
	check(journal.entries.any(func(e):return str(e.text).contains("completed.")),"Project result recorded")
	var before:=research.points();var purchase:=research.buy("medicine_novice",0,6)
	check(purchase.ok and research.points()==before-3,"One real point purchase")
	check(research.locked_building("BLD-910003").is_empty() and research.locked_building("BLD-000116").is_empty(),"Both related medicine buildings opened")
	check(research.techs().has("research.medicine_novice"),"Actual placement permission token")
	var clinic:Dictionary=owner.assess("BLD-910003",200.0/world.radius,0.0,6,research.techs(),"Stone Age")
	var herbal:Dictionary=owner.assess("BLD-000116",300.0/world.radius,0.0,6,research.techs(),"Stone Age")
	check(clinic.ok and herbal.ok,"Both concrete building placement authorities accept purchased novice family")
	check(not research.buy("medicine_novice",0,6).ok and research.points()==before-3,"No duplicate purchase")
	check(not research.buy("medicine_advanced",0,6).ok,"Advanced medicine prerequisite and era")
	var snapshot:=research.snapshot()
	var restored:=Research.new();restored.bind(owner,catalog,research.starter)
	check(restored.restore(snapshot,6,0,research.starter) and restored.snapshot()==snapshot,"Research ledger exact restore")
	var bad:=snapshot.duplicate(true);bad.spent=999
	check(not restored.restore(bad,6,0,research.starter),"Corrupt research balance refused")
	var history:=journal.snapshot();var new_journal:=Journal.new()
	check(new_journal.restore(history,6) and new_journal.snapshot()==history,"Event journal exact restore")
	new_journal.observe_calendar(365,30,"Storm")
	check(new_journal.entries.any(func(e):return e.kind=="calendar") and new_journal.entries.any(func(e):return e.kind=="season"),"Month/season arrivals in history")
	print("CITY_CALENDAR_RESEARCH_QA checks=",tested," failures=",failed," families=",research.nodes.size()," gated_buildings=",research.gates.size()," points=",research.points())
	quit(1 if failed else 0)
