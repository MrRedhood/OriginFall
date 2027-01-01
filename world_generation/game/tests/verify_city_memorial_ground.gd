extends "res://game/tests/verify_city_blueprint_planning.gd"
const Memorial=preload("res://game/scripts/city_memorial_ground.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
class ModernSession extends Session:
	func current_era()->String:return "Modern"

func run()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20270102),"Controlled settlement")
	var s:=ModernSession.new();check(s.configure(w),"Actual independent session")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Real founding")
	s.camp.rank=8;s.research.earned=200
	var d:Dictionary=s.construction.definition(Memorial.ID)
	var capacity:=Memorial.capacity(d)
	check(Memorial.matches(d) and capacity>0 and capacity<24,"Exact retained finite memorial site")
	check(Classifier.building(d,s.catalog,s.construction).effects==["finite_memorial_burial"],"Actual cemetery playability")
	var gate:String=s.research.gates[Memorial.ID]
	check(_fixture_buy(s.research,gate,8),"Actual ordered original research")
	var supplies:Dictionary={"hazelnut":20000,"rainwater":20000,"river_pebble":2*(capacity+2),"oak_branch":capacity+2}
	for stage in d.stages:
		for res in stage.materials:supplies[res]=int(supplies.get(res,0))+int(stage.materials[res])
	for res in supplies:check(s.production.credit_external(res,int(supplies[res]),"fixture:memorial:"+str(res)),"Actual finite stock")
	var result:=place(s,Memorial.ID,750042,750042)
	check(result.ok,"Actual cemetery paid placement")
	if not result.ok:quit(1);return
	var site:Dictionary=result.instance
	check(s.command({"api":1,"action":"set_crew","instance_id":site.id,"workers":8},0).ok,"Named construction workforce request")
	var day:=0
	while day<30 and not s.construction.is_operational(site.id):
		day+=1;check(_advance(s,day),"Real construction day")
	check(s.construction.is_operational(site.id),"Actual completed cemetery")
	for stage in d.stages.size():check(s.production.reservation(s.construction._stage_receipt(site.id,stage)).status=="consumed","Exact material stage consumed")
	check(s.civic.view().memorialized_total==0,"No fictional deaths or burials at opening")
	# Introduce only a test-only family relationship using the actual family
	# registry. All subsequent deaths are emitted by actual survival.
	var f=s.survival.families
	var child:Dictionary=f._write_birth("camp-30",{"father_id":"camp-01","conception_day":day-275},day-1)
	s.survival.states[child.entity_id]=Survival._initial_state()
	var before_lifetime:int=s.survival.lifetime_resident_count()
	var victims:Array=[]
	for i in range(1,capacity+2):
		var id:="camp-%02d"%i
		victims.append(id);s.survival.states[id].thirst=10
	var rain:int=s.production.available("rainwater")
	check(s.production.reserve_inputs({"rainwater":rain},"fixture:no-drinking-water") and s.production.consume_reservation("fixture:no-drinking-water"),"Controlled lack of drinking water")
	day+=1
	check(_advance(s,day),"Actual survival records dehydration deaths")
	for id in victims:
		var p:Dictionary=s.survival.resident_profile(id)
		check(not p.alive and p.death_day==day and p.cause=="dehydration","Actual citizen death cause, never fabricated "+id)
	check(s.civic.view().memorialized_total==0,"Burial waits for prior completed death registry")
	check(s.production.credit_external("rainwater",5000,"fixture:restored-drinking-water"),"Controlled replenishment")
	var dead_day:=day;var pebble:int=s.production.available("river_pebble");var branch:int=s.production.available("oak_branch")
	var memorial_ids:Dictionary={};var mourning:=false
	for n in capacity+2:
		day+=1
		check(_advance(s,day),"Actual memorial workday")
		var view:Dictionary=s.civic.view()
		for burial in view.burials_today:
			var original:Dictionary=s.survival.resident_profile(burial.resident)
			check(not memorial_ids.has(burial.resident) and burial.station==site.id and not original.alive and burial.name==original.display_name and burial.profession==original.profession and burial.cause==original.cause and burial.death_day==dead_day,"Exact death identity and one burial")
			memorial_ids[burial.resident]=true
			var staff:Array=s.civic.staff_assignments()
			check(staff.any(func(r):return r.entity_id==burial.worker and r.station==site.id) and s.careers.profile(burial.worker).current_station==site.id,"Real willing named work shift owns burial")
			if burial.resident=="camp-01":
				check(child.entity_id in burial.mourners and s.civic.benefits().get(child.entity_id)==Memorial.RELIEF,"Only genuine living kin get one-time wellbeing support")
				if child.entity_id in burial.mourners:mourning=true
			var h:Dictionary=s.civic.snapshot().history[str(day)]
			var receipt:Dictionary=s.production.reservation(s.civic._receipt(day,0,{},h.burials))
			check(receipt.status=="consumed" and receipt.requirements==Memorial.MATERIALS,"Exact finite burial material debit")
		check(s.survival.lifetime_resident_count()==before_lifetime,"No lifetime identity deleted")
	check(mourning and memorial_ids.size()==capacity and s.civic.view().memorial_waiting>=1,"Finite full ground, actual unburied queue and family memorial support")
	check(s.production.available("river_pebble")==pebble-2*capacity and s.production.available("oak_branch")==branch-capacity and s.production.audit().valid,"No additional stock debit after cemetery full")
	check(not s.construction.demolition_quote(site.id,s.current_techs()).ok,"Permanent occupied cemetery cannot be demolished")
	var state:Dictionary=s.civic.snapshot()
	var loaded:=Civic.new(w,s.production,s.construction)
	check(loaded.restore(JSON.parse_string(JSON.stringify(state)),day,s.survival,s.production.snapshot()) and loaded.validate_dispensary_research(s.research.purchased),"Typed burial history validates real deaths, paid materials and ordered research")
	check(loaded.view().memorialized_total==capacity and loaded.view().memorial_waiting>=1,"Finite graves retained in owner restore")
	var corrupted:Dictionary=state.duplicate(true)
	var key:String=corrupted.history.keys()[0]
	while not corrupted.history[key].has("burials"):
		var keys:Array=corrupted.history.keys();key=keys[keys.find(key)+1]
	corrupted.history[key].burials[0].cause="invented"
	check(not Civic.new(w,s.production,s.construction).restore(corrupted,day,s.survival,s.production.snapshot()),"False death cause rejected")
	var no_gate:Dictionary=s.research.purchased.duplicate(true);no_gate.erase(gate)
	check(not loaded.validate_dispensary_research(no_gate),"Missing research cannot validate paid cemetery use")
	var events:Array=s.civic.report_since(dead_day)
	check(events.filter(func(e):return str(e.key).begins_with("memorial:")).size()==capacity,"All actual burials in event stream")
	print("CITY_MEMORIAL_GROUND_QA checks=",checks," failures=",failures," capacity=",capacity," buried=",memorial_ids.size()," waiting=",s.civic.view().memorial_waiting)
	s.close_site_clearance();quit(1 if failures else 0)
