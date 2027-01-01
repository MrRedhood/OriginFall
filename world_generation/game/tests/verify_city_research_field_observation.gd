extends "res://game/tests/verify_city_research_support.gd"
## Explicit deterministic climate fixture for operational day tests. Real
## procedural world is separately sampled to prove each biome exists.
const RealWorld=preload("res://game/scripts/virtual_world.gd")
class ObservationWorld extends CareerFixture.FlatWorld:
	func sample_base(lat:float,lon:float,day:int=0)->Dictionary:
		var geo:Array=global_meters(lat,lon)
		return {"height":10.0,"water":"none","biome":1 if geo[0]<750500 else 4,"moisture":.62,"temp":24.0}
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var result:Dictionary=super.sample(lat,lon,day)
		result.biome=sample_base(lat,lon,day).biome
		result.climate.storm=day%2==0
		result.climate.precipitation_mm_day=8.0 if day%2==0 else 0.0
		result.climate.daylight_hours=12.0
		return result

func run()->void:
	var real:=RealWorld.new()
	check(real.configure_virtual(763),"Actual 1500km deterministic world")
	var seen:Dictionary={}
	for z in range(25000,1500000,25000):
		for x in range(25000,1500000,25000):
			var geo:Array=real.from_global_meters(x,z)
			var sample:Dictionary=real.sample_base(geo[0],geo[1],0)
			for id in Support.FIELD_BIOMES:
				if Support.site_error(id,sample).is_empty():seen[id]=true
	check(seen.size()==4,"Actual procedural map contains every supported dry field biome")
	var w:=ObservationWorld.new();check(w.configure_virtual(763),"Explicit field-weather QA fixture")
	var session:=RootSession.new();check(session.configure(w),"Actual expanded city authorities")
	catalog=session.catalog;def_data=session.definitions
	var day:=8500
	var prod=Production.new(catalog);check(prod_advance(prod,day*24,10000),"Actual production clock")
	var owner=make(w,prod,day,16);var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	owner.reconcile_city_workforce(30)
	var research:=Research.new();research.bind(owner,catalog,RootSession.TECHS)
	check(research.restore({"schema":1,"earned":80,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,9,research.starter),"Explicit QA research balance")
	check(not research.buy(Support.SPACE_GATE,9,day).ok,"Space theory gate cannot bypass predecessors")
	check(research.buy("education_school",9,day).ok and research.buy("education_advanced",9,day).ok and research.buy("education_university",9,day).ok and research.buy(Support.ADVANCED_GATE,9,day).ok,"Actual ordered education and Modern support purchase")
	check(not research.buy(Support.SPACE_GATE,8,day).ok and research.buy(Support.SPACE_GATE,9,day).ok,"Space Age and prior Modern research required, actual points spent")
	var techs:Array=research.techs()
	var bad_pos:Array=w.from_global_meters(750600,750120)
	var bad:Dictionary=owner.assess("BLD-006356",bad_pos[0],bad_pos[1],day,techs,"Space Age")
	check(bad.result=="prohibited" and str(bad.blockers).contains("rainforest"),"Actual construction authority rejects biodiversity station on plain")
	var good_pos:Array=w.from_global_meters(750180,750120)
	var good:Dictionary=owner.assess("BLD-006356",good_pos[0],good_pos[1],day,techs,"Space Age")
	check(good.result!="prohibited","Actual matching drained rainforest site accepted")
	var school:=_place(owner,prod,w,"BLD-000031",750130,day,techs,"Space Age")
	var field:=_place(owner,prod,w,"BLD-006356",750180,day,techs,"Space Age")
	var sky:=_place(owner,prod,w,"PBL-000052",750230,day,techs,"Space Age")
	var theory:=_place(owner,prod,w,"BLD-000910",750280,day,techs,"Space Age")
	if [school,field,sky,theory].has(""):quit(1);return
	check(owner.set_crew(theory,0).ok,"Theory construction deferred")
	day+=60
	check(advance(owner,day,1000,true) and owner.is_operational(school) and owner.is_operational(field) and owner.is_operational(sky),"Actual paid field and sky research sites completed")
	check(not Support.observation_eligible(owner,owner.get_instance(field),day) and not Support.observation_eligible(owner,owner.get_instance(sky),day),"Actual stormy sample prevents both observer shifts")
	var registry:=CareerFixture.Registry.new();var survival:=Survival.new(w,prod,owner,camp);registry.people=survival.all_residents();registry.day=day
	var careers:=Career.new(w,owner);check(careers.restore({},day,registry),"Actual named staffing authority")
	var edu:=Education.new(owner);var doc:Dictionary={"schema":Education.SCHEMA,"start_day":0,"last_day":day,"records":{},"staff":[],"attendance":[]}
	for i in 6:
		var person:Dictionary=registry.people[i];person.birth_day=50+i;person.joined_day=0
		var rec:=_prior_record(int(person.birth_day));rec.days[2]=2190;rec.began[2]=int(rec.graduated[1])+1;rec.graduated[2]=int(rec.began[2])+2189;rec.last_attended=rec.graduated[2]
		doc.records[person.entity_id]=rec
	check(edu.restore(doc,day,registry),"Explicit historical grade transcript fixture")
	for _i in 2:
		var next:=registry.day+1;var good_weather:=next%2==1
		check(careers.prepare_workday(next,registry,prod,null) and advance(owner,next,1000,true) and careers.finish_base_work(next,prod,null) and careers.record_hunt(next,false) and careers.authorize_water(next,0).is_empty() and careers.record_water(next,null),"Actual named observer workday")
		check(Support.observation_eligible(owner,owner.get_instance(field),next)==good_weather and Support.observation_eligible(owner,owner.get_instance(sky),next)==good_weather,"Actual exact site sampling changes shift admission with storm and rain")
		var duty:Dictionary=edu.advance_day(next,registry,techs,"Space Age",0,careers,careers.occupied_work_ids(next))
		check(duty.ok and careers.advance_day(next,registry,edu,null).ok,"Actual exclusive daily research mentor")
		check(edu.practical_staffed_ids().size()==(1 if good_weather else 0) and research.institute_bonus(owner,30,edu.practical_staffed_ids())==(20 if good_weather else 0),"Actual research clock maximum only on eligible staffed observation day")
		check(research.institute_bonus(owner,30,[field,sky])==(20 if good_weather else 0),"Weather cannot be bypassed by providing both site IDs")
		registry.day=next
	check(prod.audit().valid,"Finite paid construction receipts retain audit validity")
	print("CITY_RESEARCH_FIELD_OBSERVATION_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
