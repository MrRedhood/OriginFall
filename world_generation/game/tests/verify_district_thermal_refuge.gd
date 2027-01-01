extends "res://game/tests/verify_city_blueprint_planning.gd"

class DistrictWorld extends FlatWorld:
	var cold_day:=10000000
	var second_cold_day:=10000000
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var row:Dictionary=super.sample(lat,lon,day)
		var offset:int=day-180-cold_day
		row.climate.temperature_c=8.0 if offset==0 or day==180+second_cold_day else (36.0 if offset in [1,2,3] else 20.0)
		row.climate.humidity=.85 if offset==2 else .35
		return row
class DistrictSession extends Session:
	func current_era()->String:return "Modern"

func run()->void:
	var w:=DistrictWorld.new();check(w.configure_virtual(20261231),"Controlled actual V2 terrain")
	var s:=DistrictSession.new();check(s.configure(w),"Actual independent owner")
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual thirty citizens")
	if not s.ready or s.camp==null:quit(1);return
	s.research.earned=1000
	var gate:String=s.construction.research_family(Thermal.DISTRICT)
	check(not gate.is_empty() and _fixture_buy(s.research,gate,8),"Original ordered construction research")
	check(_fixture_buy(s.research,Thermal.DISTRICT_GATE,8),"Ordered Modern fuel energy gate")
	var d:Dictionary=s.construction.placement_definition(Thermal.DISTRICT)
	check(Classifier.building(s.construction.definition(Thermal.DISTRICT),s.production.catalog,s.construction).get("status")==Classifier.PLAYABLE,"Exact playable record")
	var bill:Dictionary={"hazelnut":20000,"spring_water":20000}
	for stage in d.stages:
		for res in stage.materials:bill[res]=int(bill.get(res,0))+int(stage.materials[res])
	for res in bill:check(s.production.credit_external(res,int(bill[res]),"fixture:district:"+str(res)),"Finite actual stage/ration stock "+str(res))
	var plan:=place(s,Thermal.DISTRICT,750030,750000)
	check(plan.ok,"Actual paid district refuge "+str(plan.get("reason","")))
	if not plan.ok:quit(1);return
	var id:String=str(plan.instance.id);var point:Array=[float(plan.instance.lat),float(plan.instance.lon)]
	check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":8},0).ok,"Real named construction crew")
	var day:=0
	while day<45 and not s.construction.is_operational(id):
		day+=1;check(_advance(s,day),"Named calendar construction day")
	check(s.construction.is_operational(id),"Actual completed plant")
	if not s.construction.is_operational(id):quit(1);return
	w.cold_day=day+1
	check(s.production.credit_external(Thermal.FUEL,4,"fixture:district:heat"),"Four finite fuel units")
	check(s.production.credit_external(Thermal.COOLANT,8,"fixture:district:cool"),"Eight finite cooling water units")
	day+=1;check(_advance(s,day),"Cold day actual thermal survival")
	var cover:Dictionary=s.survival.thermal.coverage_site(id,day,"heat")
	check(cover.active and cover.served==28 and cover.capacity==60 and s.survival.thermal.fuel_on_day(day)==4 and s.production.available(Thermal.FUEL)==0,"Cold heat: exact residents and four purchased firewood")
	check(s.survival.thermal.coverage_site(id,day,"cool").active==false,"No fictitious simultaneous cooling")
	check(s.planning_coverage(point,"heat",day).summary.active_today==1,"Actual heat coverage overlay")
	var edge:Array=w.geodesic(point[0],point[1],65.0,0)
	check(s.planning_coverage(edge,"heat",day).cells[40].grade==0,"Outside 64m service")
	var before_water:int=s.production.available(Thermal.COOLANT)
	day+=1;check(_advance(s,day),"Dry-hot day actual thermal survival")
	cover=s.survival.thermal.coverage_site(id,day,"cool")
	check(cover.active and cover.served==28 and cover.capacity==40 and s.survival.thermal.cooling_on_day(day)==8 and s.production.available(Thermal.COOLANT)==before_water-8,"Dry heat: eight consumed cooling units, 30 actual residents")
	check(s.survival.thermal_status(s.survival.states.keys()[0]).feels=="comfortable","Actual normalized thermal wellbeing")
	var peer:=Survival.new(w,s.production,s.construction,s.camp)
	var snapshot:Dictionary=s.survival.snapshot()
	var prod:Dictionary=s.production.snapshot()
	check(peer.restore(JSON.parse_string(JSON.stringify(snapshot)),day,prod) and peer.thermal.validate_research(s.current_techs(),s.research.purchased),"Exact full survival owner save restoration; separate ration and cooling count")
	var late:Dictionary=s.research.purchased.duplicate();late[Thermal.DISTRICT_GATE]=day
	check(not peer.thermal.validate_research(s.current_techs(),late),"Forged late research cannot authorize historical service")
	var forged:Dictionary=JSON.parse_string(JSON.stringify(snapshot))
	forged.thermal.district_history[str(day)][id]="heat"
	check(not peer.restore(forged,day,prod),"Forged paid cooling mode rejected")
	check(s.production.credit_external(Thermal.COOLANT,8,"fixture:district:humid"),"Eight finite units remain reserved for later weather")
	before_water=s.production.available(Thermal.COOLANT)
	day+=1;check(_advance(s,day),"Humid-hot day")
	check(not s.survival.thermal.coverage_site(id,day,"cool").active and s.production.available(Thermal.COOLANT)==before_water,"Humid weather prevents evaporative operation")
	# No rainwater spare: directly ask actual owner with drinking allocation
	# that exhausted available coolant. Read-only, no side effect.
	var people:Array=s.survival.states.keys()
	var positions:Dictionary={}
	for resident in people:positions[resident]={"lat":camp[0],"lon":camp[1],"kind":"camp","id":""}
	var plan_no_water:Dictionary=s.survival.thermal.prepare(day+1,positions,people,s.current_techs(),{}, {Thermal.COOLANT:before_water})
	check(plan_no_water.ok and plan_no_water.cooling==0 and plan_no_water.district.is_empty() and s.production.available(Thermal.COOLANT)==before_water,"Drinking allocation always precedes cooling")
	var blocked:Dictionary=s.survival.thermal.prepare(day+1,positions,people,s.current_techs().filter(func(value):return value!="research."+Thermal.DISTRICT_GATE))
	check(blocked.ok and blocked.district.is_empty(),"No service when Modern Energy operation research is absent")
	var hearth_bill:Dictionary={}
	for stage in s.construction.placement_definition(Thermal.HEAT_ID).stages:
		for res in stage.materials:hearth_bill[res]=int(hearth_bill.get(res,0))+int(stage.materials[res])
	for res in hearth_bill:check(s.production.credit_external(res,int(hearth_bill[res]),"fixture:district:hearth:"+str(res)),"Actual second hearth material")
	var hearth:=place(s,Thermal.HEAT_ID,750008,750000)
	check(hearth.ok,"Actual nearer starter hearth")
	if not hearth.ok:quit(1);return
	var heater:String=str(hearth.instance.id)
	check(s.command({"api":1,"action":"set_crew","instance_id":heater,"workers":4},day).ok,"Named paid hearth crew")
	var horizon:=day+30
	while day<horizon and not s.construction.is_operational(heater):
		day+=1;check(_advance(s,day),"Actual paid hearth construction")
	check(s.construction.is_operational(heater),"Second hearth complete")
	w.second_cold_day=day+1
	check(s.production.credit_external(Thermal.FUEL,5,"fixture:district:mixed-heat"),"Finite mixed daily heat fuel")
	day+=1;check(_advance(s,day),"Actual mixed heater day")
	check(s.survival.thermal.coverage_site(heater,day,"heat").served==15 and s.survival.thermal.coverage_site(id,day,"heat").served==13 and s.survival.thermal.fuel_on_day(day)==5 and s.production.available(Thermal.FUEL)==0,"Legacy hearth and new district share one exact paid receipt without double use")
	peer=Survival.new(w,s.production,s.construction,s.camp)
	check(peer.restore(JSON.parse_string(JSON.stringify(s.survival.snapshot())),day,s.production.snapshot()),"Mixed original hearth and district history round-trip")
	check(s.production.audit().valid,"Global stock conserved")
	print("DISTRICT_REFUGE_QA checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
