extends RefCounted
## Autonomous career interests and actual worked-role history. Only positions
## reported by the authoritative work owners become professions. Aspirations
## alone never produce jobs, crime accusations, companies or legal powers.
const SCHEMA:=1
const MAX_DAY:=40000000
const MAX_PEOPLE:=4096
const MAX_EVENTS:=256
const SUPPORTED:={"guard":"Guard","watch":"Watch guard","police":"Police officer","teacher":"Teacher"}
const INTERESTS:={"guard":"Guard","watch":"Watch guard","police":"Police officer","teacher":"Teacher","builder":"Builder","farmer":"Farmer","hunter":"Hunter","lawyer":"Lawyer","business_owner":"Business owner","leader":"Community leader","scholar":"Scholar","artisan":"Artisan"}
var _world
var _owner
var last_day:=0
var start_day:=0
var _records:Dictionary={}
var _shifts:Dictionary={}
var _events:Array=[]
var _score_cache:Dictionary={} # derived and bounded, never serialized

func _init(world,construction)->void:
	_world=world;_owner=construction

func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and float(v)>=lo and float(v)<=hi
func _score(id:String,role:String)->int:
	if _score_cache.has(id) and _score_cache[id].has(role):return int(_score_cache[id][role])
	var score:=("%s:career:%s:%s"%[str(_world.world_seed),id,role]).sha256_text().left(8).hex_to_int()%1000
	if INTERESTS.has(role) and (_score_cache.has(id) or _score_cache.size()<MAX_PEOPLE):
		if not _score_cache.has(id):_score_cache[id]={}
		_score_cache[id][role]=score
	return score

func preferences(entity_id:String)->Array[String]:
	var roles:Array[String]=[]
	for role in INTERESTS:roles.append(role)
	roles.sort_custom(func(a,b):
		var av:=_score(entity_id,a);var bv:=_score(entity_id,b)
		return av>bv if av!=bv else a<b)
	return roles

func willing(entity_id:String,role:String,_education=null)->bool:
	# Unqualified interest is not a job. Role availability, researched skills,
	# age, attendance, and actual vacant positions are validated by work owners.
	# Fixed independent preferences are unaffected by player commands.
	return SUPPORTED.has(role) and not entity_id.is_empty() and _score(entity_id,role)>=250

func choose(candidates:Array,role:String,education=null)->String:
	var best:="";var score:=-1
	for candidate in candidates:
		var id:String=str(candidate.get("entity_id","")) if candidate is Dictionary else str(candidate)
		if not willing(id,role,education):continue
		var value:=_score(id,role)
		# A small continuity preference discourages needless daily career churn.
		if _records.get(id,{}).get("last_role","")==role:value+=100
		if value>score or (value==score and (best.is_empty() or id<best)):
			best=id;score=value
	return best

func synchronized(day:int)->bool:return last_day==day
func last_profession(id:String)->String:return str(SUPPORTED.get(_records.get(id,{}).get("last_role",""),""))

func _actual_shifts(education,safety)->Dictionary:
	var out:Dictionary={}
	if education!=null:
		for row in education.teacher_assignments():
			var id:String=str(row.entity_id)
			if out.has(id):return {"ok":false}
			out[id]={"role":"teacher","station":str(row.school_id)}
	if safety!=null:
		for row in safety.staff_assignments():
			var id:String=str(row.entity_id);var role:String=str(row.role)
			if out.has(id) or role not in ["guard","watch","police"]:return {"ok":false}
			out[id]={"role":role,"station":str(row.station)}
	return {"ok":true,"shifts":out}

func _people(survival)->Dictionary:
	var out:Dictionary={}
	if survival!=null:
		for p in survival.all_residents():out[str(p.entity_id)]=p
	return out

func _adult_at(p:Dictionary,day:int)->bool:
	return int(p.joined_day)<day and day-int(p.birth_day)>=18*365 and (int(p.death_day)<0 or int(p.death_day)>=day)

