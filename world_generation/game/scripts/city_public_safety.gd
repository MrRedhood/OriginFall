extends RefCounted
## Independent city district: abstract voluntary safety shifts, finite communal
## stock loss/recovery. Theft is a modeled stock incident, never an accusation
## against a citizen; no link between mental wellbeing and offending.
const Ranger=preload("res://game/scripts/city_forest_ranger.gd")
const SCHEMA:=1
const INTERVAL:=7
const BASE_RISK:=350
const MAX_STAFF:=12
const MAX_DAY:=40000000
const MAX_CASES:=8192
const MATERIALS:=["common_reed_fiber","oak_branch","oak_leaf","river_pebble","willow_twig"]
const STATIONS:={"BLD-000036":{"role":"watch","seats":2,"tech":"research.safety_watch","era":"Neolithic"},"BLD-920010":{"role":"police","seats":4,"tech":"research.safety_police","era":"Classical"}}
const PROFS:={"guard":"Guard","watch":"Watch guard","police":"Police officer"}
var _world
var _stock
var _owner
var _camp
var _people:Dictionary={}
var _ranger_survival:WeakRef
var last_day:=0
var start_day:=0
var _staff:Array=[]
var _last_duty:Dictionary={}
var _cases:Dictionary={}
var _prevented:Dictionary={}

# Derived, bounded indexes. No new authoritative incident rows or save fields.
# Oldest unresolved case is selected by numeric day; separate resource ranks
# preserve the original insertion order of the HUD's missing-stock map.
const RECENT_REPORT_DAYS:=64
var _open_case_keys:Array=[]
var _open_by_resource:Dictionary={}
var _open_rank:Dictionary={}
var _missing_totals:Dictionary={}
var _recovery_by_day:Dictionary={}
var _next_case_rank:=0
var _recent_key_compatible:=true

func _init(world,production,construction,camp)->void:
	_world=world;_stock=production;_owner=construction;_camp=camp
	if camp!=null:
		for p in camp.residents:_people[str(p.entity_id)]=str(p.display_name)

func _roll(day:int,label:String)->int:
	return ("%s:%d:%s"%[str(_world.world_seed),day,label]).sha256_text().left(8).hex_to_int()%1000

func _receipt(day:int)->String:return "safety:%s:%d"%[str(_world.world_seed),day]
func synchronized(day:int)->bool:return last_day==day
func _whole(v)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and absf(float(v))<=MAX_DAY*24
func _reduction(staff:Array)->int:
	var n:=0
	for row in staff:
		if row.get("profession")!=Ranger.PROFESSION:n+=int({"guard":35,"watch":75,"police":90}.get(row.role,0))
	return n
func _risk(staff:Array)->int:return maxi(25,BASE_RISK-_reduction(staff))
func _recovery(staff:Array)->int:
	var n:=0
	for row in staff:
		if row.get("profession")!=Ranger.PROFESSION:n+=int({"guard":70,"watch":150,"police":210}.get(row.role,0))
	return mini(850,n)
func staff_count()->int:return _staff.size()
func staff_assignments()->Array:return _staff.duplicate(true)
func last_profession(entity_id:String)->String:return str(_last_duty.get(entity_id,{}).get("profession",""))
func last_profession_record(entity_id:String,through_day:int)->Dictionary:
	var record:Dictionary=_last_duty.get(entity_id,{})
	var day:=int(record.get("day",-1));var name:=str(record.get("profession",""))
	return {"name":name,"day":day} if not name.is_empty() and day>=0 and day<=through_day else {}

func expected_external_ids()->Array:return []
func expected_reservation_ids()->Dictionary:
	var out:Dictionary={}
	for key in _cases:out[_receipt(int(key))]=true
	return out

