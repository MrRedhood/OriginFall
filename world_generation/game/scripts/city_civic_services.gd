extends RefCounted
## A settlement's operational clinics/hospitals deliver abstract supportive
## care, not clinical disease or injury treatment. Each visit consumes finite
## inventory and a voluntary named worker shift. No stock, staff or campus
## means no service. Disease, mortality and essential rations are unchanged.
const Camp=preload("res://game/scripts/settler_camp.gd")
const SCHEMA:=1
# Only saves containing actual advanced dispensary visits need the new
# provenance-preserving history subtype. Legacy care-only saves remain exact.
const DISPENSARY_SCHEMA:=2
const MAX_DAY:=40000000
const MAX_ACTIVE_DAYS:=36500
const MAX_SHIFTS:=8
const MAX_PATIENTS:=48
const MIN_WELLBEING:=95
const CLINIC:="BLD-910003"
const HOSPITAL:="PBL-000039"
const DISPENSARY:="BLD-910009"
const DISPENSARY_RESEARCH:="medicine_intermediate"
const SPECS:={
	CLINIC:{"name":"Starter Clinic","tier":"clinic","research":"research.medicine_novice","seats":4,"relief":2,"inputs":{"plantain_leaf":1}},
	"BLD-000801":{"name":"Herbal Care Shelter","tier":"clinic","research":"research.medicine_novice","seats":4,"relief":2,"inputs":{"plantain_leaf":1}},
	"BLD-000811":{"name":"Herbal Care Clinic","tier":"clinic","research":"research.medicine_novice","seats":4,"relief":2,"inputs":{"plantain_leaf":1}},
	DISPENSARY:{"name":"Alchemical Dispensary","tier":"clinic","research":"research."+DISPENSARY_RESEARCH,"seats":4,"relief":2,"inputs":{"plantain_leaf":1}},
	HOSPITAL:{"name":"General Hospital","tier":"hospital","research":"research.medicine_advanced","seats":6,"relief":3,"inputs":{"plantain_leaf":1,"linen_cloth":1}}
}
var _world
var _stock
var _owner
var last_day:=0
var start_day:=0
var _staff:Array=[]
var _visits:Array=[]
var _history:Dictionary={}
var _clinic_visits:=0
var _hospital_visits:=0

func _init(world,production,construction)->void:
	_world=world;_stock=production;_owner=construction
func synchronized(day:int)->bool:return last_day==day
func _receipt(day:int,dispensary:int=0)->String:
	# Preserve every old tier-only receipt. Distinct new provenance is part
	# of the authoritative physical debit ID, not merely an optional label.
	var id:="civic-care:%s:%d"%[str(_world.world_seed),day]
	return id+(":dispensary:%d"%dispensary if dispensary>0 else "")
