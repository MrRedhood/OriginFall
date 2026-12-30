extends RefCounted
## Abstract voluntary wash/comfort services using finite owned stocks and
## actual named staff. Completed washing mitigates abstract game exposure;
## no real-world diagnosis, medical treatment or potability claim.
const Facilities=preload("res://game/scripts/city_hygiene_catalog.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const SCHEMA:=1
const MAX_DAY:=40000000
const MAX_VISITS:=48
const MAX_STAFF:=8
const MAX_HISTORY:=36500
const REACH_M:=160.0
var _world
var _stock
var _owner
var _camp
var last_day:=0
var start_day:=0
var _history:Dictionary={}
var _staff:Array=[]
var _visits:Array=[]

func _init(world,production,construction,camp)->void:
	_world=world;_stock=production;_owner=construction;_camp=camp
func synchronized(day:int)->bool:return last_day==day
func _receipt(day:int)->String:return "hygiene-care:%s:%d"%[str(_world.world_seed),day]
func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and v>=lo and v<=hi
func _roll(day:int,id:String,station:String)->int:return ("%s:comfort:%d:%s:%s"%[str(_world.world_seed),day,id,station]).sha256_text().left(8).hex_to_int()%1000
func _staff_willing(id:String)->bool:return ("%s:career:%s:care_worker"%[str(_world.world_seed),id]).sha256_text().left(8).hex_to_int()%1000>=250
func _reachable(b:Dictionary)->bool:
	if _camp==null or _camp.point.size()!=2 or b.is_empty():return false
	var dist:float=_world.distance_m(float(_camp.point[0]),float(_camp.point[1]),float(b.lat),float(b.lon))
	return is_finite(dist) and dist<=REACH_M
func _owned_water()->int:
	var count:=0
	for id in Survival.WATER_IDS:
		if _stock.catalog.has_resource(id):count+=_stock.available(id)
	return count
func _sites(techs:Array,era:String)->Array:
	var result:Array=[]
	for b in _owner.list_instances():
		var id:=str(b.definition_id)
		if not Facilities.is_service(id) or not _owner.is_operational(str(b.id)) or not _reachable(b):continue
		var d:Dictionary=_owner.definition(id)
		if "research."+Facilities.gate(id) not in techs or not _stock.catalog.era_allows(era,str(d.era)):continue
		result.append({"station":str(b.id),"definition_id":id,"capacity":int(d.capacity)})
	result.sort_custom(func(a,b):return str(a.station)<str(b.station))
	return result
func _record(visits:Array)->Dictionary:
	var out:Dictionary={"wash":0,"herbal":0}
	for v in visits:out[Facilities.kind(v.definition_id)]+=1
	return out
func _requirements(record:Dictionary)->Dictionary:
	var out:Dictionary={}
	var wash:=int(record.get("wash",0));var herbs:=int(record.get("herbal",0))
	if wash>0:out["rainwater"]=wash*2
	if herbs>0:out["herbal_poultice"]=herbs
	return out
func staff_assignments()->Array:return _staff.duplicate(true)
func benefits()->Dictionary:
	var out:Dictionary={}
	for r in _visits:out[r.entity_id]=Facilities.relief(r.definition_id)
	return out
# Only actual completed water-funded wash visits mitigate exposure. Herbal
# comfort visits are not classified as sanitation or disease treatment.
func washed_ids()->Array:
	var out:Array=[]
	for visit in _visits:
		if Facilities.kind(visit.definition_id)=="wash":out.append(str(visit.entity_id))
	return out

func expected_reservation_ids()->Dictionary:
	var out:Dictionary={}
	for day in _history:out[_receipt(int(day))]=true
	return out
func view()->Dictionary:
	return {"day":last_day,"visits":_visits.duplicate(true),"staff":_staff.duplicate(true),"today":_record(_visits),"supplies_used_today":_requirements(_record(_visits)),"scope":"Abstract wash/comfort, nonpotable rainwater and owned supply items; essential rations protected. Completed wash visits mitigate abstract in-game exposure; no diagnosis, cure, or drinking-water treatment."}
func report_since(day:int)->Array:
	if last_day<=day or _visits.is_empty():return []
	var counts:=_record(_visits);var names:Array[String]=[]
	for v in _visits.slice(0,3):names.append(str(v.name).left(40))
	var more:=" and %d others"%(_visits.size()-names.size()) if _visits.size()>names.size() else ""
	return [{"key":"hygiene-care:%d"%last_day,"day":last_day,"kind":"event","text":"Comfort services: %d wash, %d herbal supply visits. %s%s."%[counts.wash,counts.herbal,", ".join(names),more]}]

func advance_day(day:int,survival,techs:Array,era:String,occupied_ids:Array=[],care_patients:Array=[],careers=null)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or not survival.synchronized(day-1) or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending():return {"ok":false,"reason":"Comfort services require completed local day and preceding citizen registry."}
	var people:Dictionary={};var candidates:Array=[]
	for p in survival.all_residents():
		people[str(p.entity_id)]=p
		if p.alive and int(p.joined_day)<day and day-int(p.birth_day)>=5*365 and int(p.wellbeing)<95 and p.entity_id not in occupied_ids and p.entity_id not in care_patients:candidates.append(p.entity_id)
	candidates.sort_custom(func(a,b):return int(people[a].wellbeing)<int(people[b].wellbeing) if people[a].wellbeing!=people[b].wellbeing else str(a)<str(b))
	var pool:Array=[]
	for p in survival.workforce_residents():
		if p.entity_id not in occupied_ids and p.entity_id not in care_patients and _staff_willing(str(p.entity_id)):pool.append(str(p.entity_id))
	pool.sort()
	if careers==null or not careers.has_workday(day):pool=pool.slice(mini(int(_owner.workforce_snapshot().used),pool.size()))
	var visits:Array=[];var staff:Array=[];var needed:Dictionary={}
	var limit:=maxi(0,MAX_VISITS-care_patients.size());var water_reserve:int=survival.living_count()
	var reserve_available:=maxi(0,_owned_water()-water_reserve)
	if _history.size()<MAX_HISTORY:
		for site in _sites(techs,era):
			if pool.is_empty() or candidates.is_empty() or staff.size()>=MAX_STAFF or limit==0:break
			var worker:String=careers.choose(pool,"care_worker") if careers!=null else str(pool[0])
			if worker.is_empty() or worker not in pool or not _staff_willing(worker):break
			var type:=str(site.definition_id);var inputs:=Facilities.inputs(type);var seats:=mini(int(site.capacity),limit)
			for resource in inputs:
				seats=mini(seats,floori(float(maxi(0,_stock.available(resource)-int(needed.get(resource,0))))/float(inputs[resource])))
			if type==Facilities.BATH:seats=mini(seats,floori(float(maxi(0,reserve_available-int(needed.get("rainwater",0))))/2.0))
			if seats<=0:continue
			var served:Array=[]
			for candidate in candidates:
				if served.size()>=seats:break
				if candidate==worker or _roll(day,str(candidate),site.station)<250:continue
				served.append(candidate)
			if served.is_empty():continue
			pool.erase(worker);candidates.erase(worker)
			staff.append({"entity_id":worker,"role":"care_worker","station":str(site.station),"definition_id":type})
			for candidate in served:
				candidates.erase(candidate);pool.erase(candidate);limit-=1
				visits.append({"entity_id":str(candidate),"name":str(people[candidate].display_name),"station":str(site.station),"definition_id":type,"worker_id":worker})
				for resource in inputs:needed[resource]=int(needed.get(resource,0))+int(inputs[resource])
	if not needed.is_empty():
		if not _stock.reserve_inputs(needed,_receipt(day)):return {"ok":false,"reason":"Actual comfort supply reservation failed"}
		if not _stock.consume_reservation(_receipt(day)):_stock.release_reservation(_receipt(day));return {"ok":false,"reason":"Actual comfort supply consumption failed"}
		_history[str(day)]=_record(visits)
	last_day=day;_visits=visits;_staff=staff
	return {"ok":true,"day":day,"events":report_since(day-1)}

func validate_research(purchased:Dictionary)->bool:
	# Historical receipts are allowed only after the actual paid research and
	# a real authored completed facility of that category existed. No care
	# history is inferred simply from owning a research point or blueprint.
	var earliest:Dictionary={}
	for b in _owner.list_instances(true):
		var id:=str(b.definition_id)
		if not Facilities.is_service(id):continue
		var d:Dictionary=_owner.definition(id)
		if int(b.stage_index)!=d.stages.size():continue
		var lane:=Facilities.kind(id);var first:=int(b.created_day)+1
		earliest[lane]=mini(int(earliest.get(lane,MAX_DAY+1)),first)
	for key in _history:
		var day:=int(key)
		for lane in ["wash","herbal"]:
			if int(_history[key].get(lane,0))<=0:continue
			var gate:=Facilities.gate(Facilities.BATH if lane=="wash" else Facilities.CENTER)
			if not purchased.has(gate) or not _whole(purchased[gate],0,day) or not earliest.has(lane) or int(earliest[lane])>day:return false
	return true

func snapshot()->Dictionary:return {"schema":SCHEMA,"last_day":last_day,"start_day":start_day,"history":_history.duplicate(true),"staff":_staff.duplicate(true),"visits":_visits.duplicate(true)}

func restore(raw:Variant,completed_day:int,survival,production_data:Dictionary)->bool:
	if survival==null or not production_data.get("reservations") is Dictionary:return false
	if raw==null or (raw is Dictionary and raw.is_empty()):
		for id in production_data.reservations:
			if str(id).begins_with("hygiene-care:"):return false
		last_day=survival.last_day;start_day=last_day;_history={};_staff=[];_visits=[];return last_day>=maxi(0,completed_day-1) and last_day<=completed_day
	if not raw is Dictionary or raw.get("schema")!=SCHEMA or not _whole(raw.get("last_day"),maxi(0,completed_day-1),completed_day) or not _whole(raw.get("start_day"),0,int(raw.last_day)):return false
	var day:=int(raw.last_day)
	if not (survival.synchronized(day) or (day>0 and day==completed_day and survival.synchronized(day-1))):return false
	if not raw.get("history") is Dictionary or raw.history.size()>MAX_HISTORY or not raw.get("staff") is Array or raw.staff.size()>MAX_STAFF or not raw.get("visits") is Array or raw.visits.size()>MAX_VISITS:return false
	var history:Dictionary={};var expected:Dictionary={}
	for key in raw.history:
		var r=raw.history[key]
		if not key is String or not key.is_valid_int() or str(int(key))!=key or int(key)<=int(raw.start_day) or int(key)>day or not r is Dictionary or r.size()!=2 or not _whole(r.get("wash"),0,MAX_VISITS) or not _whole(r.get("herbal"),0,MAX_VISITS) or int(r.wash)+int(r.herbal)<1 or int(r.wash)+int(r.herbal)>MAX_VISITS:return false
		var receipt:=_receipt(int(key));var held:Dictionary=_stock.reservation(receipt)
		if held.get("status")!="consumed" or int(held.get("hour",-1))!=int(key)*24 or held.get("requirements")!=_requirements(r):return false
		expected[receipt]=true;history[key]={"wash":int(r.wash),"herbal":int(r.herbal)}
	for id in production_data.reservations:
		if str(id).begins_with("hygiene-care:") and not expected.has(id):return false
	var people:Dictionary={}
	for p in survival.all_residents():people[str(p.entity_id)]=p
	var workers:Dictionary={};var sites:Dictionary={}
	for r in raw.staff:
		if not r is Dictionary or r.size()!=4 or r.get("role")!="care_worker" or not r.get("entity_id") is String or not r.get("station") is String or not r.get("definition_id") is String or workers.has(r.entity_id) or sites.has(r.station) or not people.has(r.entity_id) or not Facilities.is_service(r.definition_id) or not _staff_willing(r.entity_id):return false
		var p:Dictionary=people[r.entity_id];var b:Dictionary=_owner.get_instance(r.station)
		if int(p.joined_day)>=day or day-int(p.birth_day)<18*365 or (int(p.death_day)>=0 and int(p.death_day)<day):return false
		if b.is_empty() or b.definition_id!=r.definition_id or int(b.created_day)>=day or int(b.stage_index)!=_owner.definition(r.definition_id).stages.size() or not _reachable(b):return false
		workers[r.entity_id]=r;sites[r.station]=0
	var seen:Dictionary={}
	for r in raw.visits:
		if not r is Dictionary or r.size()!=5 or not r.get("entity_id") is String or not r.get("name") is String or not r.get("station") is String or not r.get("definition_id") is String or not r.get("worker_id") is String or seen.has(r.entity_id) or workers.has(r.entity_id) or not people.has(r.entity_id) or not workers.has(r.worker_id):return false
		var worker:Dictionary=workers[r.worker_id];var p:Dictionary=people[r.entity_id]
		if worker.station!=r.station or worker.definition_id!=r.definition_id or str(p.display_name)!=r.name or day-int(p.birth_day)<5*365 or int(p.joined_day)>=day or (int(p.death_day)>=0 and int(p.death_day)<day) or _roll(day,r.entity_id,r.station)<250:return false
		seen[r.entity_id]=true;sites[r.station]=int(sites[r.station])+1
		if int(sites[r.station])>int(_owner.definition(r.definition_id).capacity):return false
	for station in sites:
		if sites[station]==0:return false
	var totals:=_record(raw.visits)
	if totals!=history.get(str(day),{"wash":0,"herbal":0}):return false
	last_day=day;start_day=int(raw.start_day);_history=history;_staff=raw.staff.duplicate(true);_visits=raw.visits.duplicate(true);return true