func staff_plan(techs:Array,era:String,workforce_residents:Array,workers_already_used:int=0,careers=null,occupied_ids:Array=[])->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if _owner==null or _stock==null or workers_already_used<0:return out
	var roster:Dictionary={}
	for p in workforce_residents:
		if p is Dictionary and _people.has(str(p.get("entity_id",""))):roster[str(p.entity_id)]=true
	var ids:=roster.keys();ids.sort()
	var work:Dictionary=_owner.workforce_snapshot()
	var used:=int(work.used)+workers_already_used
	var count:=mini(MAX_STAFF,mini(maxi(0,int(work.available)-workers_already_used),maxi(0,ids.size()-used)))
	var seats:Array=[]
	var buildings:Array=_owner.list_instances()
	buildings.sort_custom(func(a,b):return str(a.id)<str(b.id))
	for role in ["police","watch"]:
		for b in buildings:
			var def_id:=str(b.definition_id)
			if not STATIONS.has(def_id):continue
			var spec:Dictionary=STATIONS[def_id]
			if spec.role!=role or not _owner.is_operational(str(b.id)) or not spec.tech in techs or not _stock.catalog.era_allows(era,spec.era):continue
			var d:Dictionary=_owner.definition(def_id)
			if d.get("safety_role")!=role or int(d.get("safety_staff",0))!=int(spec.seats):continue
			for i in int(spec.seats):seats.append({"role":role,"station":str(b.id)})
	for i in 2:seats.append({"role":"guard","station":"camp"})
	# Forestry duty never displaces regular existing safety seats and has
	# no contribution to the theft-risk/recovery arithmetic.
	var ranger_def:Dictionary=_owner.definition(Ranger.ID)
	if Ranger.matches(ranger_def) and "research."+Ranger.WATCH_GATE in techs and _stock.catalog.era_allows(era,str(ranger_def.era)):
		for b in buildings:
			if b.definition_id!=Ranger.ID or not _owner.is_operational(str(b.id)) or not Ranger.paid_site(_world,_owner,_stock,b,_owner.current_day()):continue
			for i in Ranger.SEATS:seats.append({"role":"watch","station":str(b.id),"profession":Ranger.PROFESSION})
	var pool:Array=ids.slice(mini(used,ids.size()))
	if careers!=null and careers.has_workday(_owner.current_day()):
		pool=ids.duplicate()
		for id in occupied_ids:pool.erase(id)
		pool=pool.slice(mini(workers_already_used,pool.size()))
		count=mini(MAX_STAFF,pool.size())
	else:
		for id in occupied_ids:pool.erase(id)
	for seat in seats:
		if pool.is_empty() or out.size()>=count:break
		var id:String=careers.choose(pool,str(seat.role)) if careers!=null else str(pool[0])
		if id.is_empty():continue
		pool.erase(id)
		out.append({"entity_id":id,"name":_people[id],"role":seat.role,"profession":str(seat.get("profession",PROFS[seat.role])),"station":seat.station})
	return out

func _index_case(key:Variant,row:Dictionary)->void:
	var rank:=_next_case_rank;_next_case_rank+=1
	if not key is String:_recent_key_compatible=false
	if int(row.recovered_day)>0:
		_recovery_by_day[int(row.recovered_day)]=key
		return
	_open_case_keys.append(key)
	var resource:String=row.resource
	var keys:Array=_open_by_resource.get(resource,[])
	keys.append(key);_open_by_resource[resource]=keys
	_open_rank[key]=rank
	_missing_totals[resource]=int(_missing_totals.get(resource,0))+int(row.units)

func _index_recovery(key:Variant,row:Dictionary,day:int)->void:
	_open_case_keys.pop_front()
	var resource:String=row.resource
	_open_by_resource[resource].erase(key)
	_open_rank.erase(key)
	var remaining:=int(_missing_totals[resource])-int(row.units)
	if remaining==0:
		_missing_totals.erase(resource);_open_by_resource.erase(resource)
	else:_missing_totals[resource]=remaining
	_recovery_by_day[day]=key

