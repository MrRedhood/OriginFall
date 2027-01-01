extends "res://game/tests/verify_city_practical_schools.gd"
## This QA uses explicit age and grade-history fixtures only. Construction,
## stage receipts, research payment, daily named staffing and career proofs
## remain the real production, construction, research and education owners.
const RootSession=preload("res://game/scripts/independent_session.gd")
const Support=preload("res://game/scripts/city_research_support_catalog.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")

func _place(owner,p,w,id:String,x:float,day:int,techs:Array,era:String="Industrial")->String:
	var d:Dictionary=owner.definition(id)
	add_materials(p,d,"research-support:"+id,4)
	var point:Array=w.from_global_meters(x,750120)
	var placed:Dictionary=owner.place(id,point[0],point[1],day,techs,true,era)
	check(placed.ok,"Actual paid placement "+id+" "+str(placed.get("reason","")))
	if not placed.ok:return ""
	check(owner.set_crew(str(placed.instance.id),4).ok,"Actual finite constructor")
	return str(placed.instance.id)

func _prior_record(birth:int)->Dictionary:
	# Deliberately aged real registry identities receive explicit fixture
	# grade transcripts for save validation; no production code awards these.
	var early:=birth+6*365
	return {"days":[730,1460,0,0],"began":[early,early+730,0,0],"graduated":[early+729,early+2189,0,0],"last_attended":early+2189,"dropout_day":0,"resume_day":0}

