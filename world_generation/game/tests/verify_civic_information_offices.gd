extends "res://game/tests/verify_city_blueprint_planning.gd"
## Paid, completed old exterior becomes an actual civic information location,
## without changing its historic definition or inventing a new service.
const Notice=preload("res://game/scripts/city_public_notice_board.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")

func run()->void:
	var w:=FlatWorld.new()
	check(w.configure_virtual(20261231),"Deterministic city")
	var s:=PlotSession.new()
	check(s.configure(w),"Actual independent owner")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var home:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(home[0],home[1]),"Actual founding")
	if s.camp==null:quit(1);return
	var fingerprint:String=s.construction.catalog_fingerprint()
	for id in Notice.INFORMATION_OFFICES:
		var def:Dictionary=s.construction.definition(id)
		check(Notice.matches(def) and not str(s.research.gates.get(id,"")).is_empty() and Classifier.building(def,s.catalog,s.construction).effects==["civic_information"],"Exact retained information office "+id)
	check(Notice.INFORMATION_OFFICES.size()==20 and not Notice.matches(s.construction.definition("BLD-001121")),"No blanket public-service promotion")
	var id:="BLD-001101"
	var d:Dictionary=s.construction.definition(id)
	s.research.earned=100
	var gate:String=s.research.gates.get(id,"")
	check(_fixture_buy(s.research,gate,1),"Actual ordered Neolithic research with explicit QA RP fixture")
	var totals:Dictionary={"hazelnut":1200,"rainwater":1200}
	for stage in d.stages:
		for res in stage.materials:totals[res]=int(totals.get(res,0))+int(stage.materials[res])
	for res in totals:check(s.production.credit_external(res,int(totals[res]),"fixture:civic-information:"+str(res)),"Explicit finite fixture "+str(res))
	var p:=place(s,id,750050,750050)
	if not p.ok:printerr("PLACE "+str(p))
	check(p.ok,"Real paid existing exterior plan")
	if not p.ok:s.close_site_clearance();quit(1);return
	var site:Dictionary=p.instance
	check(s.command({"api":1,"action":"set_crew","instance_id":site.id,"workers":8},0).ok,"Actual willing construction request")
	var j:=Journal.new();j.observe_calendar(0,s.survival.living_count(),"")
	check(not s.notice_board_view(site.id,site.lat,site.lon,0,j).ok,"Unbuilt site gives no service")
	var day:=0
	while day<20 and not s.construction.is_operational(site.id):
		day+=1;check(_advance(s,day),"Actual elapsed labor");j.observe_calendar(day,s.survival.living_count(),"")
	check(s.construction.is_operational(site.id),"Paid original stages completed")
	var snapshot:=_state(s);var jp:=j.snapshot()
	var r:Dictionary=s.notice_board_view(site.id,site.lat,site.lon,day,j)
	check(r.ok and r.openings.size()==2 and r.policy.tax_rate==0 and r.local_cargo_count==0,"Real service report with actual jobs and no invented cargo")
	var far:Array=w.from_global_meters(750300,750300)
	check(not s.notice_board_view(site.id,far[0],far[1],day,j).ok and not s.notice_board_view(site.id,site.lat,site.lon,day+1,j).ok,"Range and day boundaries")
	check(_state(s)==snapshot and j.snapshot()==jp and s.production.audit().valid and s.construction.catalog_fingerprint()==fingerprint,"No mutation or historical definition/hash change")
	print("CIVIC_INFORMATION_OFFICES_QA checks=",checks," failures=",failures," offices=",Notice.INFORMATION_OFFICES.size()," built_day=",day)
	s.close_site_clearance();quit(1 if failures else 0)