func _rebuild_history_index()->void:
	_open_case_keys.clear();_open_by_resource.clear();_open_rank.clear()
	_missing_totals.clear();_recovery_by_day.clear()
	_next_case_rank=0;_recent_key_compatible=true
	for key in _cases:_index_case(key,_cases[key])
	_open_case_keys.sort_custom(func(a,b):return int(a)<int(b))
	for key in _prevented:
		if not key is String:_recent_key_compatible=false

func advance_day(day:int,survival,techs:Array,era:String,workers_already_used:int=0,careers=null,occupied_ids:Array=[])->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[],"crew_spent_today":0,"staff":_staff.duplicate(true)}
	if day!=last_day+1 or day>MAX_DAY or _camp==null or _camp.point.size()!=2 or survival==null or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending():return {"ok":false,"reason":"Safety waits for the completed stock boundary."}
	_ranger_survival=weakref(survival)
	var roster:Array=survival.workforce_residents()
	for person in roster:
		var id:=str(person.entity_id);var citizen_name:=str(person.display_name)
		if id not in _people:_people[id]=citizen_name
		elif _people[id]!=citizen_name:return {"ok":false,"reason":"Invalid citizen identity"}
	_staff=staff_plan(techs,era,roster,workers_already_used,careers,occupied_ids)
	for p in _staff:_last_duty[p.entity_id]={"day":day,"profession":p.profession,"role":p.role,"station":p.station}
	# One bounded recovery attempt per day, oldest open incident first.
	if not _open_case_keys.is_empty():
		var key:Variant=_open_case_keys[0]
		var c:Dictionary=_cases[key]
		if not _staff.is_empty() and _roll(day,"recover:"+str(key))<_recovery(_staff) and _stock.release_reservation(_receipt(int(key))):
			c.recovered_day=day;c.recovery_staff=_staff.duplicate(true)
			_index_recovery(key,c,day)
	if day%INTERVAL==0 and not roster.is_empty() and _cases.size()+_prevented.size()<MAX_CASES:
		var candidates:Array=[]
		for id in MATERIALS:
			if _stock.catalog.has_resource(id) and _stock.available(id)>0:candidates.append(id)
		var roll:=_roll(day,"incident")
		if not candidates.is_empty() and roll<BASE_RISK:
			var id:String=candidates[_roll(day,"material")%candidates.size()]
			if roll<_risk(_staff):
				var units:=mini(_stock.available(id),1+_roll(day,"units")%3)
				if _stock.reserve_inputs({id:units},_receipt(day)):
					var key:=str(day)
					_cases[key]={"day":day,"resource":id,"units":units,"staff":_staff.duplicate(true),"recovered_day":-1,"recovery_staff":[]}
					_index_case(key,_cases[key])
			else:_prevented[str(day)]={"day":day,"resource":id,"staff":_staff.duplicate(true)}
	last_day=day
	return {"ok":true,"day":day,"events":report_since(day-1),"crew_spent_today":_staff.size(),"staff":_staff.duplicate(true)}

func _theft_event(c:Dictionary)->Dictionary:
	var name:=str(_stock.catalog.resource(str(c.resource)).get("name",c.resource))
	return {"key":"theft:"+str(c.day),"day":c.day,"kind":"event","text":"Theft reported: %d %s missing from communal stock."%[c.units,name]}

func _recovery_event(c:Dictionary)->Dictionary:
	var name:=str(_stock.catalog.resource(str(c.resource)).get("name",c.resource))
	return {"key":"recovery:"+str(c.day),"day":c.recovered_day,"kind":"event","text":"%s (%s) led recovery of %d %s to communal stock."%[c.recovery_staff[0].name,c.recovery_staff[0].profession,c.units,name]}

func _prevented_event(c:Dictionary)->Dictionary:
	return {"key":"prevented:"+str(c.day),"day":c.day,"kind":"event","text":"%s (%s) led a patrol that deterred a theft attempt; no communal stock lost."%[c.staff[0].name,c.staff[0].profession]}