func run()->void:
	var w:=CareerFixture.FlatWorld.new()
	check(w.configure_virtual(763),"Actual V2 flat QA world")
	var session:=RootSession.new()
	check(session.configure(w),"Actual catalog and owner initialization")
	catalog=session.catalog;def_data=session.definitions
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=session.construction;profiles.bind_gameplay_scope(w,null,session.production)
	check(Support.ROWS.size()==60,"60 exact existing research support plans")
	for id in Support.ROWS:
		var d:Dictionary=session.construction.definition(id)
		var evidence:=Classifier.building(d,catalog,session.construction)
		check(d.role=="exterior" and Support.matches(d,session.construction) and evidence.effects==["research_speed_bonus"] and evidence.recipe_ids.is_empty() and session.construction.research_family(id)==Support.gate(id),"Historical geometry and construction preserved, actual research effect "+id)
		check(profiles.connection_kind(id)=="build" and profiles.inspect(id).use.contains("No new clock"),"Actual build-menu profile honest "+id)
		for stage in d.stages:
			for input in stage.materials:check(catalog.has_resource(input) and int(stage.materials[input])>0,"Exact finite construction materials")
	var school_aliases:Dictionary={"BLD-000856":["starter","craftsman"],"BLD-000857":["starter","hauler"],"BLD-000861":["high","teacher"],"BLD-000862":["high","teacher"],"BLD-000863":["high","farmer"],"BLD-000866":["high","craftsman"],"BLD-000867":["high","merchant"],"BLD-000868":["high","care_worker"],"BLD-000876":["elementary","craftsman"],"BLD-000877":["elementary","hauler"],"BLD-000886":["high","craftsman"],"BLD-000887":["high","merchant"],"BLD-003031":["university","teacher"],"BLD-000860":["starter","teacher"],"BLD-000870":["high","teacher"],"BLD-000880":["elementary","teacher"],"BLD-000890":["high","teacher"]}
	for id in school_aliases:
		var d:Dictionary=session.construction.definition(id)
		var evidence:=Classifier.building(d,catalog,session.construction)
		var expected:Array=school_aliases[id];var role:String=expected[1]
		check(evidence.effects==["education"] and evidence.recipe_ids.is_empty() and Practical.tier(id)==expected[0] and Practical.mentor_roles(id).has(role) and Practical.seats(id) in [8,12] and session.construction.research_family(id)==Practical.gate(id),"Real named ordinary education variant "+id)
		check(Practical.mentor_eligible(id,{role:{"first":1,"days":1}},2) and not Practical.mentor_eligible(id,{role:{"first":2,"days":1}},2) and not Practical.mentor_eligible(id,{},2),"Exact historical mentor role, same-day and missing-role negatives "+id)
		check(profiles.connection_kind(id)=="build" and profiles.inspect(id).use.contains("No specialist credential"),"Real education card distinguishes generic classes "+id)
	var prod=Production.new(catalog)
	var day:=8500
	check(prod_advance(prod,day*24,10000),"Actual stock clock")
	var owner=make(w,prod,day,16)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	owner.reconcile_city_workforce(30)
	var research:=Research.new();research.bind(owner,catalog,RootSession.TECHS)
	check(research.restore({"schema":1,"earned":80,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,8,research.starter),"Explicit QA research balance")
	check(not research.buy(Support.ADVANCED_GATE,8,day).ok,"Modern support cannot skip prior research")
	check(research.buy("education_school",8,day).ok and research.buy("education_advanced",8,day).ok and research.buy("education_university",8,day).ok and research.buy(Support.ADVANCED_GATE,8,day).ok,"Actual ordered research payment")
	var techs:Array=research.techs()
	var school:=_place(owner,prod,w,"BLD-000031",750130,day,techs)
	var early:=_place(owner,prod,w,"BLD-000901",750180,day,techs)
	var duplicate:=_place(owner,prod,w,"BLD-000911",750230,day,techs)
	var late:=_place(owner,prod,w,"BLD-000947",750280,day,techs)
	var modern:=_place(owner,prod,w,"BLD-000900",750330,day,techs,"Modern")
	if [school,early,duplicate,late,modern].has(""):quit(1);return
	# Finish the two basic research sites and school before admitting higher
	# support, to check both exact 3% and 10% speeds.
	check(owner.set_crew(late,0).ok and owner.set_crew(modern,0).ok,"Defer advanced and modern sites")
	var initial_day:=day;day+=60
	check(advance(owner,day,1000,true) and owner.is_operational(school) and owner.is_operational(early) and owner.is_operational(duplicate) and not owner.is_operational(late),"Completed paid school and two basic supports")
	check(research.institute_bonus(owner,30,[])==0 and not Support.entitled(owner,{"definition_id":"BLD-000901","accepted_techs":[]}),"Unstaffed and historical unentitled shell grant nothing")
	var registry:=CareerFixture.Registry.new()
	var survival:=Survival.new(w,prod,owner,camp)
	registry.people=survival.all_residents();registry.day=day
	var careers:=Career.new(w,owner)
	check(careers.restore({},day,registry),"Actual named work authority")
	var edu:=Education.new(owner)
	var doc:Dictionary={"schema":Education.SCHEMA,"start_day":0,"last_day":day,"records":{},"staff":[],"attendance":[]}
	# Create two eligible adult graduates with birth/attendance history
	# anchored to the actual registry and historical age checks.
	for i in 8:
		var person:Dictionary=registry.people[i]
		person.birth_day=50+i
		person.joined_day=0
		doc.records[person.entity_id]=_prior_record(int(person.birth_day))
		if i<4:
			var record:Dictionary=doc.records[person.entity_id]
			record.days[2]=2190;record.began[2]=int(record.graduated[1])+1
			record.graduated[2]=int(record.began[2])+2189;record.last_attended=record.graduated[2]
	check(edu.restore(doc,day,registry),"Explicit valid grade history")
	var none:=Education.new(owner);check(none.restore(doc,day,registry),"Independent no-career negative fixture")
	var next:=day+1
	check(careers.prepare_workday(next,registry,prod,null) and advance(owner,next,1000,true) and careers.finish_base_work(next,prod,null) and careers.record_hunt(next,false) and careers.authorize_water(next,0).is_empty() and careers.record_water(next,null),"Actual finite workday authority")
	check(none.advance_day(next,registry,techs,"Industrial",0,null).ok and none.practical_staffed_ids().is_empty(),"No named authority means no support")
	var study:Dictionary=edu.advance_day(next,registry,techs,"Industrial",0,careers,careers.occupied_work_ids(next))
	check(study.ok and edu.teacher_assignments().size()==1 and edu.practical_staffed_ids().size()==1 and study.crew_spent_today==1,"One willing trained adult supports only strongest facility")
	if edu.teacher_assignments().is_empty():quit(1);return
	var chosen:Dictionary=edu.teacher_assignments()[0]
	check(chosen.tier==Support.TIER and chosen.school_id in [early,duplicate] and edu.view().attendance.is_empty(),"One research-facilitation shift, no fictitious pupils")
	check(careers.advance_day(next,registry,edu,null).ok,"Actual exclusive named teacher/research mentor shift")
	check(research.institute_bonus(owner,30,edu.practical_staffed_ids())==3 and research.institute_bonus(owner,30,[early,duplicate])==3,"Basic 3% not stacked")
	check(research.active_tiers(owner,30,edu.practical_staffed_ids())=={"starter":true},"Existing one-tier clock only")
	var r2:=Research.new();r2.bind(owner,catalog,RootSession.TECHS)
	check(r2.restore({"schema":1,"earned":0,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,7,r2.starter),"Clock fixture only")
	var before:int=r2.tier_work.starter
	r2.advance_day(next,owner,30,edu.practical_staffed_ids())
	check(int(r2.tier_work.starter)-before==103 and r2.points()==0 and r2.tier_work.university==0,"Exactly 103 work units, no extra point, no university clock")
	registry.day=next
	var saved:Dictionary=JSON.parse_string(JSON.stringify(edu.snapshot()))
	var restored:=Education.new(owner)
	check(restored.restore(saved,next,registry) and restored.validate_practical_mentors(careers) and restored.validate_alias_research(research.purchased),"Actual named paid support proof restores")
	var bad:Dictionary=saved.duplicate(true);bad.staff.append(bad.staff[0].duplicate(true))
	check(not restored.restore(bad,next,registry),"Reject duplicate research mentor")
	bad=saved.duplicate(true);bad.staff[0].school_id="unknown-site"
	check(restored.restore(bad,next,registry) and not restored.validate_practical_mentors(careers),"Reject fabricated support station")
	var wrong_gate:=research.purchased.duplicate();wrong_gate.education_advanced=next
	check(not edu.validate_alias_research(wrong_gate),"Reject postdated research entitlement")
	# Continue the actual named-work calendar until the stronger paid site
	# completes. The early supports continue to share one existing clock.
	check(owner.set_crew(late,4).ok,"Activate the previously deferred advanced site")
	var switched:=false
	for iteration in 60:
		day=registry.day;next=day+1
		if not (careers.prepare_workday(next,registry,prod,null) and advance(owner,next,1000,true) and careers.finish_base_work(next,prod,null) and careers.record_hunt(next,false) and careers.authorize_water(next,0).is_empty() and careers.record_water(next,null)):
			check(false,"Named advanced construction day");break
		var no_grade:=Education.new(owner)
		check(no_grade.restore({"schema":Education.SCHEMA,"last_day":day,"start_day":day,"records":{},"staff":[],"attendance":[]},day,registry),"Actual no-grade negative")
		check(no_grade.advance_day(next,registry,techs,"Industrial",0,careers,careers.occupied_work_ids(next)).ok and no_grade.practical_staffed_ids().is_empty(),"No completed elementary history cannot staff lab")
		study=edu.advance_day(next,registry,techs,"Industrial",0,careers,careers.occupied_work_ids(next))
		if not study.ok or not careers.advance_day(next,registry,edu,null).ok:
			check(false,"Actual advanced mentor shift");break
		before=int(r2.tier_work.starter)
		r2.advance_day(next,owner,30,edu.practical_staffed_ids())
		registry.day=next
		if not owner.is_operational(late):continue
		var support_staff:Array=edu.teacher_assignments().filter(func(row):return row.tier==Support.TIER)
		check(support_staff.size()==1 and support_staff[0].school_id==late and int(r2.tier_work.starter)-before==110 and research.institute_bonus(owner,30,[early,duplicate,late])==10,"Strongest staffed 10% replaces duplicate basic labs")
		switched=true;break
	check(switched,"Completed advanced research archive staffed in actual simulation")
	# Modern facility uses its separate ordered gate and high-school
	# qualification. A lower-grade-only education projection must fall
	# back to the existing staffed intermediate research support.
	check(owner.set_crew(modern,4).ok,"Activate actual Modern research archive")
	var modern_done:=false
	for iteration in 60:
		day=registry.day;next=day+1
		if not (careers.prepare_workday(next,registry,prod,null) and advance(owner,next,1000,true) and careers.finish_base_work(next,prod,null) and careers.record_hunt(next,false) and careers.authorize_water(next,0).is_empty() and careers.record_water(next,null)):
			check(false,"Named modern construction day");break
		if owner.is_operational(modern):
			var lower_doc:Dictionary=edu.snapshot()
			lower_doc.staff=[];lower_doc.attendance=[]
			for id in lower_doc.records:
				var rec:Dictionary=lower_doc.records[id]
				rec.days[2]=0;rec.began[2]=0;rec.graduated[2]=0;rec.last_attended=rec.graduated[1]
			var lower:=Education.new(owner)
			check(lower.restore(lower_doc,day,registry) and lower.advance_day(next,registry,techs,"Modern",0,careers,careers.occupied_work_ids(next)).ok and research.institute_bonus(owner,30,lower.practical_staffed_ids())==10,"No high school graduation: real intermediate 10% fallback")
		study=edu.advance_day(next,registry,techs,"Modern",0,careers,careers.occupied_work_ids(next))
		if not study.ok or not careers.advance_day(next,registry,edu,null).ok:
			check(false,"Actual modern mentor shift");break
		before=int(r2.tier_work.starter)
		r2.advance_day(next,owner,30,edu.practical_staffed_ids());registry.day=next
		if not owner.is_operational(modern):continue
		var support_staff:Array=edu.teacher_assignments().filter(func(row):return row.tier==Support.TIER)
		check(support_staff.size()==1 and support_staff[0].school_id==modern and int(r2.tier_work.starter)-before==120 and research.institute_bonus(owner,30,[early,duplicate,late,modern])==20,"Real Modern 20% replaces all earlier supports, strongest single clock")
		modern_done=true;break
	check(modern_done,"Actual Modern research archive completed and staffed")
	# Actual new apprenticeship owner, with prior mentor role earned
	# from the previous research-support shifts (not fabricated career data).
	day=registry.day
	var literacy:=_place(owner,prod,w,"BLD-000861",750380,day,techs,"Modern")
	check(not literacy.is_empty(),"Actual literacy apprenticeship paid placement")
	var doc2:Dictionary=edu.snapshot()
	var pupil_id:="qa-literacy-apprentice"
	var birth:=day-12*365
	registry.people.append(_person(pupil_id,birth))
	doc2.records[pupil_id]=_prior_record(birth)
	check(edu.restore(doc2,day,registry),"Explicit age and prior elementary transcript fixture")
	var taught:=false
	for iteration in 60:
		day=registry.day;next=day+1
		if not (careers.prepare_workday(next,registry,prod,null) and advance(owner,next,1000,true) and careers.finish_base_work(next,prod,null) and careers.record_hunt(next,false) and careers.authorize_water(next,0).is_empty() and careers.record_water(next,null)):
			check(false,"Actual apprenticeship workday");break
		study=edu.advance_day(next,registry,techs,"Modern",0,careers,careers.occupied_work_ids(next))
		if not study.ok or not careers.advance_day(next,registry,edu,null).ok:
			check(false,"Actual ordinary apprenticeship attendance");break
		r2.advance_day(next,owner,30,edu.practical_staffed_ids());registry.day=next
		if not owner.is_operational(literacy):continue
		var named:Array=edu.teacher_assignments().filter(func(row):return row.school_id==literacy)
		if named.is_empty():continue
		check(named.size()==1 and Practical.mentor_eligible("BLD-000861",careers.profile(named[0].entity_id).work_history,next),"New apprenticeship uses named actual prior teaching/research mentor role")
		var pupil_attendance:Array=edu.view().attendance.filter(func(row):return row.school_id==literacy and row.entity_id==pupil_id)
		check(pupil_attendance.size()==1 and edu.profile(pupil_id).stages[2].attendance_days>0 and research.active_tiers(owner,30,edu.practical_staffed_ids()).has("high"),"Actual named adolescent gains high-school attendance and shared grade clock")
		var staff_ids:Array=edu.teacher_assignments().map(func(row):return row.entity_id)
		var unique:Dictionary={}
		for id in staff_ids:unique[id]=true
		check(staff_ids.size()==unique.size(),"Separate education and science staffing, no double shifts")
		taught=true;break
	check(taught,"Actual new paid high-school apprenticeship ran a class")
	var save_careers:Dictionary=JSON.parse_string(JSON.stringify(careers.snapshot()))
	var resume_careers:=Career.new(w,owner)
	check(resume_careers.restore(save_careers,registry.day,registry,edu,null,null,prod) and edu.validate_practical_mentors(resume_careers),"Actual career ledger restores its named research mentor")
	check(Research.TIER_YEARS.starter==35 and Research.TIER_YEARS.university==15 and Research.MAX_BONUS==20 and Research.FALLBACK_YEARS==250,"User's research progression unchanged")
	check(prod.audit().valid,"Finite production ledger remains valid")
	print("CITY_RESEARCH_SUPPORT_QA checks=",tested," failures=",failed," initial_day=",initial_day," chosen=",chosen.definition_id)
	quit(1 if failed else 0)