func _whole(v,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and float(v)>=lo and float(v)<=hi
func _people(survival)->Dictionary:
	var out:Dictionary={}
	for person in survival.all_residents():out[str(person.entity_id)]=person
	return out
func _willing(id:String)->bool:
	return ("%s:career:%s:care_worker"%[str(_world.world_seed),id]).sha256_text().left(8).hex_to_int()%1000>=250
func _site_seats(definition_id:String)->int:
	var d:Dictionary=_owner.definition(definition_id)
	if d.is_empty():return 0
	return mini(int(SPECS[definition_id].seats),int(d.get("capacity",0)))
func _sites(techs:Array,era:String)->Array:
	var sites:Array=[]
	for row in _owner.list_instances():
		var id:=str(row.definition_id)
		if not SPECS.has(id) or not _owner.is_operational(str(row.id)):continue
		var d:Dictionary=_owner.definition(id);var spec:Dictionary=SPECS[id]
		if d.is_empty() or spec.research not in techs or not _stock.catalog.era_allows(era,Camp.required(d,_owner.ERA_ORDER,true)):continue
		var seats:=_site_seats(id)
		if seats>0:sites.append({"station":str(row.id),"definition_id":id,"tier":spec.tier,"seats":seats})
	sites.sort_custom(func(a,b):return str(a.tier)>str(b.tier) if a.tier!=b.tier else str(a.station)<str(b.station))
	return sites
func _record(visits:Array)->Dictionary:
	var out:Dictionary={"clinic":0,"hospital":0}
	for visit in visits:
		out[SPECS[visit.definition_id].tier]+=1
		if visit.definition_id==DISPENSARY:out["dispensary"]=int(out.get("dispensary",0))+1
	return out
func _requirements(record:Dictionary)->Dictionary:
	var out:Dictionary={}
	# A day's aggregate is keyed by service tier, not by visual blueprint.
	# Multiple real clinic variants never multiply a single visit's supply debit.
	for id in [CLINIC,HOSPITAL]:
		var spec:Dictionary=SPECS[id]
		var count:=int(record.get(spec.tier,0))
		if count<=0:continue
		for input in spec.inputs:out[input]=int(out.get(input,0))+count*int(spec.inputs[input])
	return out
func _count(record:Dictionary)->int:return int(record.get("clinic",0))+int(record.get("hospital",0))
func _event(day:int,started:bool)->Dictionary:
	var count:=_count(_history.get(str(day),{}))
	return {"key":"civic-care:%s:%d"%["started" if started else "paused",day],"day":day,"kind":"event","text":"Supportive care started: %d citizens received staffed clinic or hospital visits."%count if started else "Supportive care paused; no eligible staffed, supplied visits today."}
func report_since(day:int)->Array:
	var out:Array=[]
	var keys:=_history.keys();keys.sort_custom(func(a,b):return int(a)<int(b))
	for key in keys:
		var d:=int(key)
		if d>day and not _history.has(str(d-1)):out.append(_event(d,true))
		if d+1>day and d<last_day and not _history.has(str(d+1)):out.append(_event(d+1,false))
	out.sort_custom(func(a,b):return int(a.day)<int(b.day))
	return out
func benefits()->Dictionary:
	var out:Dictionary={}
	for row in _visits:out[row.entity_id]=int(SPECS[row.definition_id].relief)
	return out
func staff_assignments()->Array:return _staff.duplicate(true)
func expected_reservation_ids()->Dictionary:
	var out:Dictionary={}
	for key in _history:out[_receipt(int(key),int(_history[key].get("dispensary",0)))]=true
	return out
func view()->Dictionary:
	var today:=_record(_visits)
	return {"day":last_day,"visits_today":_visits.size(),"clinic_visits_today":today.clinic,"hospital_visits_today":today.hospital,"total_clinic_visits":_clinic_visits,"total_hospital_visits":_hospital_visits,"staff":_staff.duplicate(true),"visits":_visits.duplicate(true),"supplies_used_today":_requirements(today),"supported_effect":"Abstract wellbeing support; not medical diagnosis or treatment. Essential survival unchanged."}

func advance_day(day:int,survival,techs:Array,era:String,workers_already_used:int=0,careers=null,occupied_ids:Array=[])->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"crew_spent_today":0,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or workers_already_used<0 or survival==null or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending() or not survival.synchronized(day-1):return {"ok":false,"reason":"Supportive care requires the next completed construction/stock boundary and previous citizen registry."}
	var people:=_people(survival)
	var candidates:Array=[]
	for id in people:
		var p:Dictionary=people[id]
		if bool(p.alive) and int(p.joined_day)<day and int(p.get("wellbeing",100))<MIN_WELLBEING:candidates.append(id)
	# Actual need first, stable identity tie-break. No diagnosis is inferred.
	candidates.sort_custom(func(a,b):return int(people[a].wellbeing)<int(people[b].wellbeing) if people[a].wellbeing!=people[b].wellbeing else str(a)<str(b))
	var work:Dictionary=_owner.workforce_snapshot()
	var pool:Array=[]
	for p in survival.workforce_residents():
		var id:=str(p.entity_id)
		if people.has(id) and bool(p.alive) and day-int(p.birth_day)>=18*365 and id not in occupied_ids and id not in pool:pool.append(id)
	pool.sort()
	# Anonymous jobs occupy stable slots; named shifts are excluded above
	# and count once toward free capacity, never as another assigned identity.
	var named_plan:bool=careers!=null and careers.has_workday(day)
	if not named_plan:
		var reserved:=int(work.used)+workers_already_used
		pool=pool.slice(mini(reserved,pool.size()))
		var free:=maxi(0,int(work.available)-workers_already_used)
		for id in occupied_ids:
			if people.has(str(id)) and day-int(people[str(id)].birth_day)>=18*365:free-=1
		pool=pool.slice(0,mini(maxi(0,free),pool.size()))
	var staff:Array=[];var visits:Array=[]
	var needed:Dictionary={}
	if _history.size()<MAX_ACTIVE_DAYS:
		for site in _sites(techs,era):
			if staff.size()>=MAX_SHIFTS or pool.is_empty() or candidates.is_empty():break
			var worker:String=""
			if careers!=null:worker=careers.choose(pool,"care_worker")
			else:
				for id in pool:
					if _willing(id):worker=id;break
			if worker.is_empty() or worker not in pool or not _willing(worker):break
			var spec:Dictionary=SPECS[site.definition_id]
			var seats:int=mini(int(site.seats),candidates.size())
			for input in spec.inputs:
				seats=mini(seats,floori(float(maxi(0,_stock.available(input)-int(needed.get(input,0))))/float(spec.inputs[input])))
			if seats<=0:continue
			pool.erase(worker)
			staff.append({"entity_id":worker,"role":"care_worker","station":site.station,"definition_id":site.definition_id})
			for i in seats:
				var patient:String=candidates.pop_front()
				visits.append({"entity_id":patient,"station":site.station,"definition_id":site.definition_id,"worker_id":worker})
				for input in spec.inputs:needed[input]=int(needed.get(input,0))+int(spec.inputs[input])
	if not needed.is_empty():
		var record:=_record(visits)
		var receipt:=_receipt(day,int(record.get("dispensary",0)))
		if not _stock.reserve_inputs(needed,receipt):return {"ok":false,"reason":"Care supply reservation failed: "+str(_stock.last_error)}
		if not _stock.consume_reservation(receipt):
			_stock.release_reservation(receipt)
			return {"ok":false,"reason":"Care supply consumption failed."}
		_history[str(day)]=record
		_clinic_visits+=int(_history[str(day)].clinic);_hospital_visits+=int(_history[str(day)].hospital)
	_staff=staff;_visits=visits;last_day=day
	var events:Array=[]
	if _history.has(str(day))!=_history.has(str(day-1)):events.append(_event(day,_history.has(str(day))))
	return {"ok":true,"day":day,"crew_spent_today":staff.size(),"events":events}

# New visits have an explicit subset count, so old tier-aggregated
# clinic history cannot be reinterpreted as the new advanced service.
func validate_dispensary_research(purchased:Dictionary)->bool:
	var days:Array=[]
	for key in _history:
		if int(_history[key].get("dispensary",0))>0:days.append(int(key))
	if days.is_empty():return true
	days.sort()
	var purchase:Variant=purchased.get(DISPENSARY_RESEARCH,-1)
	if not _whole(purchase,0,days[0]):return false
	# Historical paid shells may predate Intermediate Medicine. They can
	# open only after the purchased entitlement, never retroactively.
	# Sweep the finite building intervals once, rather than searching every
	# old building for every day of potentially multi-year care history.
	var changes:Dictionary={}
	for row in _owner.list_instances(true):
		if row.definition_id!=DISPENSARY:continue
		var d:Dictionary=_owner.definition(DISPENSARY)
		if d.is_empty() or int(row.stage_index)!=d.stages.size():continue
		var last_stage:Dictionary=_stock.reservation("build:"+str(row.id)+":stage:"+str(d.stages.size()-1))
		if last_stage.get("status")!="consumed":continue
		var first:=maxi(maxi(int(row.created_day)+1,int(purchase)),floori(float(last_stage.hour)/24.0));var seats:=_site_seats(DISPENSARY)
		var end:=int(row.demolition.day)+1 if row.has("demolition") else MAX_DAY+1
		if end<=first or seats<=0:continue
		changes[first]=int(changes.get(first,0))+seats
		changes[end]=int(changes.get(end,0))-seats
	var times:Array=changes.keys();times.sort()
	var cursor:=0;var available:=0
	for day in days:
		while cursor<times.size() and int(times[cursor])<=day:
			available+=int(changes[times[cursor]]);cursor+=1
		if int(_history[str(day)].dispensary)>available:return false
	return true

func snapshot()->Dictionary:
	var modern:bool=_history.values().any(func(record):return int(record.get("dispensary",0))>0)
	return {"schema":DISPENSARY_SCHEMA if modern else SCHEMA,"last_day":last_day,"start_day":start_day,"staff":_staff.duplicate(true),"visits":_visits.duplicate(true),"history":_history.duplicate(true)}

func restore(raw:Variant,completed_day:int,survival,production_data:Dictionary)->bool:
	if not raw is Dictionary or survival==null or not production_data.get("reservations") is Dictionary:return false
	if raw.is_empty():
		for id in production_data.reservations:
			if str(id).begins_with("civic-care:"):return false
		var migrated_day:int=survival.last_day
		if migrated_day<maxi(0,completed_day-1) or migrated_day>completed_day:return false
		last_day=migrated_day;start_day=migrated_day;_history={};_staff=[];_visits=[];_clinic_visits=0;_hospital_visits=0
		return true
	if not _whole(raw.get("schema"),SCHEMA,DISPENSARY_SCHEMA) or not _whole(raw.get("last_day"),maxi(0,completed_day-1),completed_day) or not _whole(raw.get("start_day"),0,int(raw.last_day)):return false
	var final_day:=int(raw.last_day)
	if not (survival.synchronized(final_day) or (final_day>0 and survival.synchronized(final_day-1) and final_day==completed_day)):return false
	if not raw.get("staff") is Array or raw.staff.size()>MAX_SHIFTS or not raw.get("visits") is Array or raw.visits.size()>MAX_PATIENTS or not raw.get("history") is Dictionary or raw.history.size()>MAX_ACTIVE_DAYS:return false
	var people:=_people(survival)
	var history:Dictionary={};var expected:Dictionary={}
	for key in raw.history:
		if not key is String or not key.is_valid_int() or str(int(key))!=key or int(key)<=int(raw.start_day) or int(key)>final_day:return false
		var value:Variant=raw.history[key]
		if not value is Dictionary or not _whole(value.get("clinic"),0,MAX_SHIFTS*4) or not _whole(value.get("hospital"),0,MAX_SHIFTS*6) or _count(value)<=0 or _count(value)>MAX_PATIENTS:return false
		var has_dispensary:bool=value.has("dispensary")
		if value.size()!=(3 if has_dispensary else 2) or (has_dispensary and (raw.schema!=DISPENSARY_SCHEMA or not _whole(value.dispensary,1,int(value.clinic)))):return false
		var receipt:=_receipt(int(key),int(value.get("dispensary",0)));var real:Variant=production_data.reservations.get(receipt)
		if not real is Dictionary or real.get("status")!="consumed" or not _whole(real.get("hour"),int(key)*24,int(key)*24) or real.get("requirements")!=_requirements(value):return false
		expected[receipt]=true;history[key]={"clinic":int(value.clinic),"hospital":int(value.hospital)}
		if has_dispensary:history[key]["dispensary"]=int(value.dispensary)
	if raw.schema==DISPENSARY_SCHEMA and not history.values().any(func(record):return int(record.get("dispensary",0))>0):return false
	for id in production_data.reservations:
		if str(id).begins_with("civic-care:") and not expected.has(id):return false
	var known:Dictionary={}
	for row in _owner.list_instances(true):known[str(row.id)]=str(row.definition_id)
	var station_workers:Dictionary={}
	var workers:Dictionary={}
	var patients:Dictionary={}
	for row in raw.staff:
		if not row is Dictionary or row.size()!=4 or not row.get("entity_id") is String or not people.has(row.entity_id) or workers.has(row.entity_id) or row.get("role")!="care_worker" or not row.get("station") is String or not SPECS.has(row.get("definition_id","")) or known.get(row.station)!=row.definition_id or station_workers.has(row.station):return false
		if row.definition_id==DISPENSARY:
			var facility:Dictionary=_owner.get_instance(row.station)
			var d:Dictionary=_owner.definition(DISPENSARY)
			if raw.schema!=DISPENSARY_SCHEMA or d.is_empty() or int(facility.stage_index)!=d.stages.size() or int(facility.created_day)>=final_day:return false
		var p:Dictionary=people[row.entity_id]
		if not _willing(str(row.entity_id)) or final_day-int(p.birth_day)<18*365 or int(p.joined_day)>=final_day or (not bool(p.alive) and int(p.death_day)<final_day):return false
		workers[row.entity_id]=1;station_workers[row.station]={"id":row.entity_id,"def":row.definition_id,"count":0}
	for visit in raw.visits:
		if not visit is Dictionary or visit.size()!=4 or not visit.get("entity_id") is String or not people.has(visit.entity_id) or patients.has(visit.entity_id) or not station_workers.has(visit.get("station","")):return false
		var p:Dictionary=people[visit.entity_id];var station:Dictionary=station_workers[visit.station]
		if int(p.joined_day)>=final_day or (not bool(p.alive) and int(p.death_day)<final_day) or visit.get("worker_id")!=station.id or visit.get("definition_id")!=station.def:return false
		station.count+=1
		if int(station.count)>_site_seats(station.def):return false
		patients[visit.entity_id]=true
	for station in station_workers.values():
		if int(station.count)==0:return false
	var today:Dictionary=_record(raw.visits)
	if today!=history.get(str(final_day),{"clinic":0,"hospital":0}):return false
	_history=history;_staff=raw.staff.duplicate(true);_visits=raw.visits.duplicate(true);start_day=int(raw.start_day);last_day=final_day
	_clinic_visits=0;_hospital_visits=0
	for value in history.values():
		_clinic_visits+=int(value.clinic);_hospital_visits+=int(value.hospital)
	return true
