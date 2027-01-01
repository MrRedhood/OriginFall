extends "res://game/tests/verify_city_blueprint_planning.gd"
const Refuge=preload("res://game/scripts/city_weather_refuge.gd")
class WeatherWorld extends FlatWorld:
	var alert_day:=1000000
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var q:Dictionary=super.sample(lat,lon,day)
		var offset:int=day-180-alert_day
		q.climate.temperature_c=-10.0 if offset in [0,2] else 20.0
		q.climate.storm=offset in [0,2]
		if offset==2:q.water="lake"
		return q
class ModernSession extends Session:
	func current_era()->String:return "Modern"

func run()->void:
	var w:=WeatherWorld.new();check(w.configure_virtual(20270102),"Actual controlled V2 weather")
	var s:=ModernSession.new();check(s.configure(w),"Actual independent city session")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual 30 citizen camp")
	s.camp.rank=8;s.research.earned=1000
	var d:Dictionary=s.construction.definition(Refuge.ID)
	check(Refuge.matches(d) and Classifier.building(d,s.catalog,s.construction).effects==["temporary_weather_refuge"],"Exact retained paid emergency shelter classified for honest weather service")
	var gate:String=s.construction.research_family(Refuge.ID)
	check(not gate.is_empty() and _fixture_buy(s.research,gate,8),"Ordered research fixture")
	var supplies:Dictionary={"hazelnut":5000,"spring_water":5000}
	for stage in d.stages:
		for res in stage.materials:supplies[res]=int(supplies.get(res,0))+int(stage.materials[res])
	for res in supplies:check(s.production.credit_external(res,int(supplies[res]),"fixture:weather-refuge:"+str(res)),"Finite paid material or ration "+str(res))
	var plan:=place(s,Refuge.ID,750030,750000)
	check(plan.ok,"Actual original paid shelter")
	if not plan.ok:printerr(plan);quit(1);return
	var id:String=plan.instance.id
	check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":8},0).ok,"Real named construction work")
	var day:=0
	while day<45 and not s.construction.is_operational(id):
		day+=1;check(_advance(s,day),"Actual paid construction day")
	check(s.construction.is_operational(id),"Actual completed roofed emergency site")
	var before:Dictionary=s.survival.thermal.refuge_view(id,day)
	check(before.served==0 and s.survival._housing_capacity()==0 and s.survival.families.residences.is_empty(),"Comfortable weather no admission and no fake registered beds")
	w.alert_day=day+1
	day+=1;check(_advance(s,day),"Actual cold storm daily survival")
	var report:Dictionary=s.survival.thermal.refuge_view(id,day)
	check(report.served==20 and report.capacity==20 and report.operational and report.researched,"20 actual daily temporary admissions at paid site")
	var sheltered:=0;var outside:=0;var transit:=0;var representative:Dictionary={}
	var exposed_id:=""
	for resident in s.survival.states:
		var status:Dictionary=s.survival.thermal_status(resident)
		if status.get("location_kind")=="evacuation":
			sheltered+=1
			check(status.location_id==id and not s.survival.states[resident].sheltered and int(s.survival.states[resident].cold)==1,"Actual existing indoor cold exposure mitigation; no permanent occupancy")
			representative=status
		elif status.get("location_kind") in ["camp","transit"]:
			outside+=1;exposed_id=str(resident)
			if status.location_kind=="transit":transit+=1
			check(int(s.survival.states[resident].cold)>=3,"Actual remaining exposed residents retain outdoor cold risk")
	check(sheltered==20 and outside==10 and s.survival._housing_capacity()==0 and s.survival.families.residences.is_empty(),"Finite refuge not a housing or family growth shortcut")
	var peer:=Survival.new(w,s.production,s.construction,s.camp)
	var snap:Dictionary=s.survival.snapshot();var stock:Dictionary=s.production.snapshot()
	check(peer.restore(JSON.parse_string(JSON.stringify(snap)),day,stock) and peer.thermal.validate_research(s.current_techs(),s.research.purchased) and peer.thermal.validate_location_evidence(s.careers,s.leisure),"Exact thermal location save owner replay supports temporary refuge")
	var forged:Dictionary=snap.duplicate(true)
	forged.thermal.latest[exposed_id]["location_kind"]="evacuation"
	forged.thermal.latest[exposed_id]["location_id"]=id
	forged.thermal.latest[exposed_id]["lat_q"]=roundi(float(representative.lat)*Thermal.COORD_SCALE)
	forged.thermal.latest[exposed_id]["lon_q"]=roundi(float(representative.lon)*Thermal.COORD_SCALE)
	check(not Survival.new(w,s.production,s.construction,s.camp).restore(forged,day,stock),"Forged 21st weather admission rejected")
	check(not peer.thermal.validate_research([]),"Missing research prevents historical refuge validation")
	var late:Dictionary=s.research.purchased.duplicate();late[gate]=day
	check(not peer.thermal.validate_research(s.current_techs(),late),"Late research cannot authorize historic paid construction")
	day+=1;check(_advance(s,day),"Comfortable weather resumes")
	check(s.survival.thermal.refuge_view(id,day).served==0,"Temporary admissions end after weather")
	day+=1;check(_advance(s,day),"Cold storm with inundated site")
	check(s.survival.thermal.refuge_view(id,day).served==0,"Flooded refuge refuses fictional shelter access")
	check(s.production.audit().valid,"No free food, fuel, resources or money")
	print("WEATHER_REFUGE_QA checks=%d failures=%d admitted=%d transit=%d"%[checks,failures,sheltered,transit])
	quit(1 if failures else 0)
