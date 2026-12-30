extends "res://game/tests/verify_construction.gd"
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Safety=preload("res://game/scripts/city_public_safety.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const Education=preload("res://game/scripts/city_citizen_education.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")

class Registry:
	var day:=0
	var people:Array[Dictionary]=[]
	func synchronized(d:int)->bool:return day==d
	func all_residents()->Array[Dictionary]:return people
	func workforce_residents()->Array[Dictionary]:
		var out:Array[Dictionary]=[]
		for p in people:
			if p.alive and day-int(p.birth_day)>=18*365:out.append(p)
		return out

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=SafetyBuildings.expand(def_data)
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new()
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,16)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var survival:=Survival.new(world,stock,owner,camp)
	var registry:=Registry.new();registry.people=survival.all_residents()
	registry.people.append({"entity_id":"test-child","display_name":"Child fixture","birth_day":-6*365,"joined_day":0,"alive":true,"death_day":-1})
	var careers:=Careers.new(world,owner)
	var safety:=Safety.new(world,stock,owner,camp);var education:=Education.new(owner)
	var refuses:=""
	for p in registry.workforce_residents():
		if not careers.willing(p.entity_id,"guard"):refuses=p.entity_id;break
	check(not refuses.is_empty() and careers.choose([refuses],"guard").is_empty(),"Meaningful independent refusal even if only candidate")
	check(careers.preferences("camp-01")!=careers.preferences("camp-02"),"Individual career interests differ")
	check(careers.preferences("camp-01")==Careers.new(world,owner).preferences("camp-01"),"Same seed and identity reproducible preferences")
	check(not careers.willing("camp-01","lawyer") and careers.choose(["camp-01"],"business_owner").is_empty(),"Aspirations cannot fabricate unavailable jobs")
	check(careers.profile("camp-01").last_profession.is_empty(),"Unworked citizen not assigned fake profession")
	var techs:=["stone_tools","wood.basic","masonry","research.safety_watch","research.safety_police"]
	for i in 3:
		var id:String=["BLD-000031","BLD-000036","BLD-920010"][i]
		add_materials(stock,owner.definition(id),id)
		var p:Dictionary=owner.place(id,0,float(70+60*i)/world.radius,0,techs,false,"Classical")
		check(p.ok,"Actual construction "+id)
		if p.ok:check(owner.set_crew(p.instance.id,6).ok,"Real work crew")
	for d in range(1,12):
		check(advance(owner,d,128,true),"Actual calendar boundary")
		var used:=3
		var patrol:Dictionary=safety.advance_day(d,registry,techs,"Classical",used,careers)
		check(patrol.ok,"Willing actual guard shifts")
		var ids:Array=[]
		for duty in patrol.staff:
			ids.append(duty.entity_id)
			check(careers.willing(duty.entity_id,duty.role) and duty.entity_id not in ["camp-01","camp-02","camp-03"],"Volunteer and unclaimed labor")
		var learning:Dictionary=education.advance_day(d,registry,techs,"Classical",used,careers,ids)
		check(learning.ok,"Actual education after safety")
		for t in education.view().teachers:
			check(t.entity_id not in ids and t.entity_id not in ["camp-01","camp-02","camp-03"] and careers.willing(t.entity_id,"teacher"),"Teacher willing, disjoint from all earlier work")
		var result:=careers.advance_day(d,registry,education,safety)
		check(result.ok,"Validated career day "+str(d))
		registry.day=d
	check(careers.view().current_counts.police==4 and careers.view().current_counts.watch==2 and careers.view().current_counts.teacher==1,"Actual completed buildings provide specialist careers")
	check(careers.profile("test-child").last_profession.is_empty() and education.profile("test-child").stages[0].attendance_days>0,"Child studies, never works adult career")
	check(careers.report_since(0).size()>0 and careers.report_since(0).all(func(e):return e.text.contains("chose and worked a shift")),"Named real career history")
	var saved:=careers.snapshot();var raw:Dictionary=JSON.parse_string(JSON.stringify(saved))
	var loaded:=Careers.new(world,owner)
	check(loaded.restore(raw,11,registry,education,safety),"Validated JSON career restore")
	check(JSON.stringify(loaded.snapshot())==JSON.stringify(saved),"Exact deterministic saved state")
	var key:String=raw.shifts.keys()[0]
	var bad:Dictionary=raw.duplicate(true);bad.shifts[key].station="invented"
	check(not loaded.restore(bad,11,registry,education,safety),"Invented workplace rejected")
	bad=raw.duplicate(true);bad.records[key].last_role="lawyer"
	check(not loaded.restore(bad,11,registry,education,safety),"Invented profession rejected")
	check(careers.advance_day(11,registry,education,safety).events.is_empty() and careers.snapshot()==saved,"Same-day idempotence")
	check(loaded.snapshot()==saved,"Failed restore is atomic")
	print("CITY_CAREERS_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