func report_since(day:int)->Array:
	var events:Array=[]
	if day>=last_day:return events
	if _recent_key_compatible and day>=last_day-RECENT_REPORT_DAYS:
		# At most 64 direct dates, independent of lifetime history size.
		for date in range(maxi(day+1,start_day+1),last_day+1):
			var key:=str(date)
			if _cases.has(key):events.append(_theft_event(_cases[key]))
			if _recovery_by_day.has(date):events.append(_recovery_event(_cases[_recovery_by_day[date]]))
			if _prevented.has(key):events.append(_prevented_event(_prevented[key]))
	else:
		# Explicit broad historical requests, and previously accepted direct
		# non-JSON key types, retain exact legacy enumeration semantics.
		for c in _cases.values():
			if int(c.day)>day:events.append(_theft_event(c))
			if int(c.recovered_day)>day and int(c.recovered_day)>0:events.append(_recovery_event(c))
		for c in _prevented.values():
			if int(c.day)>day:events.append(_prevented_event(c))
	events.sort_custom(func(a,b):return int(a.day)<int(b.day) if int(a.day)!=int(b.day) else str(a.key)<str(b.key))
	return events

func view()->Dictionary:
	var missing:Dictionary={};var counts:={"guard":0,"watch":0,"police":0}
	var ranger_count:=0
	for p in _staff:
		if p.profession==Ranger.PROFESSION:ranger_count+=1
		else:counts[p.role]+=1
	var resources:Array=_missing_totals.keys()
	resources.sort_custom(func(a,b):return int(_open_rank[_open_by_resource[a][0]])<int(_open_rank[_open_by_resource[b][0]]))
	for id in resources:missing[id]=_missing_totals[id]
	var result:Dictionary={"ok":true,"day":last_day,"staff":_staff.duplicate(true),"guard_count":counts.guard,"watch_count":counts.watch,"police_count":counts.police,"risk_permille":_risk(_staff),"thefts":_cases.size(),"prevented":_prevented.size(),"recovered":_recovery_by_day.size(),"missing_stock":missing,"incidents":report_since(maxi(start_day,last_day-30))}
	if ranger_count>0:result["ranger_count"]=ranger_count
	return result

# Current, living staffed conservation authority only. A permanently
# unstaffed or condition-failed outpost has no effect on any gathering action.
func ranger_protection(lat:float,lon:float,day:int)->Dictionary:
	if day!=last_day or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending() or _ranger_survival==null:return {}
	var survived=_ranger_survival.get_ref()
	if survived==null:return {}
	for duty in _staff:
		if duty.profession!=Ranger.PROFESSION or not _owner.is_operational(str(duty.station)) or not survived.resident_profile(str(duty.entity_id)).get("alive",false):continue
		var b:Dictionary=_owner.get_instance(str(duty.station))
		if not Ranger.paid_site(_world,_owner,_stock,b,day):continue
		if _world.distance_m(lat,lon,float(b.lat),float(b.lon))<=Ranger.REACH:return {"worker":str(duty.entity_id),"station":str(duty.station),"radius_m":Ranger.REACH}
	return {}

func snapshot()->Dictionary:return {"schema":SCHEMA,"start_day":start_day,"last_day":last_day,"staff":_staff.duplicate(true),"last_duty":_last_duty.duplicate(true),"cases":_cases.duplicate(true),"prevented":_prevented.duplicate(true)}

# Additional cross-owner entitlement proof after restore validated every
# identity, shift, incident roll and stock reservation. No snapshot or
# per-duty temporary records; every historical occurrence and recovery
# still uses its own actual date, even for deceased citizens.
func _research_duty_valid(role:String,day:int,purchased:Dictionary)->bool:
	if role=="guard":return true
	var family:="safety_watch" if role=="watch" else "safety_police"
	return purchased.has(family) and int(purchased[family])<=day

