extends "res://game/tests/verify_city_practical_schools.gd"
## Ordinary grade owner with labelled synthetic pupils and old-school
## attendance history. All teacher roles are earned via actual paid build
## and supportive-care owners, not fabricated profile records.
const SessionOwner=preload("res://game/scripts/independent_session.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const IDS=["BLD-000858","BLD-000859","BLD-000878","BLD-000879","BLD-000888","BLD-000889"]
class CareRegistry extends CareerFixture.Registry:
	var last_day:int:
		get:return day
func work_boundary(owner,p,careers,registry,next:int)->bool:
	return careers.prepare_workday(next,registry,p,null) and advance(owner,next,1000,true) and careers.finish_base_work(next,p,null) and careers.record_hunt(next,false) and careers.authorize_water(next,0).is_empty() and careers.record_water(next,null)
func run()->void:
	var w:=CareerFixture.FlatWorld.new();check(w.configure_virtual(763),"Real V2 flat QA terrain")
	var session:=SessionOwner.new();check(session.configure(w),"Real fully expanded V2 catalog")
	catalog=session.catalog;def_data=session.definitions
	var p=Production.new(catalog);var day:=3160
	check(prod_advance(p,day*24,10000),"Actual stock calendar")
	var owner=make(w,p,day,16);var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	owner.reconcile_city_workforce(30)
	var research:=Research.new();research.bind(owner,catalog,SessionOwner.TECHS)
	check(research.restore({"schema":1,"earned":80,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,7,research.starter),"Explicit QA gate/point fixture at Industrial")
	check(research.buy("education_school",7,day).ok and research.buy("education_advanced",7,day).ok and research.buy("medicine_novice",7,day).ok,"Actual ordered research purchase")
	var techs:Array=research.techs()
	var sites:Array=[]
	var all_types:Array=IDS.duplicate()
	for i in 8:all_types.append(Civic.CLINIC)
	for i in all_types.size():
		var type:String=all_types[i];var d:Dictionary=owner.definition(type)
		add_materials(p,d,"alias-mentors:"+str(i),4)
		var pos:Array=w.from_global_meters(750130+(i%6)*28,750120+floori(float(i)/6)*35)
		var placed:Dictionary=owner.place(type,pos[0],pos[1],day,techs,true,"Industrial")
		check(placed.ok,"Actual research-gated paid plan "+type+" "+str(placed.get("reason","")))
		if not placed.ok:quit(1);return
		sites.append(str(placed.instance.id))
		check(owner.set_crew(placed.instance.id,2).ok,"Finite crew assigned")
	check(p.credit_external("plantain_leaf",500,"fixture:alias-mentors:herbs"),"Owned finite care supplies")
	var registry:=CareRegistry.new()
	var survival:=Survival.new(w,p,owner,camp);registry.people=survival.all_residents();registry.day=day
	for person in registry.people:person["wellbeing"]=60
	var careers:=Career.new(w,owner);var civic:=Civic.new(w,p,owner)
	check(careers.restore({},day,registry) and civic.restore({},day,registry,p.snapshot()),"Actual empty career and supportive care owners")
	var mentor_counts:Dictionary={"medicine":0,"engineering":0}
	for i in 35:
		var next:=day+1
		if not work_boundary(owner,p,careers,registry,next):check(false,"Actual named work boundary");quit(1);return
		var visit:Dictionary=civic.advance_day(next,registry,techs,"Industrial",0,careers,careers.occupied_work_ids(next))
		if not visit.ok or not careers.advance_day(next,registry,null,null,civic).ok:check(false,"Actual named supportive care and builder shift commit: "+str(visit));quit(1);return
		day=next;registry.day=day;research.advance_day(day,owner,30,[])
		for subject_id in [IDS[0],IDS[1]]:
			var count:=0
			for person in registry.people:
				if Practical.mentor_eligible(subject_id,careers.profile(person.entity_id).work_history,day+1) and careers.willing(person.entity_id,"teacher"):count+=1
			mentor_counts[Practical.subject(subject_id)]=count
		if sites.all(func(id):return owner.is_operational(id)) and int(mentor_counts.medicine)>=3 and int(mentor_counts.engineering)>=3:break
	check(sites.all(func(id):return owner.is_operational(id)) and int(mentor_counts.medicine)>=3 and int(mentor_counts.engineering)>=3,"Real completed sites and actual prior willing mentor counts "+str(mentor_counts))
	check(civic.view().total_clinic_visits>0 and p.available("plantain_leaf")<500 and p.audit().valid,"Actual paid supportive-care visits established mentor history")
	var education:=Education.new(owner);var idle:=Education.new(owner);var absent:=Education.new(owner)
	var raw:Dictionary={"schema":Education.SCHEMA,"last_day":day,"start_day":0,"records":{},"staff":[],"attendance":[]}
	for grade in 3:
		for i in 26:
			var id:="alias-pupil-%d-%d"%[grade,i]
			var birth:int=day-([6,8,12][grade])*365
			registry.people.append(_person(id,birth))
			if grade>0:raw.records[id]=_prior_grade(day,grade)
	check(education.restore(raw,day,registry) and idle.restore(raw,day,registry) and absent.restore(raw,day,registry),"Validated explicit eligible youth/prior-grade fixture")
	var next:=day+1
	if not work_boundary(owner,p,careers,registry,next):check(false,"Actual classroom workday");quit(1);return
	var no_history:=Career.new(w,owner)
	check(idle.advance_day(next,registry,techs,"Industrial",0,no_history).ok and idle.teacher_assignments().is_empty(),"Unexposed named adults cannot teach")
	check(absent.advance_day(next,registry,techs,"Industrial",0,null).ok and absent.teacher_assignments().is_empty(),"Missing named careers cannot create a subject class")
	var learned:Dictionary=education.advance_day(next,registry,techs,"Industrial",0,careers,careers.occupied_work_ids(next))
	check(learned.ok and careers.advance_day(next,registry,education,null).ok,"Actual ordinary education attendance and career teacher shifts committed")
	var named:Dictionary={};var pupils:Dictionary={};var seen:Dictionary={}
	for row in education.teacher_assignments():
		check(not named.has(row.entity_id) and Practical.mentor_eligible(row.definition_id,careers.profile(row.entity_id).work_history,next),"Exact prior actual role and exclusive teacher")
		named[row.entity_id]=true;seen[row.definition_id]=true
	for row in education.view().attendance:
		check(not named.has(row.entity_id) and not pupils.has(row.entity_id) and row.tier==Practical.tier(row.definition_id),"Distinct pupil and correct grade")
		pupils[row.entity_id]=true
	check(seen.size()==6 and pupils.size()==64 and education.validate_practical_mentors(careers) and education.validate_alias_research(research.purchased),"Six real staffed classes, 64 ordinary grade seats, actual research and career proof")
	check(not education.validate_practical_mentors(no_history) and not education.validate_practical_mentors(null),"Missing/different named authority cannot restore staff")
	check(research.active_tiers(owner,30,[])=={} and research.active_tiers(owner,30,education.practical_staffed_ids())=={"starter":true,"elementary":true,"high":true},"Six sites feed only three existing grade clocks")
	var clock_before:Dictionary=research.tier_work.duplicate();research.advance_day(next,owner,30,education.practical_staffed_ids())
	for tier in ["starter","elementary","high"]:check(int(research.tier_work[tier])-int(clock_before[tier])==Research.WORK_PER_DAY,"Two actual classrooms add exactly one grade-day clock: "+tier)
	registry.day=next
	var loaded:=Education.new(owner);var saved:Dictionary=JSON.parse_string(JSON.stringify(education.snapshot()))
	check(loaded.restore(saved,next,registry) and loaded.snapshot()==education.snapshot() and loaded.validate_practical_mentors(careers) and loaded.validate_alias_research(research.purchased),"Exact grade owner save and actual historical entitlement")
	var bad:Dictionary=research.purchased.duplicate();bad.education_advanced=next
	check(not loaded.validate_alias_research(bad),"Postdated education gate invalidates actual high school entitlement")
	bad=research.purchased.duplicate();bad.erase("education_school")
	check(not loaded.validate_alias_research(bad),"Missing accepted grade entitlement rejected")
	var bad_staff:Dictionary=saved.duplicate(true);bad_staff.staff[0].school_id="BUILD-9999999"
	for row in bad_staff.attendance:
		if row.school_id==saved.staff[0].school_id:row.school_id="BUILD-9999999"
	check(loaded.restore(bad_staff,next,registry) and not loaded.validate_practical_mentors(careers),"Named teacher cannot be forged into a different physical school")
	print("SUBJECT_SCHOOL_ALIAS_MENTORS_QA checks=",tested," failures=",failed," actual_classes=",seen.size()," pupils=",pupils.size()," mentors=",mentor_counts)
	quit(1 if failed else 0)
