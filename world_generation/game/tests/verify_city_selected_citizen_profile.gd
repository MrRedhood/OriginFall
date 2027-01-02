extends "res://game/tests/verify_city_citizen_families.gd"
const Career=preload("res://game/scripts/city_citizen_careers.gd")
const Education=preload("res://game/scripts/city_citizen_education.gd")
const Selection=preload("res://game/scripts/city_selected_citizen_profile.gd")
const EducationFixture=preload("res://game/tests/verify_city_citizen_education.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")

func named_day(a:Dictionary,careers,education,day:int,techs:Array)->bool:
	if not careers.prepare_workday(day,a.survival,a.stock) or not advance(a.owner,day,256,true):return false
	if not careers.finish_base_work(day,a.stock) or not careers.record_hunt(day,false):return false
	careers.authorize_water(day,0)
	if not careers.record_water(day,null):return false
	if not education.advance_day(day,a.survival,techs,"Neolithic",0,careers,careers.occupied_work_ids(day)).ok:return false
	return careers.advance_day(day,a.survival,education,null).ok and a.survival.advance_day(day).ok

func selected(a:Dictionary,careers,education,id:String,day:int,techs:Array)->Dictionary:
	return Selection.report(id,day,a.survival,careers,education,a.owner,a.stock,techs,"Neolithic")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new();check(catalog.valid,"Actual stock catalog")
	var a:=fixture(false);var techs:=["wood.basic","stone_tools"]
	var careers:=Career.new(a.world,a.owner);var education:=Education.new(a.owner)
	var id:String=a.survival.families.people.keys()[0]
	var initial:=selected(a,careers,education,id,0,techs)
	check(not initial.home.assigned and Selection.profile_text(initial).contains("No bed assigned"),"Unhoused citizen reports no planned bed")
	check(initial.id==id and initial.adult and initial.available and initial.recorded_role=="" and initial.last_duty=="" and not initial.aspiration.is_empty(),"Exact real opening citizen; no fabricated actual role")
	var opening_age:int=a.survival.resident_profile(id).age_days
	var opening_reason:="Study stops after age 30" if opening_age+1>=31*365 else "Starter study must begin before adulthood"
	check(initial.education.attained.is_empty() and not initial.education.eligible and initial.education.eligibility==opening_reason,"Real adult founder cannot fabricate a starter diploma or skip first school")
	check(selected(a,careers,education,"unknown",0,techs).is_empty() and selected(a,careers,education,id,1,techs).is_empty(),"Unknown selected citizen and unsettled day rejected")
	# Build real workshop and teaching hearth before the tested named day.
	for entry in [["BLD-000133",80.0],["BLD-000031",160.0]]:
		add_materials(a.stock,a.owner.definition(entry[0]),"selected-profile:"+str(entry[0]),30)
		var point:Array=a.world.geodesic(0,0,float(entry[1]),0)
		var site:Dictionary=a.owner.place(entry[0],point[0],point[1],0,techs,false,"Neolithic")
		check(site.ok and a.owner.set_crew(site.instance.id,2).ok,"Actual workplace or teaching hearth planted "+str(entry[0]))
		if not site.ok:quit(1);return
	for day in range(1,13):
		if not step(a,day).get("ok",false):quit(1);return
	check(a.owner.is_operational("BUILD-00000001") and a.owner.is_operational("BUILD-00000002"),"Actual workshop and teaching campus completed")
	check(careers.restore({},12,a.survival),"Real career owner initial settled day")
	var saved_education:=education.snapshot();saved_education.start_day=12;saved_education.last_day=12
	check(education.restore(saved_education,12,a.survival),"Real education owner initial settled day")
	var job:Dictionary=a.owner.start_recipe("BUILD-00000001","split_oak_log",techs,"Neolithic",1)
	check(job.ok and named_day(a,careers,education,13,techs),"Real requested production, completed named work and survival")
	if not job.ok:quit(1);return
	var worker:=""
	for who in careers.view().actual_shifts:
		if careers.view().actual_shifts[who].role=="craftsman":worker=who;break
	check(not worker.is_empty(),"Actual willing craftsman recorded")
	if worker.is_empty():quit(1);return
	var actual:=selected(a,careers,education,worker,13,techs)
	check(actual.recorded_role=="Production craftsman" and actual.last_duty_day==13 and actual.recipe==str(a.stock.recipe("split_oak_log").name) and actual.workplace.contains("BUILD-00000001"),"Exact selected real duty, day, recipe and workplace")
	var raw_career:Dictionary=careers.profile(worker);var expected:=0
	for interest in raw_career.interests:
		if interest.implemented and interest.willing:expected+=1
	check(actual.willing_count==expected and actual.willing_roles.size()<=3,"Bounded implemented preferences, not granted jobs")
	var before:=JSON.stringify([a.owner.snapshot(),a.survival.snapshot(),careers.snapshot(),education.snapshot(),a.stock.snapshot()],"",true,true)
	check(selected(a,careers,education,worker,13,techs)==actual and JSON.stringify([a.owner.snapshot(),a.survival.snapshot(),careers.snapshot(),education.snapshot(),a.stock.snapshot()],"",true,true)==before,"Repeated selected profile changes no authoritative record")
	var visual:Dictionary={"asset_id":"CIT-QA","name":"Shared appearance","observed":{"Resident ID":worker,"Name":a.survival.resident_profile(worker).display_name,"Follow activity":"At settlement","Career & education":Selection.profile_text(actual)}}
	var text:=ProfilePanel.profile_text(visual)
	check(text.count("Career & education")==1 and text.find("Current movement")<text.find("Career & education") and not text.contains("Appearance archetype") and not text.contains(worker) and not text.contains("Asset ID"),"One prominent career section and live movement without internal visual IDs")
	check(named_day(a,careers,education,14,techs),"Actual next completed day after recipe")
	var after:=selected(a,careers,education,worker,14,techs)
	check(after.recorded_role=="" and after.last_duty=="Production craftsman" and after.last_duty_day==13 and after.workplace=="" and after.recipe=="","No stale current role or historical workplace fabricated after shift ends")
	check(Selection.profile_text(after).contains("previous workplace not retained") and not Selection.profile_text(after).contains("Actual recipe worked"),"Clear actual historical evidence and no stale recipe display")
	# Synthetic age/status input to the real selected owner for boundary QA
	# only (not a new or altered canonical game population).
	a.survival.states[worker].withholding=true
	var refusing:=selected(a,careers,education,worker,14,techs)
	check(not refusing.available and refusing.availability=="Withholding labor" and Selection.profile_text(refusing).contains("Not offering adult labor now"),"Actual authoritative labor refusal cannot be overridden by preference")
	a.survival.states[worker].withholding=false
	var pupil:String=a.survival.families.people.keys()[0]
	var person:Dictionary=a.survival.families.people[pupil]
	person.age_base=6*365;person.age_origin_day=14;person.birth_day=14-6*365
	var child:=selected(a,careers,education,pupil,14,techs)
	check(not child.adult and not child.available and not child.has("aspiration") and child.education.eligible and child.education.campuses==1 and child.education.seats==8,"Synthetic six-year pupil in real owner gets school guidance, never labor or career decisions")
	check(child.education.next_stage=="Starter school" and child.education.required_days==730 and child.education.attendance_days==0,"Actual ordered learning duration and stage before attendance")
	check(named_day(a,careers,education,15,techs),"Actual selected pupil attends through real teacher and school owner")
	child=selected(a,careers,education,pupil,15,techs)
	check(child.education.attendance_days==1 and child.education.actual_school_id=="BUILD-00000002" and child.education.last_attended==15,"Actual attendance progress and exact classroom")
	# Existing education-owner fixture follows an actual multi-year course
	# with controlled school operation and research gates, not invented
	# diploma writes, to check next-stage prerequisite guidance.
	var o:=EducationFixture.Owner.new();var r:=EducationFixture.Registry.new();var school:=Education.new(o)
	for i in 6:r.people.append({"entity_id":"teacher%d"%i,"display_name":"Teacher%d"%i,"birth_day":-30*365,"joined_day":0,"alive":true,"death_day":-1})
	var student={"entity_id":"student","display_name":"Student","birth_day":-6*365,"joined_day":0,"alive":true,"death_day":-1}
	r.people.append(student)
	o.rows=[{"id":"starter","definition_id":"BLD-000031"},{"id":"elementary","definition_id":"PBL-000045"}]
	for d in range(1,731):
		o.day=d
		if not school.advance_day(d,r,[],"Modern").ok:check(false,"Genuine course day");quit(1);return
		r.day=d
	var next:=school.selected_study_view(student,730,[],"Modern")
	check(next.attained==["Starter school"] and next.next_stage=="Elementary school" and next.prior_stage=="Starter school" and next.eligible and next.campuses==0,"Real graduation advances ordered prerequisite but locked elementary contributes no seats")
	next=school.selected_study_view(student,730,["research.education_school"],"Modern")
	check(next.campuses==1 and next.seats==2 and next.recorded_teachers==0,"Research allows actual school capacity, not guaranteed staffed enrollment")
	var old:Dictionary={"entity_id":"old","birth_day":730-31*365,"joined_day":0,"alive":true}
	var young:Dictionary={"entity_id":"young","birth_day":730-3*365,"joined_day":0,"alive":true}
	check(school.selected_study_view(old,730,[],"Modern").eligibility=="Study stops after age 30" and school.selected_study_view(young,730,[],"Modern").eligibility=="Requires age 6","Selected eligibility reasons precisely follow actual age limits")
	print("CITY_SELECTED_CITIZEN_PROFILE_QA checks=%d failures=%d worker=%s actual_attendance=%d"%[tested,failed,worker,int(child.education.attendance_days)]);quit(1 if failed else 0)
