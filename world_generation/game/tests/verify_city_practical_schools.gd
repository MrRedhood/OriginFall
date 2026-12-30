extends "res://game/tests/verify_city_crop_farms.gd"
const Practical=preload("res://game/scripts/city_practical_school_catalog.gd")
const Education=preload("res://game/scripts/city_citizen_education.gd")
const Career=preload("res://game/scripts/city_citizen_careers.gd")
const CareerFixture=preload("res://game/tests/verify_city_citizen_careers.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Research=preload("res://game/scripts/settlement_research.gd")

func _person(id:String,birth:int)->Dictionary:return {"entity_id":id,"display_name":id,"birth_day":birth,"joined_day":0,"alive":true,"death_day":-1}
func _prior_grade(day:int,grade:int)->Dictionary:
	var rec:Dictionary={"days":[0,0,0,0],"began":[0,0,0,0],"graduated":[0,0,0,0],"last_attended":day-1,"dropout_day":0,"resume_day":0}
	var first:int=day-(730 if grade==1 else 2190)
	rec.days[0]=730;rec.began[0]=first;rec.graduated[0]=first+729
	if grade==2:rec.days[1]=1460;rec.began[1]=first+730;rec.graduated[1]=day-1
	return rec

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual transaction catalog")
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var original_count:int=def_data.records.size();def_data=Practical.expand(def_data)
	check(def_data.records.size()==original_count+9 and def_data.compatible_prefix_counts.back()==original_count,"Exact append-only nine school identities")
	var w:=FieldWorld.new();var p=Production.new(catalog);var offset:=365*8;var day:=240+offset
	check(prod_advance(p,day*24,10000),"Actual spring clock")
	var owner=make(w,p,day,16);var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	for id in Practical.IDS:
		var d:Dictionary=owner.definition(id);var dims:Vector3=Practical.ROWS[id][3];var mesh:=Practical.mesh(id)
		check(d==Practical.definition(id) and d.source_mesh_sha256==Practical.ROWS[id][5],"Exact source SHA and definition "+id)
		check(absf(float(d.width_m)-dims.x)<.001 and absf(float(d.depth_m)-dims.y)<.001 and mesh!=null and mesh.get_faces().size()/3<=200 and mesh.get_aabb().position.y>=-.001 and mesh.get_aabb().size.x<=d.site_width_m+.001 and mesh.get_aabb().size.z<=d.site_depth_m+.001 and mesh.get_aabb().end.y<=dims.z+.001 and Practical.picture(id)!=null,"Measured mobile geometry and card "+id)
		for stage in d.stages:
			for resource in stage.materials:check(catalog.has_resource(resource) and int(stage.materials[resource])>0,"Exact owned construction resource")
		check(Practical.profile(id).use.contains("no specialized credential") and Practical.profile(id).source==d.source,"Honest generic grade profile")
	# Actual agriculture and workshop sources supply real named prior work.
	var field:=_field(w,p,owner,"PBL-000115",750100,20,20,day)
	var workshop_def:Dictionary=owner.definition("BLD-000133");add_materials(p,workshop_def,"school-mentor-workshop")
	var point:Array=w.from_global_meters(750200,751000)
	var placed:Dictionary=owner.place("BLD-000133",point[0],point[1],day,["wood.basic"],false,"Neolithic")
	check(not field.is_empty() and placed.ok,"Actual first practical workplaces")
	if field.is_empty() or not placed.ok:quit(1);return
	var workshop:String=placed.instance.id
	owner.set_crew(field,4);owner.set_crew(workshop,4);day=280+offset
	check(advance(owner,day,1000,true) and owner.is_operational(field) and owner.is_operational(workshop),"Actual workplaces completed")
	var farms:=Farm.new(w,p,owner)
	check(p.credit_external("bread_wheat",400,"school-mentor-seed") and farms.sow(field,"bread_wheat",day,["wood.basic"],"Neolithic").ok,"Actual owned sowing stock")
	check(p.credit_external("oak_log",10,"school-mentor-oak"),"Actual owned workshop stock")
	var job:Dictionary=owner.start_recipe(workshop,"split_oak_log",["wood.basic"],"Neolithic",2)
	check(job.ok,"Actual prior craftsman job")
	var schools:Array=[]
	for i in Practical.IDS.size():
		var id:String=Practical.IDS[i];var d:Dictionary=owner.definition(id)
		add_materials(p,d,"school:"+id,4)
		point=w.from_global_meters(750300+i*60,751000)
		var techs:Array=d.techs.duplicate()
		if not Practical.gate(id).is_empty():techs.append("research."+Practical.gate(id))
		placed=owner.place(id,point[0],point[1],day,techs,false,d.era)
		check(placed.ok,"Actual school construction "+id+" "+str(placed.get("reason","")))
		if not placed.ok:quit(1);return
		schools.append(str(placed.instance.id))
		check(owner.set_crew(placed.instance.id,4 if i<3 else 0).ok,"Actual finite requested construction crew")
	var registry:=CareerFixture.Registry.new()
	var survival:=Survival.new(w,p,owner,camp);registry.people=survival.all_residents();registry.day=day
	var careers:=Career.new(w,owner)
	check(careers.restore({},day,registry),"Actual prior career registry")
	var next:=day+1
	check(careers.prepare_workday(next,registry,p,farms),"Voluntary prior builder/farmer/craftsman plan")
	check(advance(owner,next,1000,true) and farms.advance_budget(next,128,0,careers.farm_capacity(next)).complete and careers.finish_base_work(next,p,farms),"Actual finite named prior work receipts")
	check(careers.record_hunt(next,false) and careers.authorize_water(next,0).is_empty() and careers.record_water(next,null) and careers.advance_day(next,registry,null,null).ok,"Actual prior careers recorded")
	var counts:Dictionary=careers.view().current_counts
	check(counts.builder>0 and counts.farmer>0 and counts.craftsman>0,"Genuine prior role history, no fabricated mentors")
	var mentor_counts:Dictionary={}
	for id in Practical.IDS.slice(0,3):
		var trained_count:=0
		for person in registry.people:
			if Practical.mentor_eligible(id,careers.profile(person.entity_id).work_history,next+1) and careers.willing(person.entity_id,"teacher"):trained_count+=1
		mentor_counts[Practical.subject(id)]=trained_count
		check(trained_count>=3,"Actual prior-exposed willing mentors for each tier: "+Practical.subject(id))
	# Complete remaining buildings using the existing construction owner;
	# only the prior actual named day is evidence of mentorship.
	for i in range(3,schools.size()):check(owner.set_crew(schools[i],2).ok,"Actual remaining school construction crew")
	day=next+100
	check(advance(owner,day,1000,true) and schools.all(func(id):return owner.is_operational(id)),"Nine real complete schools")
	var research:=Research.new();research.bind(owner,catalog,["stone_tools","wood.basic"])
	for id in Practical.IDS:check(str(research.gates.get(id,""))==Practical.gate(id),"Exact shared education gate "+id)
	owner.set_research_gates(research.gates)
	var techs:=["research.education_school","research.education_advanced"]
	# Explicit synthetic learner histories only: ages and grade prerequisites
	# validated by the real education restore. Teachers' prior work above is
	# not synthetic, and all sites are genuinely constructed.
	var education:=Education.new(owner);var empty:=Education.new(owner)
	var raw:Dictionary={"schema":Education.SCHEMA,"last_day":day,"start_day":0,"records":{},"staff":[],"attendance":[]}
	for grade in 3:
		var quantity:=24 if grade==0 else 36
		for i in quantity:
			var id:="test-pupil-%d-%d"%[grade,i]
			var birth:int=day-([6,8,12][grade])*365
			registry.people.append(_person(id,birth))
			if grade>0:raw.records[id]=_prior_grade(day,grade)
	registry.day=day
	check(education.restore(raw,day,registry) and empty.restore(raw,day,registry),"Explicit validated learner prerequisite fixture")
	check(advance(owner,day+1,1000,true),"Actual next school day")
	var no_history:=Career.new(w,owner)
	check(empty.advance_day(day+1,registry,techs,"Classical",0,no_history).ok and empty.teacher_assignments().is_empty() and empty.practical_staffed_ids().is_empty(),"No subject-themed teaching without prior actual role evidence")
	var learned:Dictionary=education.advance_day(day+1,registry,techs,"Classical",0,careers)
	check(learned.ok and education.validate_practical_mentors(careers) and not education.validate_practical_mentors(no_history),"Real prior practical mentor validation")
	var all:Dictionary={};var attendance:Dictionary={};var teachers:Dictionary={}
	for r in education.teacher_assignments():
		check(not teachers.has(r.entity_id) and Practical.mentor_eligible(r.definition_id,careers.profile(r.entity_id).work_history,day+1),"Actual exclusive teacher with prior work exposure")
		teachers[r.entity_id]=true;all[r.definition_id]=true
	for r in education.view().attendance:
		check(not attendance.has(r.entity_id) and not teachers.has(r.entity_id) and Practical.tier(r.definition_id)==r.tier,"Actual distinct grade attendance")
		attendance[r.entity_id]=true
	check(all.size()==9 and education.practical_staffed_ids().size()==9,"Every new authored school holds a real named class")
	check(research.active_tiers(owner,30,[]).is_empty() and research.active_tiers(owner,30,education.practical_staffed_ids())=={"starter":true,"elementary":true,"high":true},"No unstaffed special clock; duplicate schools share one per grade")
	registry.day=day+1
	var restored:=Education.new(owner)
	check(restored.restore(JSON.parse_string(JSON.stringify(education.snapshot())),day+1,registry) and restored.validate_practical_mentors(careers) and restored.snapshot()==education.snapshot(),"Exact ordinary grade save and prior mentor cross-proof")
	var forged:Dictionary=education.snapshot();var wrong_station:String=forged.staff[0].school_id;forged.staff[0].school_id="forged-school"
	for r in forged.attendance:
		if r.school_id==wrong_station:r.school_id="forged-school"
	check(restored.restore(forged,day+1,registry) and not restored.validate_practical_mentors(careers),"Cross-owner mentor proof rejects forged physical school identity")
	check(not Practical.mentor_eligible(Practical.IDS[0],{"farmer":{"days":1,"first":day+1}},day+1),"Same-day work is not prior mentor evidence")
	check(p.audit().valid,"Actual finite material and farm recipe conserved")
	print("CITY_PRACTICAL_SCHOOLS_QA checks=",tested," failures=",failed," used=",all.size()," pupils=",attendance.size()," mentors=",mentor_counts)
	quit(1 if failed else 0)
