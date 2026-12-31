extends SceneTree
const Education=preload("res://game/scripts/city_citizen_education.gd")
const ConstructionTest=preload("res://game/tests/verify_construction.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const Career=preload("res://game/scripts/city_citizen_careers.gd")

class Owner:
	const ERA_ORDER=["Stone Age","Neolithic","Copper Age","Bronze Age","Iron Age","Classical","Medieval","Industrial","Modern"]
	var day:=0
	var used:=0
	var rows:Array=[]
	var disabled:Array=[]
	func current_day()->int:return day
	func pending_work()->bool:return false
	func workforce_snapshot()->Dictionary:return {"capacity":6,"available":6-used,"used":used}
	func list_instances()->Array:return rows.duplicate()
	func is_operational(id:String)->bool:return id not in disabled
	func research_family(id:String)->String:return {"PBL-000045":"education_school","BLD-910011":"education_advanced","BLD-910015":"education_university"}.get(id,"")
	func definition(id:String)->Dictionary:return {"id":id,"era":"Stone Age","capacity":2 if id!="BLD-000031" else 0}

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

# Isolate multi-year classroom continuity from unrelated asset/rendering,
# wear and survival constraints. Real Education, Career and Production
# owners execute the named workday; construction gating is tested below.
class QualifiedOwner extends Owner:
	var real_defs:Dictionary={}
	func definition(id:String)->Dictionary:return real_defs.get(id,{})
	func has_work_priorities()->bool:return false
	func set_named_workday(_day:int,counts:Dictionary)->bool:return counts.is_empty()
	func get_instance(id:String)->Dictionary:
		for row in rows:
			if row.id==id:return {"definition_id":row.definition_id,"created_day":0,"stage_index":definition(str(row.definition_id)).stages.size()}
		return {}

class QualifiedRegistry extends Registry:
	func workforce_residents()->Array[Dictionary]:
		var out:Array[Dictionary]=[]
		for p in super.workforce_residents():
			if not bool(p.get("withholding",false)):out.append(p)
		return out

var checks:=0
var failed:=0
func check(condition:bool,label:String)->void:
	checks+=1
	if not condition:failed+=1;printerr("FAIL: "+label)
func person(id:String,birth:int)->Dictionary:return {"entity_id":id,"display_name":id,"birth_day":birth,"joined_day":0,"alive":true,"death_day":-1}
func step(s:Education,o:Owner,r:Registry,techs:Array,used:int=0)->Dictionary:
	o.day+=1
	var result:Dictionary=s.advance_day(o.day,r,techs,"Modern",used)
	r.day=o.day
	return result

func _named_school_day(e:Education,o:QualifiedOwner,r:QualifiedRegistry,career:Career,stock:Production,techs:Array)->bool:
	var day:=o.day+1
	if not career.prepare_workday(day,r,stock):return false
	o.day=day
	if not career.finish_base_work(day,stock) or not career.record_hunt(day,false):return false
	career.authorize_water(day,0)
	if not career.record_water(day,null):return false
	var learned:Dictionary=e.advance_day(day,r,techs,"Modern",0,career,career.occupied_work_ids(day))
	if not learned.ok:return false
	if not career.advance_day(day,r,e,null).ok:return false
	r.day=day
	return e.validate_practical_mentors(career)

func _qualified_teacher_test(stock:Production,world,techs:Array)->void:
	var o:=QualifiedOwner.new();var r:=QualifiedRegistry.new();var e:=Education.new(o)
	for path in ["res://game/data/building_definitions.json","res://game/data/civic_buildings.json"]:
		var definitions:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
		for row in definitions.records:
			if row.id in ["BLD-000031","PBL-000045"]:o.real_defs[row.id]=row
	check(o.real_defs.size()==2 and int(o.definition("PBL-000045").capacity)==20,"Actual authored Schoolhouse and teaching hearth metadata")
	var career:=Career.new(world,o)
	var future_teacher:=""
	var ordinary_workers:Array=[]
	for i in 6:ordinary_workers.append("mentor%d"%i)
	for i in 100:
		var id:="graduate%d"%i
		if career.willing(id,"teacher") and career.willing(id,"craftsman") and career.choose(ordinary_workers+[id],"craftsman")!=id:
			future_teacher=id;break
	check(not future_teacher.is_empty(),"Willing future teacher fixture")
	for i in 6:r.people.append(person("mentor%d"%i,-30*365))
	# Adult at graduation, with all education earned through actual days.
	r.people.append(person(future_teacher,-12*365-2))
	for i in 14:r.people.append(person("classmate%d"%i,-4*365))
	o.rows=[{"id":"hearth_a","definition_id":"BLD-000031","status":"complete","crew":0},{"id":"hearth_b","definition_id":"BLD-000031","status":"complete","crew":0},{"id":"school","definition_id":"PBL-000045","status":"complete","crew":0}]
	for i in 2191:
		var learned:=step(e,o,r,techs)
		if not learned.ok:check(false,"Actual multi-year attendance failed at day %d"%o.day);return
	check(e.profile(future_teacher).stages[1].graduated_day==2191,"Teacher earns actual ordered 730+1460 attendance days")
	check(not e._prior_graduate(e.snapshot().records,future_teacher,1,o.day),"Graduation on the shift day is not a prior degree")
	check(e.view().tiers.elementary.attending==12,"Anonymous pre-career day limited to baseline")
	check(step(e,o,r,techs).ok and e.view().tiers.elementary.attending==12,"Legacy day with prior graduate still limited to baseline without named work authority")
	var school_capacity:Dictionary=e.staffing_capacity(o.day,techs,"Modern").tiers.elementary
	check(school_capacity.seats==12 and school_capacity.qualified_seats==14,"Physical 20-seat classroom: 12 ordinary, 14 potential qualified places")
	check(career.restore({},o.day,r),"Name authority begins on current completed day")
	var previous_records:Dictionary=e.snapshot().records
	check(_named_school_day(e,o,r,career,stock,techs),"Named career and education complete next actual workday")
	var duty:=e.teacher_assignments()
	check(duty.size()==1 and duty[0].entity_id==future_teacher and duty[0].school_id=="school","Qualified adult actually chosen for named teacher shift")
	check(e.view().tiers.elementary.attending==14,"Prior graduate teaches 14 pupils")
	for pupil in e.view().attendance:
		check(int(e.profile(pupil.entity_id).stages[1].attendance_days)==int(previous_records[pupil.entity_id].days[1])+1,"Actual qualified throughput grants exactly one attendance day per pupil")
	check(career.view().actual_shifts.get(future_teacher,{})=={"role":"teacher","station":"school"},"Actual named teaching receipt matches the classroom")
	var alternate:=Education.new(o)
	check(alternate.restore(e.snapshot(),o.day,r),"Above-baseline attendance state structurally restored")
	var restored_career:=Career.new(world,o)
	check(restored_career.restore(career.snapshot(),o.day,r,alternate,null,null,stock) and alternate.validate_practical_mentors(restored_career),"Above-baseline attendance restored with independently validated teaching shift")
	check(not alternate.validate_practical_mentors(null),"No career owner cannot justify extra places")
	var absent_career:=Career.new(world,o)
	check(absent_career.restore({},o.day,r) and not alternate.validate_practical_mentors(absent_career),"Missing teaching shift rejected")
	var tampered:=e.snapshot()
	tampered.records[future_teacher].graduated[1]=o.day
	tampered.records[future_teacher].last_attended=o.day
	check(not Education.new(o).restore(tampered,o.day,r),"Same-day credential cannot grant additional seats")
	for p in r.people:
		if p.entity_id==future_teacher:p.withholding=true
	check(_named_school_day(e,o,r,career,stock,techs),"Withheld graduate leaves room for willing replacement")
	check(e.view().tiers.elementary.attending==12 and e.teacher_assignments()[0].entity_id!=future_teacher,"Unavailable graduate cannot create extra teaching capacity")
	_craft_backfill_test(e,o,r,world,stock.catalog,future_teacher,techs)

func _complete_actual_day(owner,day:int)->bool:
	for i in 1000:
		var tick:Dictionary=owner.advance_calendar(day,128)
		if not tick.ok:return false
		if not tick.pending:return true
	return false

func _craft_backfill_test(education:Education,schools:QualifiedOwner,r:QualifiedRegistry,world,catalog,graduate:String,techs:Array)->void:
	# Prepare a genuine ordinary production workplace, not a simulated
	# productivity receipt. Keep the earned grade history; the classroom
	# fixture now has no running campus, as in a temporarily closed school.
	schools.rows=[]
	var stock:=Production.new(catalog)
	var owner:=Construction.new()
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	check(owner.configure(world,stock,defs,schools.day,7),"Actual production-construction owner at graduated cohort day")
	owner.assign_camp([0.0,0.0])
	var d:Dictionary=owner.definition("BLD-000133")
	var req:Dictionary={}
	for stage in d.stages:
		for material in stage.materials:req[material]=int(req.get(material,0))+int(stage.materials[material])
	req["oak_log"]=int(req.get("oak_log",0))+20
	for material in req:check(stock.credit_external(material,req[material],"educated-craft:"+material),"Actual workshop and two finite recipe inputs")
	var building:Dictionary=owner.place("BLD-000133",0,60.0/world.radius,schools.day,["wood.basic","stone_tools"],false,"Stone Age")
	check(building.ok,"Actual ordinary workshop placed")
	if not building.ok:return
	var site:String=building.instance.id
	check(owner.set_crew(site,2).ok,"Actual workshop construction crew")
	for i in 12:
		if not _complete_actual_day(owner,schools.day+1) or not step(education,schools,r,techs).ok:
			check(false,"Actual construction and education day");return
	check(owner.is_operational(site) and education.view().attendance.is_empty(),"Genuine completed workshop; no phantom school attendance")
	var e:=Education.new(owner)
	check(e.restore(education.snapshot(),schools.day,r) and e.prior_craft_foundation(graduate,schools.day+1),"Exact earned grade history carried to the real construction authority")
	for p in r.people:
		if p.entity_id==graduate:p.withholding=false
	var career:=Career.new(world,owner)
	check(career.restore({},schools.day,r),"Fresh named workshop career authority")
	var ordinary:Array=[]
	for p in r.workforce_residents():ordinary.append(p.entity_id)
	check(career.choose(ordinary,"craftsman")!=graduate and career.willing(graduate,"craftsman"),"Ordinary preference alone would select another willing adult")
	for attempt in 2:
		var day:int=r.day+1
		if attempt==1:
			for p in r.people:
				if p.entity_id==graduate:p.withholding=true
		var made:Dictionary=owner.start_recipe(site,"split_oak_log",["stone_tools","wood.basic"],"Stone Age",1)
		check(made.ok,"Actual recipe starts from finite stock")
		if not made.ok:return
		var job_id:String=made.job_id
		check(career.prepare_educated_workday(day,r,stock,null,e),"Named production position offered to available adults")
		var offered:Array=career.snapshot().plan.jobs["craftsman:"+job_id].people
		check(offered.size()==1 and ((offered[0]==graduate)==(attempt==0)),"Educated willing adult preferred; ordinary willing backfill when unavailable")
		if offered.is_empty():return
		var planned:=career.snapshot()
		var copy:=Career.new(world,owner)
		check(copy.restore(planned,day-1,r,e,null,null,stock) and copy.prepare_workday(day,r,stock) and copy.snapshot()==planned,"Interrupted named offer restores exactly without reranking")
		check(_complete_actual_day(owner,day),"Genuine production day")
		check(career.finish_base_work(day,stock) and career.record_hunt(day,false),"Actual recipe work reconciled")
		career.authorize_water(day,0)
		check(career.record_water(day,null) and e.advance_day(day,r,[], "Stone Age",0,career,career.occupied_work_ids(day)).ok and career.advance_day(day,r,e,null).ok,"Education and named career reconcile actual production")
		r.day=day
		check(stock.job(job_id).status=="completed" and stock.reservation(stock.job(job_id).reservation_id).status=="consumed" and stock.audit().valid,"Real named recipe consumes input and produces unchanged output once")
		check(career.view().actual_shifts.get(offered[0],{})=={"role":"craftsman","station":job_id} and career.current_craft_foundation_shifts(e,day)==(1 if attempt==0 else 0),"Actual role receipt and qualified workforce count, not a promised job")
	check(stock.available("green_firewood")==16,"Two normal recipes, no free educational stock or extra output")

func _initialize()->void:
	var owner:=Owner.new()
	var registry:=Registry.new()
	var education:=Education.new(owner)
	for i in 6:registry.people.append(person("teacher%d"%i,-30*365))
	var student:=""
	for i in 100:
		if bool(education.profile("student%d"%i).higher_study_willing):student="student%d"%i;break
	registry.people.append(person(student,-6*365+3))
	registry.people.append(person("young",-3*365))
	var techs:=["research.education_school","research.education_advanced","research.education_university"]
	owner.rows=[{"id":"open","definition_id":"BLD-000031"},{"id":"elementary","definition_id":"PBL-000045"},{"id":"high","definition_id":"BLD-910011"},{"id":"uni","definition_id":"BLD-910015"}]
	for i in 2:check(step(education,owner,registry,techs).ok,"pre-six completed day")
	check(education.profile(student).stages[0].attendance_days==0,"no learning before age six")
	owner.disabled=["open"]
	step(education,owner,registry,techs)
	check(education.profile(student).stages[0].attendance_days==0,"high school cannot substitute for missing starter")
	owner.disabled=[]
	check(step(education,owner,registry,techs,6).crew_spent_today==0,"no education when adult labor fully committed")
	check(education.profile(student).stages[0].attendance_days==0,"no fictitious attendance")
	var result:=step(education,owner,registry,techs)
	check(result.ok and result.crew_spent_today==1 and education.profile(student).stages[0].attendance_days==1,"operational starter consumes one teacher")
	for i in 729:check(step(education,owner,registry,techs).ok,"starter attendance")
	check(education.profile(student).graduated==["starter"],"exact starter graduation")
	for i in 10:step(education,owner,registry,[])
	check(education.profile(student).stages[1].attendance_days==0,"locked elementary no attendance")
	owner.disabled=["elementary"]
	for i in 10:step(education,owner,registry,techs)
	check(education.profile(student).stages[1].attendance_days==0,"absent elementary no advancement")
	owner.disabled=[]
	for i in 1460:check(step(education,owner,registry,techs).ok,"elementary day")
	check(education.profile(student).graduated==["starter","elementary"],"elementary graduation")
	for i in 2191:check(step(education,owner,registry,techs).ok,"high day")
	check(education.profile(student).graduated==["starter","elementary","high"],"ordered high-school graduation")
	for i in 1460:check(step(education,owner,registry,techs).ok,"university day")
	check(education.profile(student).graduated==["starter","elementary","high","university"],"higher education after adulthood and high school")
	check(education.report_since(0,registry).size()>=4,"graduations journal derived")
	var snapshot:=education.snapshot()
	var clone:=Education.new(owner)
	check(clone.restore(snapshot,owner.day,registry),"save restore")
	check(clone.snapshot()==snapshot,"lossless state")
	var tampered:=snapshot.duplicate(true)
	tampered.records[student].graduated[0]=0
	check(not clone.restore(tampered,owner.day,registry),"invalid skipped prerequisite refused")
	check(clone.snapshot()==snapshot,"restore failure atomic")
	# Dead learners keep history but do not attend; no fabricated degrees for adults.
	check(education.profile("teacher0").graduated.is_empty(),"adult founders have no invented diplomas")
	check(education.advance_day(owner.day,registry,techs,"Modern").crew_spent_today==0,"same day idempotent")
	# Explicit interrupted learner with a deterministic preference to leave
	# and return, teaching and attendance remain distinct.
	var o2:=Owner.new();var r2:=Registry.new();var e2:=Education.new(o2)
	for i in 6:r2.people.append(person("t%d"%i,-30*365))
	var interrupted:=""
	for i in 10000:
		var id:="d%d"%i
		if e2._drops_out(id) and e2._returns(id):interrupted=id;break
	check(not interrupted.is_empty(),"dropout/resume preference fixture")
	r2.people.append(person(interrupted,-6*365))
	o2.rows=[{"id":"open","definition_id":"BLD-000031"}]
	step(e2,o2,r2,techs)
	o2.disabled=["open"]
	for i in 365:step(e2,o2,r2,techs)
	check(e2.profile(interrupted).dropout_day==366,"voluntary dropout after sustained interruption")
	check(e2.profile(interrupted).stages[0].attendance_days==1,"dropout preserves studied days")
	o2.disabled=[]
	for i in 364:step(e2,o2,r2,techs)
	check(e2.profile(interrupted).stages[0].attendance_days==1,"no attendance while withdrawn")
	step(e2,o2,r2,techs)
	check(e2.profile(interrupted).resume_day==731 and e2.profile(interrupted).stages[0].attendance_days==2,"independent resumption before age cap")
	check(Education.new(o2).restore(e2.snapshot(),o2.day,r2),"dropout history persists")
	# Late entrant may study as a married adult/parent, but must stop at
	# age 31 even if they have unfinished education. No family exclusion.
	var o3:=Owner.new();var r3:=Registry.new();var e3:=Education.new(o3)
	for i in 6:r3.people.append(person("t%d"%i,-35*365))
	var late:=""
	for i in 1000:
		var id:="late%d"%i
		if not e3._drops_out(id) and bool(e3.profile(id).higher_study_willing):late=id;break
	var learner:=person(late,-17*365)
	learner["married"]=true;learner["children"]=2
	r3.people.append(learner)
	o3.rows=owner.rows.duplicate(true)
	for i in 14*365+100:step(e3,o3,r3,techs)
	var late_profile:=e3.profile(late)
	check(late_profile.graduated==["starter","elementary","high"],"married adult may complete high school")
	check(int(late_profile.stages[3].attendance_days)>0 and int(late_profile.stages[3].attendance_days)<1460 and late_profile.stages[3].graduated_day==0,"age 30 limit prevents unfinished university credential")
	check(late_profile.last_attended==14*365-1,"no study after 31st birthday")
	check(Education.new(o3).restore(e3.snapshot(),o3.day,r3),"age-cap education save")
	# Connect to actual production and construction authorities. A planned
	# hearth is not a classroom until it is genuinely complete.
	var w:=ConstructionTest.FixtureWorld.new()
	var catalog:=Catalog.new()
	var stock:=Production.new(catalog)
	_qualified_teacher_test(Production.new(catalog),w,techs)
	var c:=Construction.new()
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	check(c.configure(w,stock,defs,0,6),"actual construction authority")
	c.assign_camp([0.0,0.0])
	var e4:=Education.new(c);var r4:=Registry.new()
	for i in 6:r4.people.append(person("adult%d"%i,-30*365))
	r4.people.append(person("pupil",-6*365))
	var d:Dictionary=c.definition("BLD-000031")
	var req:Dictionary={}
	for stage in d.stages:
		for material in stage.materials:req[material]=int(req.get(material,0))+int(stage.materials[material])
	for material in req:check(stock.credit_external(material,req[material],"education:"+material),"actual owned material")
	var proposal:Dictionary=c.place("BLD-000031",0,60.0/w.radius,0,["stone_tools","wood.basic"],false,"Stone Age")
	check(proposal.ok,"actual hearth placement")
	if proposal.ok:
		var site_id:String=proposal.instance.id
		check(c.set_crew(site_id,2).ok,"actual building crew")
		for day in range(1,15):
			var complete:=false
			for i in 1000:
				var tick:Dictionary=c.advance_calendar(day,128)
				if not tick.ok:break
				if not tick.pending:complete=true;break
			check(complete,"genuine completed day")
			var before_attendance:int=e4.profile("pupil").stages[0].attendance_days
			var state:Dictionary=e4.advance_day(day,r4,[],"Stone Age",2)
			r4.day=day
			check(state.ok,"genuine education boundary")
			check(e4.profile("pupil").stages[0].attendance_days==before_attendance+(1 if c.is_operational(site_id) else 0),"only operational school day counts")
		check(e4.profile("pupil").stages[0].attendance_days>0 and stock.audit().valid,"actual constructed school educates and resources conserved")
	print("CITY_CITIZEN_EDUCATION_QA checks=%d failures=%d"%[checks,failed])
	quit(1 if failed>0 else 0)
