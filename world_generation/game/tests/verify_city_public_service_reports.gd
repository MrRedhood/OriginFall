extends "res://game/tests/verify_city_blueprint_planning.gd"
const Notice=preload("res://game/scripts/city_public_notice_board.gd")
const Public=preload("res://game/scripts/city_public_service_report.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
class ModernSession extends Session:
	func current_era()->String:return "Modern"
func run()->void:
	var w:=FlatWorld.new()
	check(w.configure_virtual(20270102),"Controlled flat city")
	var s:=ModernSession.new()
	check(s.configure(w),"Actual owner")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual camp")
	if s.camp==null:quit(1);return
	# Explicit test-only advanced age and research-point fixture. Real
	# placement, research purchase and construction consume ordinary stock.
	s.camp.rank=8;s.camp.era="Modern";s.research.earned=1000
	var count:=0;var supplies:Dictionary={"rainwater":16000,"hazelnut":16000}
	var specs:Array=[]
	for n in range(1121,1151):
		var id:="BLD-%06d"%n
		var def:Dictionary=s.construction.definition(id)
		var spec:=Public.spec(id)
		var gate:String=s.research.gates.get(id,"")
		check(not spec.is_empty() and def.name==spec.name and Notice.matches(def) and not gate.is_empty(),"Exact original public service definition "+id)
		check(Classifier.building(def,s.catalog,s.construction).effects==["civic_information"],"Catalog uses real public report "+id)
		check(_fixture_buy(s.research,gate,s.camp.rank),"Ordered research "+id)
		for stage in def.stages:
			for material in stage.materials:supplies[material]=int(supplies.get(material,0))+int(stage.materials[material])
		specs.append(id)
	# Separate wrong identity and name cases stay blocked.
	check(Public.spec("BLD-001151").is_empty() and Public.spec("BLD-abc").is_empty() and not Notice.matches(s.construction.definition("BLD-001151")),"Unrelated identity excluded")
	var forged:Dictionary=s.construction.definition(specs[0]);forged.name="Wrong"
	check(not Notice.matches(forged),"Renamed lookalike rejected")
	for material in supplies:check(s.production.credit_external(material,int(supplies[material]),"fixture:public-service:"+str(material)),"Finite test supply "+material)
	var sites:Array=[]
	for i in specs.size():
		var p:=place(s,specs[i],750035+(i%6)*24,750035+floori(float(i)/6)*24)
		check(p.ok,"Paid public site "+str(specs[i])+" "+str(p.get("reason",""))+" "+str(p.get("blockers",p.get("assessment",{}))))
		if not p.ok:continue
		sites.append(p.instance)
		check(s.command({"api":1,"action":"set_crew","instance_id":p.instance.id,"workers":0},0).ok,"Initially no assigned build crew")
	var journal:=Journal.new();journal.observe_calendar(0,s.survival.living_count(),"")
	for site in sites:check(not s.notice_board_view(site.id,site.lat,site.lon,0,journal).ok,"Unbuilt report unavailable")
	var day:=0
	while day<150:
		var unfinished:Array=[]
		for site in sites:
			if not s.construction.is_operational(site.id):unfinished.append(site)
		if unfinished.is_empty():break
		for site in unfinished.slice(0,3):
			check(s.command({"api":1,"action":"set_crew","instance_id":site.id,"workers":4},day).ok,"Actual requested labor")
		day+=1
		check(_advance(s,day),"Actual settled day "+str(day))
		journal.observe_calendar(day,s.survival.living_count(),"")
		if not s.synchronized(day):break
	for site in sites:
		check(s.construction.is_operational(site.id),"Paid complete public site "+str(site.definition_id))
		var before:=_state(s);var js:=journal.snapshot()
		var report:Dictionary=s.notice_board_view(site.id,site.lat,site.lon,day,journal)
		check(report.get("ok",false) and report.has("public_service"),"Actual site report "+str(site.definition_id))
		if not report.has("public_service"):continue
		var spec:=Public.spec(site.definition_id)
		var r:Dictionary=report.public_service
		check(r.name==spec.name and r.mode==spec.mode and r.domain==spec.domain and r.radius==spec.radius,"Domain and mode identity")
		check(not r.metrics.is_empty() and r.local.nearby>=r.local.operational and r.local.repair_cases.size()<=Public.LIMIT,"Bounded live evidence")
		if spec.kind==1:check(r.has("inspection") and r.inspection.size()<=Public.LIMIT,"Inspection contains real bounded repair cases")
		if spec.kind==2:check(r.has("coordination") and not r.coordination.is_empty(),"Actual role coordination")
		check(Notice.text(report).contains(spec.name) and Notice.text(report).contains("Read-only"),"Correct UI text and truthful scope")
		var far:Array=w.from_global_meters(750400,750400)
		check(not s.notice_board_view(site.id,far[0],far[1],day,journal).ok,"Range denies remote use")
		check(not s.notice_board_view(site.id,site.lat,site.lon,day+1,journal).ok,"Future day denied")
		check(_state(s)==before and journal.snapshot()==js and s.production.audit().valid,"Report does not mutate owner")
		for i in s.construction.definition(site.definition_id).stages.size():
			check(s.production.reservation(s.construction._stage_receipt(site.id,i)).get("status")=="consumed","Exact material stage payment")
		count+=1
	check(count==30,"All thirty public service sites verified")
	print("CITY_PUBLIC_SERVICE_REPORTS_QA checks=",checks," failures=",failures," completed=",count," days=",day)
	s.close_site_clearance();quit(1 if failures else 0)
