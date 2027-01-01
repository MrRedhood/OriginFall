extends RefCounted
## Individual education is separate from the settlement's research-point clock.
## A day of attendance requires one genuine operating campus, a seat and a
## teacher drawn from the uncommitted adult labor pool. Absence pauses study.
const Research=preload("res://game/scripts/settlement_research.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const Practical=preload("res://game/scripts/city_practical_school_catalog.gd")
const SCHEMA:=1
const MAX_DAY:=40000000
const MAX_RECORDS:=4096
const TIERS:=["starter","elementary","high","university"]
const YEARS:=[2,4,6,4]
const AGES:=[6,8,12,18]
const LABELS:=["Starter school","Elementary school","High school","University"]
const TEACHER_SEATS:=[8,12,12,8]
# An existing graduate can support up to 20% more pupils in the same
# working day, but never expand the physical classroom or grant extra days.
const QUALIFIED_SEAT_PERCENT:=120
const MAX_STUDY_AGE_DAYS:=31*365 # Age 30 inclusive.
const DROPOUT_PAUSE:=365
const RESUME_PAUSE:=365
enum Eligibility {READY,DECEASED,NOT_ARRIVED,WRONG_STAGE,TOO_YOUNG,AGE_LIMIT,WITHDRAWN,ADULT_STARTER,HIGHER_DECLINED}
var _owner
var last_day:=0
var start_day:=0
var _records:Dictionary={}
var _attendance:Array=[]
var _staff:Array=[]

func _init(construction)->void:
	_owner=construction

func synchronized(day:int)->bool:return last_day==day
func _whole(v,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and float(v)>=lo and float(v)<=hi
func _stage_days(tier:int)->int:return YEARS[tier]*365
func _new_record()->Dictionary:
	return {"days":[0,0,0,0],"began":[0,0,0,0],"graduated":[0,0,0,0],"last_attended":0,"dropout_day":0,"resume_day":0}
func _tier(record:Dictionary)->int:
	for i in TIERS.size():
		if int(record.graduated[i])==0:return i
	return TIERS.size()
func _age_day(p:Dictionary,day:int)->int:return day-int(p.birth_day)
func _willing(id:String)->bool:
	# Stable preference per identity, not a player-imposed assignment.
	return ("higher-study:"+id).sha256_text().left(8).hex_to_int()%100<75
func _drops_out(id:String)->bool:
	return ("dropout:"+id).sha256_text().left(8).hex_to_int()%100<25
func _returns(id:String)->bool:
	return ("resume-study:"+id).sha256_text().left(8).hex_to_int()%100<60
func _break_event(id:String,name:String,day:int,returned:bool)->Dictionary:
	return {"key":"education:%s:%s"%[id,"resume" if returned else "dropout"],"day":day,"kind":"event","entity_id":id,"name":name,"text":"%s %s."%[name,"chose to return to study" if returned else "chose to leave school after a prolonged interruption"]}
# Shared exact eligibility predicate and compact reason for the selected
# citizen inspector. Daily scheduling still evaluates only the code.
func _eligibility_code(p:Dictionary,record:Dictionary,tier:int,day:int)->int:
	if not bool(p.alive):return Eligibility.DECEASED
	if int(p.joined_day)>=day:return Eligibility.NOT_ARRIVED
	if tier<0 or tier>=TIERS.size() or _tier(record)!=tier:return Eligibility.WRONG_STAGE
	var age:=_age_day(p,day)
	if age<AGES[tier]*365:return Eligibility.TOO_YOUNG
	if age>=MAX_STUDY_AGE_DAYS:return Eligibility.AGE_LIMIT
	if int(record.dropout_day)>0 and int(record.resume_day)==0:return Eligibility.WITHDRAWN
	if tier==0 and age>=18*365 and int(record.days[0])==0:return Eligibility.ADULT_STARTER
	if tier==3 and not _willing(str(p.entity_id)):return Eligibility.HIGHER_DECLINED
	return Eligibility.READY

func _eligible(p:Dictionary,record:Dictionary,tier:int,day:int)->bool:
	return _eligibility_code(p,record,tier,day)==Eligibility.READY

func _eligibility_label(code:int,tier:int)->String:
	match code:
		Eligibility.READY:return "Age and prior-stage requirements met"
		Eligibility.DECEASED:return "Deceased"
		Eligibility.NOT_ARRIVED:return "Not yet eligible after arrival or birth"
		Eligibility.WRONG_STAGE:return "Previous study stage must be completed"
		Eligibility.TOO_YOUNG:return "Requires age %d"%AGES[tier]
		Eligibility.AGE_LIMIT:return "Study stops after age 30"
		Eligibility.WITHDRAWN:return "Voluntarily withdrew; no return recorded"
		Eligibility.ADULT_STARTER:return "Starter study must begin before adulthood"
		Eligibility.HIGHER_DECLINED:return "Citizen does not choose university study"
	return "Not eligible"

func _prior_graduate(records:Dictionary,id:String,tier:int,day:int)->bool:
	var record:Dictionary=records.get(id,{})
	if record.is_empty():return false
	var graduated:int=int(record.graduated[tier])
	return graduated>0 and graduated<day

# Completion of elementary study is a general foundation for voluntary
# craftsmanship: it is not a trade-specific license or free production.
func prior_craft_foundation(id:String,day:int)->bool:
	return day>0 and day<=last_day+1 and _prior_graduate(_records,id,1,day)

func _teacher_capacity(capacity:int,tier:int,qualified:bool)->int:
	var seats:int=TEACHER_SEATS[tier]
	if qualified:seats=floori(float(seats*QUALIFIED_SEAT_PERCENT)/100.0)
	return mini(capacity,seats)

func _physical_capacity(def:Dictionary,tier:int)->int:
	if Practical.is_alias(str(def.get("id",""))):return Practical.seats(str(def.id)) if Practical.alias_matches(def,_owner) else 0
	var capacity:=int(def.get("capacity",0))
	return 8 if tier==0 and capacity==0 else capacity

func _schools(techs:Array,era:String)->Array:
	var out:Array=[]
	for b in _owner.list_instances():
		var def_id:=str(b.definition_id)
		if not Research.SCHOOL_TIERS.has(def_id) or not _owner.is_operational(str(b.id)):continue
		var d:Dictionary=_owner.definition(def_id)
		if d.is_empty():continue
		if Practical.is_alias(def_id) and not Practical.alias_entitled(_owner,b):continue
		var rank:int=_owner.ERA_ORDER.find(era)
		var required:int=_owner.ERA_ORDER.find(Camp.required(d,_owner.ERA_ORDER,true))
		if required<0 or rank<required:continue
		var gate:String=_owner.research_family(def_id)
		if not gate.is_empty() and "research."+gate not in techs:continue
		var tier:int=TIERS.find(Research.SCHOOL_TIERS[def_id])
		# The open-air starter hearth does not declare classrooms; its explicit
		# teaching circle holds eight. Other zero-capacity definitions cannot teach.
		var capacity:=_physical_capacity(d,tier)
		if capacity<=0:continue
		out.append({"tier":tier,"school_id":str(b.id),"definition_id":def_id,"seats":_teacher_capacity(capacity,tier,false),"qualified_seats":_teacher_capacity(capacity,tier,true)})
	out.sort_custom(func(a,b):return int(a.tier)<int(b.tier) or (a.tier==b.tier and str(a.school_id)<str(b.school_id)))
	return out
func _graduation(id:String,name:String,tier:int,day:int)->Dictionary:
	return {"key":"education:%s:%s"%[id,TIERS[tier]],"day":day,"kind":"event","entity_id":id,"name":name,"tier":TIERS[tier],"text":"%s completed %s."%[name,LABELS[tier]]}

func advance_day(day:int,survival,techs:Array,era:String,workers_already_used:int=0,careers=null,occupied_ids:Array=[])->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"crew_spent_today":0,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or workers_already_used<0 or survival==null or _owner==null or _owner.current_day()!=day or _owner.pending_work() or not survival.synchronized(day-1):return {"ok":false,"reason":"Education requires the next completed construction day and previous completed citizen registry."}
	var people:Dictionary={}
	for p in survival.all_residents():people[str(p.entity_id)]=p
	if people.size()>MAX_RECORDS:return {"ok":false,"reason":"Education citizen limit exceeded."}
	var work:Dictionary=_owner.workforce_snapshot()
	var reserved:=int(work.used)+workers_already_used
	var pool:Array=[]
	for p in survival.workforce_residents():
		var id:=str(p.entity_id)
		if people.has(id) and bool(p.alive) and _age_day(p,day)>=18*365 and id not in pool:pool.append(id)
	pool.sort()
	if careers!=null and careers.has_workday(day):
		for id in occupied_ids:pool.erase(id)
		pool=pool.slice(mini(workers_already_used,pool.size()))
	else:
		pool=pool.slice(mini(reserved,pool.size()))
		pool=pool.slice(0,mini(pool.size(),maxi(0,int(work.available)-workers_already_used)))
		for id in occupied_ids:pool.erase(id)
	var initial_pool:=pool.size()
	_staff=[];_attendance=[]
	var events:Array=[]
	var attended:Dictionary={}
	var queues:Array=[[],[],[],[]]
	var ids:=people.keys();ids.sort()
	for id in ids:
		var row:Dictionary=people[id]
		var rec:Dictionary=_records.get(id,_new_record())
		var tier:=_tier(rec)
		if _records.has(id) and tier<TIERS.size() and bool(row.alive) and _age_day(row,day)<MAX_STUDY_AGE_DAYS:
			if int(rec.dropout_day)==0 and _drops_out(id) and day-int(rec.last_attended)>=DROPOUT_PAUSE and _age_day(row,day)>=AGES[tier]*365:
				rec.dropout_day=day
				events.append(_break_event(id,str(row.display_name),day,false))
			elif int(rec.dropout_day)>0 and int(rec.resume_day)==0 and _returns(id) and day-int(rec.dropout_day)>=RESUME_PAUSE:
				rec.resume_day=day
				events.append(_break_event(id,str(row.display_name),day,true))
		if tier<TIERS.size() and _eligible(row,rec,tier,day):queues[tier].append(id)
	for tier in TIERS.size():
		# Continuing students first, then oldest eligible pupils, stable ID tie-break.
		queues[tier].sort_custom(func(a,b):
			var ad:int=int(_records.get(a,_new_record()).days[tier]);var bd:int=int(_records.get(b,_new_record()).days[tier])
			if ad!=bd:return ad>bd
			if people[a].birth_day!=people[b].birth_day:return int(people[a].birth_day)<int(people[b].birth_day)
			return str(a)<str(b))
	var study_candidates:Dictionary={}
	var schools:=_schools(techs,era)
	# Eligible adults waiting for a nonexistent or locked school can work.
	# Do not exempt them from mentoring simply because a later tier exists.
	var offered_tiers:Dictionary={}
	for school in schools:offered_tiers[int(school.tier)]=true
	for offered in offered_tiers:
		for id in queues[int(offered)]:study_candidates[id]=true
	var practical_history:Dictionary={}
	for school in schools:
		if pool.is_empty():break
		var tier:=int(school.tier)
		var candidates:Array=queues[tier]
		var learners:Array=[]
		# Prefer adults not waiting on this school as teachers; no identity
		# is allowed to occupy more than one teaching/learning labor slot.
		var teacher:String=""
		var eligible_teachers:Array=pool
		if Practical.is_alias(str(school.definition_id)) and (careers==null or not careers.has_workday(day)):continue
		if careers!=null and Practical.requires_mentor(str(school.definition_id)):
			eligible_teachers=[]
			for id in pool:
				if not practical_history.has(id):practical_history[id]=careers.profile(str(id)).get("work_history",{})
				if Practical.mentor_eligible(str(school.definition_id),practical_history[id],day):eligible_teachers.append(id)
			if eligible_teachers.is_empty():continue
		var mentors:Array=[]
		for id in eligible_teachers:
			if not study_candidates.has(id):mentors.append(id)
		if careers!=null:
			# Prefer an adult who has actually completed the applicable tier;
			# initial settlements may still use practical mentors until graduated
			# teachers exist, rather than creating a bootstrapping deadlock.
			var qualified:Array=[]
			for id in mentors:
				if _prior_graduate(_records,str(id),tier,day):qualified.append(id)
			teacher=careers.choose(qualified,"teacher",self)
			if teacher.is_empty():teacher=careers.choose(mentors,"teacher",self)
			if teacher.is_empty():teacher=careers.choose(eligible_teachers,"teacher",self)
			if teacher.is_empty():continue
		else:
			teacher=str(mentors[0]) if not mentors.is_empty() else str(pool[0])
		# Legacy/anonymous days cannot claim the graduate throughput bonus.
		# Career authority will commit this exact named teacher/station shift.
		var qualified_day:bool=careers!=null and careers.has_workday(day) and _prior_graduate(_records,teacher,tier,day)
		var seat_limit:int=int(school.qualified_seats) if qualified_day else int(school.seats)
		for id in candidates:
			if id==teacher or attended.has(id):continue
			var adult:=_age_day(people[id],day)>=18*365
			if adult and id not in pool:continue
			learners.append(id)
			if learners.size()>=seat_limit:break
		if learners.is_empty():continue
		pool.erase(teacher);_staff.append({"entity_id":teacher,"school_id":school.school_id,"definition_id":school.definition_id,"tier":TIERS[tier]})
		for id in learners:
			if id in pool:pool.erase(id)
			attended[id]=true
			var rec:Dictionary=_records.get(id,_new_record())
			if int(rec.began[tier])==0:rec.began[tier]=day
			rec.days[tier]+=1;rec.last_attended=day
			if int(rec.days[tier])==_stage_days(tier):
				rec.graduated[tier]=day
				events.append(_graduation(id,str(people[id].display_name),tier,day))
			_records[id]=rec
			_attendance.append({"entity_id":id,"school_id":school.school_id,"definition_id":school.definition_id,"tier":TIERS[tier]})
	# A single willing research mentor, selected from adults not already
	# teaching, attending, constructing or providing other services. Existing
	# point clocks still own every earned point; duplicate facilities never
	# reserve more than one daily research-support worker.
	if careers!=null and careers.has_workday(day) and not pool.is_empty() and not schools.is_empty():
		var staffed_school_ids:=practical_staffed_ids()
		var active_clock:=false
		for classroom in schools:
			if not Practical.requires_mentor(str(classroom.definition_id)) or classroom.school_id in staffed_school_ids:
				active_clock=true;break
		if active_clock:
			var candidates:Array=[];var advanced_candidates:Array=[]
			for id in pool:
				if study_candidates.has(id):continue
				if _prior_graduate(_records,id,1,day):candidates.append(id)
				if _prior_graduate(_records,id,2,day):advanced_candidates.append(id)
			var worker:String=careers.choose(candidates,"teacher",self)
			var advanced_worker:String=careers.choose(advanced_candidates,"teacher",self)
			if not worker.is_empty():
				var choice:Dictionary={}
				var previous_boost:=0
				var rank:int=_owner.ERA_ORDER.find(era)
				for site in _owner.list_instances():
					var definition_id:=str(site.definition_id)
					var bonus:=ResearchSupport.bonus(definition_id)
					if Research.INSTITUTES.has(definition_id) and _owner.is_operational(str(site.id)):
						previous_boost=maxi(previous_boost,int(Research.INSTITUTES[definition_id]))
					if bonus<=previous_boost or (ResearchSupport.minimum_grade(definition_id)==2 and advanced_worker.is_empty()) or not ResearchSupport.entitled(_owner,site) or "research."+ResearchSupport.gate(definition_id) not in techs or not _owner.is_operational(str(site.id)) or not ResearchSupport.observation_eligible(_owner,site,day):continue
					var definition:Dictionary=_owner.definition(definition_id)
					var required:int=_owner.ERA_ORDER.find(Camp.required(definition,_owner.ERA_ORDER,true))
					if required<0 or rank<required or (bonus>=20 and rank<_owner.ERA_ORDER.find("Modern")):continue
					if choice.is_empty() or bonus>int(choice.bonus) or (bonus==int(choice.bonus) and str(site.id)<str(choice.id)):
						choice={"id":str(site.id),"definition_id":definition_id,"bonus":bonus}
				if not choice.is_empty() and int(choice.bonus)>previous_boost:
					var selected_worker:=advanced_worker if ResearchSupport.minimum_grade(choice.definition_id)==2 else worker
					pool.erase(selected_worker)
					_staff.append({"entity_id":selected_worker,"school_id":choice.id,"definition_id":choice.definition_id,"tier":ResearchSupport.TIER})
	last_day=day
	return {"ok":true,"day":day,"crew_spent_today":initial_pool-pool.size(),"events":events}

func profile(entity_id:String)->Dictionary:
	var record:Dictionary=_records.get(entity_id,_new_record())
	var tier:=_tier(record)
	var graduated:Array=[]
	var stages:Array=[]
	for i in TIERS.size():
		if int(record.graduated[i])>0:graduated.append(TIERS[i])
		stages.append({"tier":TIERS[i],"label":LABELS[i],"attendance_days":int(record.days[i]),"required_days":_stage_days(i),"began_day":int(record.began[i]),"graduated_day":int(record.graduated[i])})
	return {"entity_id":entity_id,"next_tier":TIERS[tier] if tier<TIERS.size() else "complete","graduated":graduated,"stages":stages,"last_attended":record.last_attended,"higher_study_willing":_willing(entity_id),"dropout_day":int(record.dropout_day),"resume_day":int(record.resume_day)}
# Selected-only completed-day education evidence. The actual scheduling
# predicate supplies eligibility; current seats are a maximum before
# teachers and learners compete for available labor.
func selected_study_view(person:Dictionary,day:int,techs:Array,era:String)->Dictionary:
	if day!=last_day or _owner==null or _owner.current_day()!=day or _owner.pending_work():return {}
	if not person.get("entity_id") is String or not bool(person.get("alive",false)):return {}
	var id:String=person.entity_id
	var record:Dictionary=_records.get(id,_new_record())
	var tier:=_tier(record)
	var attained:Array[String]=[]
	for i in TIERS.size():
		if int(record.graduated[i])>0:attained.append(LABELS[i])
	var result:Dictionary={"day":day,"attained":attained,"last_attended":int(record.last_attended),"completed":tier>=TIERS.size(),"actual_school":"","actual_school_id":""}
	for row in _attendance:
		if row.entity_id!=id:continue
		result.actual_school_id=str(row.school_id)
		result.actual_school=str(_owner.definition(str(row.definition_id)).get("name",row.school_id))
		break
	if result.completed:return result
	result["next_stage"]=LABELS[tier];result["minimum_age"]=AGES[tier]
	result["prior_stage"]="" if tier==0 else LABELS[tier-1]
	result["attendance_days"]=int(record.days[tier]);result["required_days"]=_stage_days(tier)
	result["withdrawn"]=int(record.dropout_day)>0 and int(record.resume_day)==0
	result["eligible_day"]=day+1;result["adult_next_day"]=_age_day(person,day+1)>=18*365;result["eligible"]=false;result["eligibility"]="Simulation calendar limit"
	if day>=MAX_DAY:return result
	var code:=_eligibility_code(person,record,tier,day+1)
	result.eligible=code==Eligibility.READY;result.eligibility=_eligibility_label(code,tier)
	if not result.eligible:return result
	var campuses:=0;var seats:=0;var qualified_seats:=0;var staff:=0;var specialist:=0
	for school in _schools(techs,era):
		if int(school.tier)!=tier:continue
		campuses+=1;seats+=int(school.seats);qualified_seats+=int(school.qualified_seats)
		if Practical.requires_mentor(str(school.definition_id)):specialist+=1
	for row in _staff:
		if row.tier==TIERS[tier]:staff+=1
	result["campuses"]=campuses;result["seats"]=seats;result["qualified_seats"]=qualified_seats;result["recorded_teachers"]=staff;result["specialist_campuses"]=specialist
	return result

func validate_practical_mentors(careers)->bool:
	# This checks the latest actual shift on restore. Grade history remains
	# general education, not a specialization transcript. Old scenarios
	# without any career authority intentionally retain ordinary schooling.
	# Validate any attendance above the baseline against the independently
	# restored completed career shift; a graduation alone is insufficient.
	var counts:Dictionary={}
	for pupil in _attendance:
		var school_id:String=pupil.school_id
		counts[school_id]=int(counts.get(school_id,0))+1
	var shifts:Dictionary={}
	var checked_shifts:=false
	for row in _staff:
		var def_id:=str(row.definition_id)
		if row.tier==ResearchSupport.TIER:
			if careers==null or careers.last_day!=last_day or not _prior_graduate(_records,str(row.entity_id),ResearchSupport.minimum_grade(def_id),last_day):return false
			if not checked_shifts:
				shifts=careers.view().actual_shifts;checked_shifts=true
			var support_shift:Dictionary=shifts.get(row.entity_id,{})
			if support_shift.get("role")!="teacher" or support_shift.get("station")!=row.school_id or not careers.willing(str(row.entity_id),"teacher",self):return false
			var support_site:Dictionary=_owner.get_instance(str(row.school_id));var support_def:Dictionary=_owner.definition(def_id)
			if support_site.is_empty() or str(support_site.definition_id)!=def_id or not ResearchSupport.matches(support_def,_owner) or "research."+ResearchSupport.gate(def_id) not in support_site.get("accepted_techs",[]) or int(support_site.created_day)>=last_day or int(support_site.stage_index)!=support_def.stages.size() or not ResearchSupport.observation_eligible(_owner,support_site,last_day):return false
			continue
		var tier:int=TIERS.find(row.tier)
		var definition:Dictionary=_owner.definition(def_id)
		var capacity:=_physical_capacity(definition,tier)
		if int(counts.get(row.school_id,0))>_teacher_capacity(capacity,tier,false):
			if careers==null or careers.last_day!=last_day or not _prior_graduate(_records,str(row.entity_id),tier,last_day):return false
			if not checked_shifts:
				shifts=careers.view().actual_shifts
				checked_shifts=true
			var shift:Dictionary=shifts.get(row.entity_id,{})
			if shift.get("role")!="teacher" or shift.get("station")!=row.school_id or not careers.willing(str(row.entity_id),"teacher",self):return false
			if _owner.has_method("get_instance"):
				var site:Dictionary=_owner.get_instance(str(row.school_id))
				if site.is_empty() or str(site.definition_id)!=def_id or int(site.created_day)>=last_day or int(site.stage_index)!=definition.stages.size():return false
		# New alias sites cannot inherit the historical no-career teaching
		# exception used by other old school identities.
		if Practical.is_alias(def_id):
			if careers==null or careers.last_day!=last_day:return false
			if not checked_shifts:
				shifts=careers.view().actual_shifts;checked_shifts=true
			var alias_shift:Dictionary=shifts.get(row.entity_id,{})
			if alias_shift.get("role")!="teacher" or alias_shift.get("station")!=row.school_id or not careers.willing(str(row.entity_id),"teacher",self):return false
		if careers==null or not Practical.requires_mentor(def_id):continue
		if not Practical.mentor_eligible(def_id,careers.profile(str(row.entity_id)).get("work_history",{}),last_day):return false
		if _owner.has_method("get_instance"):
			var building:Dictionary=_owner.get_instance(str(row.school_id));var def:Dictionary=_owner.definition(def_id)
			if building.is_empty() or def.is_empty() or str(building.definition_id)!=def_id or int(building.created_day)>=last_day or int(building.stage_index)!=def.stages.size():return false
	return true

# Called only once the actual research owner has restored its gate
# table. Preactivation shells without a placement entitlement are valid
# historical buildings but cannot have a new operational class.
func validate_alias_research(purchased:Dictionary)->bool:
	for row in _staff:
		var id:=str(row.definition_id)
		var support:bool=row.tier==ResearchSupport.TIER
		if not support and not Practical.is_alias(id):continue
		var site:Dictionary=_owner.get_instance(str(row.school_id))
		var gate:=ResearchSupport.gate(id) if support else Practical.gate(id)
		var entitled:=ResearchSupport.entitled(_owner,site) if support else Practical.alias_entitled(_owner,site)
		if not entitled or not purchased.has(gate) or int(purchased[gate])>int(site.created_day):return false
	return true

func practical_staffed_ids()->Array:
	var out:Array=[]
	for row in _staff:
		if Practical.requires_mentor(str(row.definition_id)) or row.tier==ResearchSupport.TIER:out.append(str(row.school_id))
	return out
func teacher_assignments()->Array:return _staff.duplicate(true)
func view()->Dictionary:
	var counts:Dictionary={}
	for tier in TIERS:counts[tier]={"attending":0,"graduates":0}
	for a in _attendance:counts[a.tier].attending+=1
	for r in _records.values():
		for i in TIERS.size():
			if int(r.graduated[i])>0:counts[TIERS[i]].graduates+=1
	return {"day":last_day,"tiers":counts,"teachers":_staff.duplicate(true),"attendance":_attendance.duplicate(true)}
# Read-only next-day eligibility and today's actual school/attendance
# evidence. No new educational assignments or second progress ledger.
func staffing_candidate_tier(entity_id:String,birth_day:int,joined_day:int,day:int)->int:
	if day!=last_day+1 or day>MAX_DAY:return -1
	var record:Dictionary=_records.get(entity_id,_new_record())
	var tier:=_tier(record)
	return tier if tier<TIERS.size() and _eligible({"entity_id":entity_id,"alive":true,"birth_day":birth_day,"joined_day":joined_day},record,tier,day) else -1

func staffing_capacity(day:int,techs:Array,era:String)->Dictionary:
	if day!=last_day or _owner.current_day()!=day or _owner.pending_work():return {}
	var tiers:Dictionary={}
	for i in TIERS.size():tiers[TIERS[i]]={"label":LABELS[i],"campuses":0,"seats":0,"qualified_seats":0,"staffed":0,"attending":0,"graduates":0,"eligible_next_day":0}
	# Identical research, era, condition and effective class-size rules as
	# actual teacher scheduling; do not count planned/locked campuses.
	for school in _schools(techs,era):
		var tier:String=TIERS[int(school.tier)]
		tiers[tier].campuses+=1;tiers[tier].seats+=int(school.seats);tiers[tier].qualified_seats+=int(school.qualified_seats)
	for row in _staff:
		if tiers.has(row.tier):tiers[row.tier].staffed+=1
	for row in _attendance:tiers[row.tier].attending+=1
	for record in _records.values():
		for i in TIERS.size():
			if int(record.graduated[i])>0:tiers[TIERS[i]].graduates+=1
	return {"day":day,"eligible_day":day+1,"tiers":tiers}

func report_since(day:int,survival=null)->Array:
	var names:Dictionary={}
	if survival!=null:
		for p in survival.all_residents():names[str(p.entity_id)]=str(p.display_name)
	var out:Array=[]
	for id in _records:
		var rec:Dictionary=_records[id]
		if int(rec.dropout_day)>day and int(rec.dropout_day)>0:out.append(_break_event(id,str(names.get(id,id)),int(rec.dropout_day),false))
		if int(rec.resume_day)>day and int(rec.resume_day)>0:out.append(_break_event(id,str(names.get(id,id)),int(rec.resume_day),true))
		for tier in TIERS.size():
			var d:=int(_records[id].graduated[tier])
			if d>day and d>0:out.append(_graduation(id,str(names.get(id,id)),tier,d))
	out.sort_custom(func(a,b):return int(a.day)<int(b.day) or (a.day==b.day and str(a.key)<str(b.key)))
	return out
func snapshot()->Dictionary:
	return {"schema":SCHEMA,"last_day":last_day,"start_day":start_day,"records":_records.duplicate(true),"staff":_staff.duplicate(true),"attendance":_attendance.duplicate(true)}

func restore(raw:Variant,completed_day:int,survival)->bool:
	if not raw is Dictionary or raw.get("schema")!=SCHEMA or not _whole(raw.get("last_day"),completed_day,completed_day) or not _whole(raw.get("start_day"),0,completed_day) or survival==null or not survival.synchronized(completed_day):return false
	if not raw.get("records") is Dictionary or raw.records.size()>MAX_RECORDS or not raw.get("staff") is Array or not raw.get("attendance") is Array or raw.staff.size()>MAX_RECORDS or raw.attendance.size()>MAX_RECORDS:return false
	var people:Dictionary={}
	for p in survival.all_residents():people[str(p.entity_id)]=p
	var records:Dictionary={}
	for id in raw.records:
		if not id is String or not people.has(id):return false
		var r:Variant=raw.records[id]
		if not r is Dictionary:return false
		for key in ["days","began","graduated"]:
			if not r.get(key) is Array or r[key].size()!=TIERS.size():return false
		var p:Dictionary=people[id]
		var end:=completed_day if bool(p.alive) else int(p.death_day)
		if not _whole(r.get("last_attended"),int(raw.start_day)+1,end):return false
		var prev:=int(raw.start_day)
		var last_attended:=int(r.last_attended)
		var latest:=0
		var copy:=_new_record()
		if not _whole(r.get("dropout_day"),0,end) or not _whole(r.get("resume_day"),0,end):return false
		var dropout:=int(r.dropout_day);var resume:=int(r.resume_day)
		if dropout>0 and (not _drops_out(id) or dropout<=int(raw.start_day) or _age_day(p,dropout)>=MAX_STUDY_AGE_DAYS):return false
		if resume>0 and (dropout==0 or not _returns(id) or resume-dropout<RESUME_PAUSE or _age_day(p,resume)>=MAX_STUDY_AGE_DAYS):return false
		if dropout>0 and resume==0 and last_attended>=dropout:return false
		copy.dropout_day=dropout;copy.resume_day=resume
		for tier in TIERS.size():
			var n:Variant=r.days[tier];var b:Variant=r.began[tier];var g:Variant=r.graduated[tier]
			if not _whole(n,0,_stage_days(tier)) or not _whole(b,0,last_attended) or not _whole(g,0,last_attended):return false
			if int(n)==0:
				if int(b)!=0 or int(g)!=0:return false
				continue
			if tier>0 and int(r.graduated[tier-1])==0:return false
			if int(b)<=prev or int(b)<=int(p.joined_day) or _age_day(p,int(b))<AGES[tier]*365 or _age_day(p,int(b))>=MAX_STUDY_AGE_DAYS or (tier==0 and _age_day(p,int(b))>=18*365) or (tier==3 and not _willing(id)):return false
			if (int(n)==_stage_days(tier))!=(int(g)>0):return false
			if int(g)>0 and int(g)-int(b)+1<int(n):return false
			if last_attended-int(b)+1<int(n):return false
			prev=int(g)
			latest=tier+1
			copy.days[tier]=int(n);copy.began[tier]=int(b);copy.graduated[tier]=int(g)
		if latest==0 or (int(copy.graduated[latest-1])>0 and last_attended!=int(copy.graduated[latest-1])):return false
		if _age_day(p,last_attended)>=MAX_STUDY_AGE_DAYS:return false
		copy.last_attended=last_attended
		records[id]=copy
	var schools:Dictionary={}
	var users:Dictionary={}
	var learner_users:Dictionary={}
	var clean_staff:Array=[]
	var clean_attendance:Array=[]
	var support_seen:=false
	for row in raw.staff:
		if not row is Dictionary or not row.get("entity_id") is String or not people.has(row.entity_id) or users.has(row.entity_id) or _age_day(people[row.entity_id],completed_day)<18*365 or not row.get("school_id") is String or row.school_id.is_empty() or schools.has(row.school_id):return false
		var teacher:Dictionary=people[row.entity_id]
		if int(teacher.joined_day)>=completed_day or (not bool(teacher.alive) and int(teacher.death_day)<completed_day):return false
		var d:Dictionary=_owner.definition(str(row.get("definition_id","")))
		if d.is_empty():return false
		if row.get("tier")==ResearchSupport.TIER:
			if support_seen or not ResearchSupport.matches(d,_owner) or not _prior_graduate(records,str(row.entity_id),ResearchSupport.minimum_grade(str(row.definition_id)),completed_day):return false
			support_seen=true
			users[row.entity_id]=true;clean_staff.append(row.duplicate(true))
			continue
		if not Research.SCHOOL_TIERS.has(row.get("definition_id","")) or row.get("tier")!=Research.SCHOOL_TIERS[row.definition_id]:return false
		var t:int=TIERS.find(row.tier)
		var cap:=_physical_capacity(d,t)
		if cap<=0:return false
		# Career authority is restored immediately after education in a
		# session; validate_practical_mentors cross-checks above-base shifts.
		schools[row.school_id]={"tier":row.tier,"definition_id":row.definition_id,"count":0,"max":_teacher_capacity(cap,t,_prior_graduate(records,str(row.entity_id),t,completed_day))}
		users[row.entity_id]=true;clean_staff.append(row.duplicate(true))
	for row in raw.attendance:
		if not row is Dictionary or not row.get("entity_id") is String or not records.has(row.entity_id) or users.has(row.entity_id) or not schools.has(row.get("school_id","")):return false
		var school:Dictionary=schools[row.school_id]
		if row.get("tier")!=school.tier or row.get("definition_id")!=school.definition_id:return false
		var rec:Dictionary=records[row.entity_id]
		var t:int=TIERS.find(row.tier)
		if int(rec.last_attended)!=completed_day or int(rec.days[t])==0 or (int(rec.graduated[t])>0 and int(rec.graduated[t])!=completed_day):return false
		school.count+=1
		if int(school.count)>int(school.max):return false
		users[row.entity_id]=true;learner_users[row.entity_id]=true;clean_attendance.append(row.duplicate(true))
	for school in schools.values():
		if int(school.count)<=0:return false
	for id in records:
		if int(records[id].last_attended)==completed_day and not learner_users.has(id):return false
	_records=records;_staff=clean_staff;_attendance=clean_attendance;last_day=completed_day;start_day=int(raw.start_day)
	return true
