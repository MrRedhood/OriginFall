extends "res://game/tests/verify_recipe_crew_allocation.gd"
const Education=preload("res://game/scripts/city_citizen_education.gd")
const StaffingReport=preload("res://game/scripts/city_staffing_report.gd")

# Synthetic pupils of known ages supplement real school and career owners
# in QA only; ordinary runtime uses the survival owner's compact visitor.
class SchoolRegistry extends Registry:
	func workforce_residents()->Array[Dictionary]:
		var out:Array[Dictionary]=[]
		for person in people:
			if person.alive and day-int(person.birth_day)>=18*365 and not bool(person.get("withholding",false)):out.append(person)
		return out
	func visit_staffing_residents(visitor:Callable)->bool:
		for person in people:
			if not person.alive:continue
			var adult:=day-int(person.birth_day)>=18*365
			visitor.call(str(person.entity_id),int(person.birth_day),int(person.joined_day),adult,adult and not bool(person.get("withholding",false)))
		return true
	func crisis_view()->Dictionary:return {"day":day,"ill":0,"tax_strikers":0}

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new();world.radius=10240.0
	var stock=Production.new(catalog);var owner=make(world,stock,0,6)
	var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp)
	var visitor_totals={"living":0,"adult":0,"available":0}
	var saved_survival:=JSON.stringify(survival.snapshot(),"",true,true)
	check(survival.visit_staffing_residents(func(_id:String,_birth:int,_joined:int,adult:bool,available:bool):
		visitor_totals.living+=1
		if adult:visitor_totals.adult+=1
		if available:visitor_totals.available+=1),"Actual survival owner streams scalar resident facts")
	check(visitor_totals.living==30 and visitor_totals.adult==30 and visitor_totals.available==survival.workforce_capacity(),"Canonical starting roster totals from compact visitor")
	check(JSON.stringify(survival.snapshot(),"",true,true)==saved_survival,"Read-only visitor leaves actual citizen and family authority unchanged")
	# Count exclusions from actual survival states rather than assuming all
	# historic identities are living or all adults offer their labor.
	var original_ids:Array=survival.states.keys()
	survival.states[original_ids[0]].withholding=true
	survival.states[original_ids[1]].death_day=0
	visitor_totals={"living":0,"adult":0,"available":0}
	check(survival.visit_staffing_residents(func(_id:String,_birth:int,_joined:int,adult:bool,available:bool):
		visitor_totals.living+=1
		if adult:visitor_totals.adult+=1
		if available:visitor_totals.available+=1),"Actual exclusion visitor")
	check(visitor_totals.living==29 and visitor_totals.adult==29 and visitor_totals.available==28 and visitor_totals.available==survival.workforce_capacity(),"Deceased never counted; withholding adult excluded from willingness pool")
	var techs:=["wood.basic","stone_tools"]
	for item in [["BLD-000031",0.0],["BLD-000133",80.0]]:
		add_materials(stock,owner.definition(item[0]),"staffing:"+str(item[0]),30)
		var placed:Dictionary=owner.place(item[0],0,float(item[1])/world.radius,0,techs)
		check(placed.ok,"Real school or workshop placement")
		if not placed.ok:quit(1);return
	check(advance(owner,12,100,true) and owner.is_operational("BUILD-00000001") and owner.is_operational("BUILD-00000002"),"Actual operational starter classroom and workshop")
	var registry:=SchoolRegistry.new();registry.day=12
	for i in 6:registry.people.append({"entity_id":"adult%d"%i,"display_name":"adult%d"%i,"alive":true,"birth_day":-30*365,"joined_day":0,"death_day":-1})
	for i in 10:registry.people.append({"entity_id":"pupil%d"%i,"display_name":"pupil%d"%i,"alive":true,"birth_day":-6*365,"joined_day":0,"death_day":-1})
	registry.people.append({"entity_id":"young","display_name":"young","alive":true,"birth_day":-3*365,"joined_day":0,"death_day":-1})
	registry.people.append({"entity_id":"deceased","display_name":"deceased","alive":false,"birth_day":-6*365,"joined_day":0,"death_day":11})
	var careers:=Career.new(world,owner);check(careers.restore({},12,registry),"Real career registry at settled initial day")
	var education:=Education.new(owner);var prior:=education.snapshot();prior.start_day=12;prior.last_day=12
	check(education.restore(prior,12,registry),"Real empty education state at fixture day")
	var made:Dictionary=owner.start_recipe("BUILD-00000002","split_oak_log",techs,"Stone Age",1)
	add_materials(stock,owner.definition("BLD-000001"),"staffing-house")
	var house:Dictionary=owner.place("BLD-000001",0,160.0/world.radius,12,techs)
	# A second school is only planned; it must contribute zero seats.
	add_materials(stock,owner.definition("BLD-000031"),"staffing-unbuilt")
	var unbuilt:Dictionary=owner.place("BLD-000031",0,240.0/world.radius,12,techs)
	check(made.ok and house.ok and unbuilt.ok and owner.set_crew(unbuilt.instance.id,0).ok,"Actual active production, construction and unbuilt classroom")
	if not made.ok or not house.ok or not unbuilt.ok:quit(1);return
	var stock_before:=JSON.stringify(stock.snapshot(),"",true,true);var owner_before:=JSON.stringify(owner.snapshot(),"",true,true);var ed_before:=JSON.stringify(education.snapshot(),"",true,true);var career_before:=JSON.stringify(careers.snapshot(),"",true,true)
	var report:=StaffingReport.build(12,owner,stock,registry,careers,education,techs,"Stone Age")
	check(not report.is_empty() and report.population==17 and report.adults==6 and report.available==6,"Synthetic living student roster counts without deceased citizens, adult pool exact")
	check(report.requested==2 and report.roles.builder.requested==1 and report.roles.craftsman.requested==1 and report.unallocated_requests==4,"Real shared requested positions split exactly by actual authorities")
	for role in report.roles:
		var expected:=0
		for person in registry.workforce_residents():
			if careers.willing(person.entity_id,role):expected+=1
		check(report.roles[role].willing==expected and report.roles[role].recorded==0,"Real role-specific willingness from independent career owner "+str(role))
	var starter:Dictionary=report.schools.tiers.starter
	check(starter.campuses==1 and starter.seats==8 and starter.eligible_next_day==10 and starter.minimum_seat_shortfall==2 and starter.staffed==0,"Operational teaching circle only; 10 age-eligible learners need 2 additional places")
	check(report.schools.tiers.elementary.eligible_next_day==0 and report.schools.tiers.high.eligible_next_day==0 and report.schools.tiers.university.eligible_next_day==0,"No unearned skip through education tiers")
	check(stock_before==JSON.stringify(stock.snapshot(),"",true,true) and owner_before==JSON.stringify(owner.snapshot(),"",true,true) and ed_before==JSON.stringify(education.snapshot(),"",true,true) and career_before==JSON.stringify(careers.snapshot(),"",true,true),"Report creates no ledger changes, schooling or professions")
	check(StaffingReport.build(13,owner,stock,registry,careers,education,techs,"Stone Age").is_empty(),"Future/unsynchronized view rejected")
	check(careers.prepare_workday(13,registry,stock) and advance(owner,13,128,true),"Actual named work authorization and construction/production day")
	check(careers.finish_base_work(13,stock) and careers.record_hunt(13,false),"Actual base labor reconciled")
	careers.authorize_water(13,0);check(careers.record_water(13,null),"No invented water shift")
	var learned:Dictionary=education.advance_day(13,registry,techs,"Stone Age",0,careers,careers.occupied_work_ids(13))
	check(learned.ok and education.view().tiers.starter.attending==8 and education.teacher_assignments().size()==1,"Actual voluntary teacher teaches exactly physical seats")
	check(careers.advance_day(13,registry,education,null).ok,"Actual teacher profession and base work shifts committed")
	registry.day=13
	report=StaffingReport.build(13,owner,stock,registry,careers,education,techs,"Stone Age")
	check(report.schools.tiers.starter.attending==8 and report.schools.tiers.starter.staffed==1 and report.roles.teacher.recorded==1,"Education report from exact actual attendance and teacher receipts")
	check(report.worked==careers.view().actual_shifts.size() and report.roles.craftsman.recorded==1 and report.roles.builder.recorded==1,"Recorded actual completed-day construction/recipe/teacher roles")
	check(report.schools.tiers.starter.graduates==0 and report.schools.tiers.starter.eligible_next_day==10,"One attendance day creates no graduate; next eligibility preserved")
	print("CITY_STAFFING_REPORT_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