func _event(p:Dictionary,id:String,role:String,day:int)->Dictionary:
	return {"key":"career:%s:%d"%[id,day],"day":day,"kind":"event","entity_id":id,"name":str(p.display_name),"role":role,"text":"%s chose and worked a shift as %s."%[str(p.display_name),SUPPORTED[role]]}

func advance_day(day:int,survival,education,safety)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or _owner==null or _owner.current_day()!=day or _owner.pending_work() or not (survival.synchronized(day-1) or survival.synchronized(day)):return {"ok":false,"reason":"Careers require a completed day boundary."}
	if education!=null and not education.synchronized(day) or safety!=null and not safety.synchronized(day):return {"ok":false,"reason":"Careers wait for actual work-owner shifts."}
	var people:=_people(survival)
	if people.size()>MAX_PEOPLE:return {"ok":false,"reason":"Citizen career limit exceeded."}
	var actual:=_actual_shifts(education,safety)
	if not actual.ok:return {"ok":false,"reason":"Overlapping/invalid citizen shifts."}
	var shifts:Dictionary=actual.shifts
	var ids:=shifts.keys();ids.sort()
	for id in ids:
		var shift:Dictionary=shifts[id]
		if not people.has(id) or not _adult_at(people[id],day) or not willing(id,shift.role,education):return {"ok":false,"reason":"Invalid or unwilling actual career placement "+id}
	# Advance state only after every shift is validated.
	var events:Array=[]
	for id in ids:
		var shift:Dictionary=shifts[id]
		var record:Dictionary=_records.get(id,{"first_day":day,"last_day":day,"last_role":"","roles":{}})
		if record.last_role!=shift.role:
			var event:=_event(people[id],id,shift.role,day)
			events.append(event);_events.append(event)
			while _events.size()>MAX_EVENTS:_events.pop_front()
		record.last_role=shift.role;record.last_day=day
		var role_record:Dictionary=record.roles.get(shift.role,{"first":day,"last":day,"days":0})
		role_record.last=day;role_record.days+=1;record.roles[shift.role]=role_record;_records[id]=record
	_shifts=shifts.duplicate(true);last_day=day
	return {"ok":true,"day":day,"events":events}

func profile(entity_id:String)->Dictionary:
	var ranked:=preferences(entity_id)
	var interests:Array=[]
	for role in ranked:interests.append({"role":role,"name":INTERESTS[role],"implemented":SUPPORTED.has(role),"willing":willing(entity_id,role)})
	var record:Dictionary=_records.get(entity_id,{})
	var shift:Dictionary=_shifts.get(entity_id,{})
	return {"entity_id":entity_id,"interests":interests,"preferred":INTERESTS[ranked[0]],"current_role":str(SUPPORTED.get(shift.get("role",""),"")),"last_profession":last_profession(entity_id),"last_work_day":int(record.get("last_day",0)),"work_history":record.get("roles",{}).duplicate(true),"current_station":str(shift.get("station",""))}

func view()->Dictionary:
	var counts:Dictionary={}
	for role in SUPPORTED:counts[role]=0
	for s in _shifts.values():counts[s.role]+=1
	return {"day":last_day,"current_counts":counts,"actual_shifts":_shifts.duplicate(true),"worked_citizens":_records.size(),"implemented_roles":SUPPORTED.duplicate(),"unimplemented_aspirations":interests_without_jobs()}

func interests_without_jobs()->Array:
	var out:Array=[]
	for role in INTERESTS:
		if not SUPPORTED.has(role):out.append(INTERESTS[role])
	return out

func report_since(day:int,_survival=null)->Array:
	var events:Array=[]
	for event in _events:
		if int(event.day)>day:events.append(event.duplicate(true))
	return events

func snapshot()->Dictionary:return {"schema":SCHEMA,"start_day":start_day,"last_day":last_day,"records":_records.duplicate(true),"shifts":_shifts.duplicate(true),"events":_events.duplicate(true)}