func _ranger_research_valid(duty:Dictionary,day:int,purchased:Dictionary)->bool:
	if duty.get("profession")!=Ranger.PROFESSION:return true
	var b:Dictionary=_owner.get_instance(str(duty.get("station","")))
	return Ranger.paid_site(_world,_owner,_stock,b,day) and purchased.has(Ranger.GATE) and int(purchased[Ranger.GATE])<=int(b.created_day) and purchased.has(Ranger.WATCH_GATE) and int(purchased[Ranger.WATCH_GATE])<=day

func validate_research(purchased:Dictionary)->bool:
	for id in _last_duty:
		var duty:Dictionary=_last_duty[id]
		if not _research_duty_valid(duty.role,int(duty.day),purchased) or not _ranger_research_valid(duty,int(duty.day),purchased):return false
	for history in [_cases,_prevented]:
		for key in history:
			var incident:Dictionary=history[key]
			for duty in incident.staff:
				if not _research_duty_valid(duty.role,int(incident.day),purchased) or not _ranger_research_valid(duty,int(incident.day),purchased):return false
			for duty in incident.get("recovery_staff",[]):
				if not _research_duty_valid(duty.role,int(incident.recovered_day),purchased) or not _ranger_research_valid(duty,int(incident.recovered_day),purchased):return false
	return true

func _valid_staff(rows,day:int,survival,known_instances:Variant=null)->bool:
	if not rows is Array or rows.size()>MAX_STAFF:return false
	var people:Dictionary={};var stations:Dictionary={}
	var instances:Dictionary=known_instances if known_instances is Dictionary else {}
	if known_instances==null:
		for b in _owner.list_instances(true):instances[str(b.id)]=b
	for r in rows:
		if not r is Dictionary or r.size()!=5 or not r.get("entity_id") is String or not r.get("station") is String or not r.get("role") is String:return false
		var id:String=r.entity_id
		if not _people.has(id) or people.has(id) or r.get("name")!=_people[id] or not PROFS.has(r.role):return false
		if survival!=null and int(survival.states.get(id,{}).get("death_day",-1))>=0 and int(survival.states[id].death_day)<day:return false
		people[id]=true
		stations[r.station]=int(stations.get(r.station,0))+1
		if r.role=="guard":
			if r.station!="camp" or stations[r.station]>2 or r.get("profession")!=PROFS[r.role]:return false
		else:
			if not instances.has(r.station):return false
			var b:Dictionary=instances[r.station]
			var def_id:String=str(b.definition_id)
			if def_id==Ranger.ID:
				if r.role!="watch" or r.get("profession")!=Ranger.PROFESSION or stations[r.station]>Ranger.SEATS or not Ranger.paid_site(_world,_owner,_stock,b,day):return false
				if survival==null:return false
				var person:Dictionary=survival.career_identity(id)
				if person.is_empty() or int(person.joined_day)>=day or day-int(person.birth_day)<18*365:return false
			elif not STATIONS.has(def_id) or STATIONS[def_id].role!=r.role or r.get("profession")!=PROFS[r.role] or int(b.created_day)>day or int(STATIONS[def_id].seats)<stations[r.station]:return false
	return true

func restore(raw,completed_day:int,stock_data:Dictionary,survival=null)->bool:
	if survival!=null and survival.has_method("all_residents"):
		_ranger_survival=weakref(survival)
		for person in survival.all_residents():
			var id:=str(person.entity_id);var citizen_name:=str(person.display_name)
			if id not in _people:_people[id]=citizen_name
			elif _people[id]!=citizen_name:return false
	var receipts=stock_data.get("reservations",{})
	if not receipts is Dictionary or not stock_data.get("external",{}) is Dictionary:return false
	for id in stock_data.get("external",{}):
		if str(id).begins_with("safety:"):return false
	if raw==null or raw=={}:
		for id in receipts:
			if str(id).begins_with("safety:"):return false
		start_day=completed_day;last_day=completed_day;_staff=[];_last_duty={};_cases={};_prevented={}
		_rebuild_history_index();return true
	if not raw is Dictionary or raw.size()!=7 or raw.get("schema")!=SCHEMA:return false
	if not _whole(raw.get("start_day")) or not _whole(raw.get("last_day")):return false
	var first:=int(raw.start_day);var final_day:=int(raw.last_day)
	var known_instances:Dictionary={}
	for building in _owner.list_instances(true):known_instances[str(building.id)]=building
	if first<0 or first>final_day or final_day>MAX_DAY or final_day>completed_day or final_day<completed_day-1:return false
	if not _valid_staff(raw.get("staff"),final_day,survival,known_instances) or not raw.get("last_duty") is Dictionary or raw.last_duty.size()>_people.size():return false
	for id in raw.last_duty:
		var x=raw.last_duty[id]
		if not x is Dictionary or x.size()!=4 or not _whole(x.get("day")) or int(x.day)<=first or int(x.day)>final_day:return false
		if not _valid_staff([{"entity_id":id,"name":_people.get(id,""),"role":x.get("role"),"profession":x.get("profession"),"station":x.get("station")}],int(x.day),survival,known_instances):return false
	for r in raw.staff:
		var duty:Dictionary=raw.last_duty.get(r.entity_id,{})
		if int(duty.get("day",-1))!=final_day or duty.get("profession")!=r.profession or duty.get("role")!=r.role or duty.get("station")!=r.station:return false
	if not raw.get("cases") is Dictionary or not raw.get("prevented") is Dictionary or raw.cases.size()+raw.prevented.size()>MAX_CASES:return false
	var expected:Dictionary={}
	var recovery_days:Dictionary={}
	for kind in ["cases","prevented"]:
		for k in raw[kind]:
			var c=raw[kind][k]
			if not c is Dictionary or not _whole(c.get("day")):return false
			var d:=int(c.day)
			if str(k)!=str(d) or d<=first or d>final_day or d%INTERVAL!=0 or not MATERIALS.has(c.get("resource")) or not _valid_staff(c.get("staff"),d,survival,known_instances):return false
			var roll:=_roll(d,"incident")
			if kind=="prevented":
				if c.size()!=3 or raw.cases.has(k) or roll>=BASE_RISK or roll<_risk(c.staff):return false
				continue
			if c.size()!=6 or roll>=_risk(c.staff) or not _whole(c.get("units")) or int(c.units)<1 or int(c.units)>1+_roll(d,"units")%3 or not _whole(c.get("recovered_day")):return false
			var rd:=int(c.recovered_day)
			if rd!=-1:
				if rd<=d or rd>final_day or recovery_days.has(rd) or not _valid_staff(c.get("recovery_staff"),rd,survival,known_instances) or _roll(rd,"recover:"+str(k))>=_recovery(c.recovery_staff):return false
				recovery_days[rd]=true
			elif c.get("recovery_staff")!=[]:return false
			var receipt:=_receipt(d)
			var rec=receipts.get(receipt,{})
			if not rec is Dictionary or rec.get("status")!=("released" if rd>0 else "reserved") or rec.get("hour")!=d*24 or not rec.get("requirements") is Dictionary:return false
			var req:Dictionary=rec.requirements
			if req.size()!=1 or not _whole(req.get(c.resource)) or int(req[c.resource])!=int(c.units):return false
			expected[receipt]=true
	for id in receipts:
		if str(id).begins_with("safety:") and not expected.has(id):return false
	start_day=first;last_day=final_day;_staff=raw.staff.duplicate(true);_last_duty=raw.last_duty.duplicate(true);_cases=raw.cases.duplicate(true);_prevented=raw.prevented.duplicate(true)
	for x in _last_duty.values():x.day=int(x.day)
	for c in _cases.values():c.day=int(c.day);c.units=int(c.units);c.recovered_day=int(c.recovered_day)
	for c in _prevented.values():c.day=int(c.day)
	_rebuild_history_index()
	return true