func restore(raw,completed_day:int,survival,education=null,safety=null)->bool:
	if raw==null or raw=={}:
		start_day=completed_day;last_day=completed_day;_records={};_shifts={};_events=[];return true
	if not raw is Dictionary or raw.size()!=6 or raw.get("schema")!=SCHEMA or not _whole(raw.get("start_day"),0,completed_day) or not _whole(raw.get("last_day"),int(raw.start_day),completed_day):return false
	var first:=int(raw.start_day);var final_day:=int(raw.last_day)
	if final_day<completed_day-1 or not raw.get("records") is Dictionary or raw.records.size()>MAX_PEOPLE or not raw.get("shifts") is Dictionary or not raw.get("events") is Array or raw.events.size()>MAX_EVENTS:return false
	var people:=_people(survival)
	if people.size()>MAX_PEOPLE:return false
	var normalized:Dictionary={}
	for id in raw.records:
		var r=raw.records[id]
		if not people.has(id) or not r is Dictionary or r.size()!=4 or not SUPPORTED.has(r.get("last_role")) or not _whole(r.get("first_day"),first+1,final_day) or not _whole(r.get("last_day"),int(r.first_day),final_day) or not _adult_at(people[id],int(r.first_day)) or not _adult_at(people[id],int(r.last_day)):return false
		if not r.get("roles") is Dictionary or r.roles.is_empty() or not r.roles.has(r.last_role):return false
		var total:=0;var min_day:=final_day;var max_day:=0;var roles:Dictionary={}
		for role in r.roles:
			var rr=r.roles[role]
			if not willing(id,role,education) or not rr is Dictionary or rr.size()!=3 or not _whole(rr.get("first"),int(r.first_day),int(r.last_day)) or not _whole(rr.get("last"),int(rr.first),int(r.last_day)) or not _whole(rr.get("days"),1,int(rr.last)-int(rr.first)+1):return false
			total+=int(rr.days);min_day=mini(min_day,int(rr.first));max_day=maxi(max_day,int(rr.last))
			roles[role]={"first":int(rr.first),"last":int(rr.last),"days":int(rr.days)}
		if min_day!=int(r.first_day) or max_day!=int(r.last_day) or int(roles[r.last_role].last)!=max_day or total>max_day-min_day+1:return false
		normalized[id]={"first_day":int(r.first_day),"last_day":int(r.last_day),"last_role":r.last_role,"roles":roles}
	var shifts:Dictionary={}
	for id in raw.shifts:
		var shift=raw.shifts[id]
		if not shift is Dictionary or shift.size()!=2 or not shift.get("station") is String or str(shift.station).is_empty() or not normalized.has(id) or normalized[id].last_day!=final_day or normalized[id].last_role!=shift.get("role"):return false
		shifts[id]=shift.duplicate(true)
	# On matching completed work-owner days require exact identities and roles.
	if final_day>first and (education==null or education.synchronized(final_day)) and (safety==null or safety.synchronized(final_day)):
		var actual:=_actual_shifts(education,safety)
		if not actual.ok or actual.shifts!=shifts:return false
	var events:Array=[];var prior_day:=first;var prior_id:=""
	for e in raw.events:
		if not e is Dictionary or not _whole(e.get("day"),first+1,final_day) or not e.get("entity_id") is String or not normalized.has(e.entity_id) or not SUPPORTED.has(e.get("role")) or not normalized[e.entity_id].roles.has(e.role):return false
		var d:=int(e.day);var rr:Dictionary=normalized[e.entity_id].roles[e.role]
		if d<int(rr.first) or d>int(rr.last) or not _adult_at(people[e.entity_id],d) or d<prior_day or (d==prior_day and str(e.entity_id)<=prior_id):return false
		var expected:=_event(people[e.entity_id],e.entity_id,e.role,d)
		if e.get("key")!=expected.key or e.get("kind")!=expected.kind or e.get("text")!=expected.text or e.get("name")!=expected.name:return false
		events.append(expected);prior_day=d;prior_id=e.entity_id
	start_day=first;last_day=final_day;_records=normalized;_shifts=shifts;_events=events
	return true
