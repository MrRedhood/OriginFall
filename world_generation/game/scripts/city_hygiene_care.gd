extends RefCounted
## Abstract voluntary wash/comfort services using finite owned stocks and
## actual named staff. Completed washing mitigates abstract game exposure;
## No real-world diagnosis, medical treatment or potability claim. The
## original village latrine closes permanently at its finite game fill cap.
const Facilities=preload("res://game/scripts/city_hygiene_catalog.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const SCHEMA:=1
const LATRINE_SCHEMA:=2
const PREVENTIVE_SCHEMA:=3
const WASH_SITE_SCHEMA:=4
const PREVENTIVE_SITE_SCHEMA:=5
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
# Derived from typed, receipt-backed daily history; never serialized as a
# second independently mutable fill ledger. Repairs do not reset it.
var _pit_used:Dictionary={}
var _staff:Array=[]
var _visits:Array=[]
var _preventive_priority:=false
# Connected wastewater requires immutable paid per-bathhouse history.
# The switch is derived from the live route and is not a second saved owner.
var _witness_washes:=false
var _has_wash_witness:=false
var _has_preventive_witness:=false
func witness_washes(enabled:bool)->void:_witness_washes=enabled

func _init(world,production,construction,camp)->void:
	_world=world;_stock=production;_owner=construction;_camp=camp
func synchronized(day:int)->bool:return last_day==day
func set_preventive_priority(enabled:bool,day:int)->bool:
	if day!=last_day or _owner.current_day()!=day or _owner.pending_work() or _stock.is_tick_pending() or _stock.clock!=day*24:return false
	_preventive_priority=enabled;return true

# Read-only potential queue, not a promise of tomorrow's workers or service.
func preventive_view(survival,techs:Array,era:String)->Dictionary:
	if survival==null or not survival.synchronized(last_day):return {}
	var result:Dictionary=survival.sanitation_queue(last_day)
	var wash_sites:=0;var seats:=0
	for site in _sites(techs,era):
		if site.definition_id not in [Facilities.BATH,Facilities.LATRINE]+Facilities.Preventive.IDS:continue
		wash_sites+=1;seats+=int(site.capacity)
	result.merge({"enabled":_preventive_priority,"paid_wash_today":washed_ids().size(),"wash_sites":wash_sites,"wash_seats":mini(MAX_VISITS,seats),"rainwater_stock":_stock.available("rainwater"),"wash_water_budget":mini(_stock.available("rainwater"),maxi(0,_owned_water()-survival.living_count()))})
	return result

func _receipt(day:int,record:Dictionary={})->String:
	var base:="hygiene-care:%s:%d"%[str(_world.world_seed),day]
	for lane in ["latrine","wash","preventive"]:
		var field:String=lane+"_sites"
		if not record.has(field):continue
		var ids:Array=record[field].keys();ids.sort();var rows:PackedStringArray=[]
		for id in ids:rows.append(str(id)+"="+str(int(record[field][id])))
		base+=":"+str(lane)+":"+("|".join(rows)).sha256_text()
	return base
func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and v>=lo and v<=hi
func _roll(day:int,id:String,station:String)->int:return ("%s:comfort:%d:%s:%s"%[str(_world.world_seed),day,id,station]).sha256_text().left(8).hex_to_int()%1000
func _staff_willing(id:String)->bool:return ("%s:career:%s:care_worker"%[str(_world.world_seed),id]).sha256_text().left(8).hex_to_int()%1000>=250
# A server may be removed after the completed day; that day's genuine
# named visits and paid site witness still belong to its historical record.
func _existed_for_wash(b:Dictionary,day:int)->bool:
	if b.has("demolition") and int(b.demolition.day)<day:return false
	var definition:Dictionary=_owner.definition(Facilities.BATH)
	if definition.is_empty() or not b.get("id") is String:return false
	var completion:Dictionary=_stock.reservation("build:"+str(b.id)+":stage:"+str(definition.stages.size()-1))
	return completion.get("status")=="consumed" and int(completion.get("hour",-1))>=0 and int(completion.hour)<=day*24

func _existed_for_preventive(b:Dictionary,day:int)->bool:
	if b.has("demolition") and int(b.demolition.day)<day:return false
	var definition:Dictionary=_owner.definition(str(b.get("definition_id","")))
	if not Facilities.Preventive.matches(definition) or not b.get("id") is String or int(b.created_day)>=day or int(b.stage_index)!=definition.stages.size():return false
	var completion:Dictionary=_stock.reservation("build:"+str(b.id)+":stage:"+str(definition.stages.size()-1))
	return completion.get("status")=="consumed" and int(completion.get("hour",-1))>=0 and int(completion.hour)<=day*24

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
		if id in Facilities.Preventive.IDS and (not _owner.tile_placement_enabled() or not Facilities.Preventive.matches(d)):continue
		var capacity:=Facilities.visit_capacity(id,d)
		if id==Facilities.LATRINE:
			if not _owner.tile_placement_enabled() or not Facilities.latrine_site_error(_world,_owner,float(b.lat),float(b.lon),_owner.current_day()).is_empty():continue
			capacity=mini(capacity,Facilities.LATRINE_CAPACITY-int(_pit_used.get(b.id,0)))
		if capacity>0:result.append({"station":str(b.id),"definition_id":id,"capacity":capacity})
	result.sort_custom(func(a,b):return str(a.station)<str(b.station))
	return result
func _record(visits:Array,witness:bool=false)->Dictionary:
	var out:Dictionary={"wash":0,"herbal":0}
	for v in visits:
		var lane:=Facilities.kind(v.definition_id)
		if lane in ["latrine","preventive"]:
			var field:String=lane+"_sites"
			if not out.has(lane):out[lane]=0;out[field]={}
			out[lane]+=1;out[field][v.station]=int(out[field].get(v.station,0))+1
		else:
			out[lane]+=1
			if lane=="wash" and witness:
				if not out.has("wash_sites"):out["wash_sites"]={}
				out.wash_sites[v.station]=int(out.wash_sites.get(v.station,0))+1
	return out
func _requirements(record:Dictionary)->Dictionary:
	var out:Dictionary={}
	var wash:=int(record.get("wash",0));var herbs:=int(record.get("herbal",0))
	var pit:=int(record.get("latrine",0))
	var preventive:=int(record.get("preventive",0))
	if wash>0 or pit>0 or preventive>0:out["rainwater"]=wash*2+pit+preventive*2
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
		if Facilities.kind(visit.definition_id) in ["wash","latrine","preventive"]:out.append(str(visit.entity_id))
	return out

func expected_reservation_ids()->Dictionary:
	var out:Dictionary={}
	for day in _history:out[_receipt(int(day),_history[day])]=true
	return out
func latrine_view(id:String,day:int)->Dictionary:
	var b:Dictionary=_owner.get_instance(id)
	if b.is_empty() or b.definition_id!=Facilities.LATRINE:return {}
	var used:=int(_pit_used.get(id,0));var closed:=used>=Facilities.LATRINE_CAPACITY
	var reason:="Pit full; permanently closed, no waste handling yet" if closed else ("Structure unfinished or inactive" if not _owner.is_operational(id) else Facilities.latrine_site_error(_world,_owner,float(b.lat),float(b.lon),day))
	return {"station":id,"used":used,"remaining":Facilities.LATRINE_CAPACITY-used,"capacity":Facilities.LATRINE_CAPACITY,"closed":closed,"available":reason.is_empty(),"reason":reason}

func view()->Dictionary:
	return {"day":last_day,"visits":_visits.duplicate(true),"staff":_staff.duplicate(true),"today":_record(_visits,_history.get(str(last_day),{}).has("wash_sites")),"supplies_used_today":_requirements(_record(_visits)),"scope":"Abstract wash/comfort, nonpotable rainwater and owned supply items; essential rations protected. Completed wash and latrine handwashing visits mitigate abstract in-game exposure; no diagnosis, cure, sewage or drinking-water treatment."}
func report_since(day:int)->Array:
	if last_day<=day or _visits.is_empty():return []
	var counts:=_record(_visits);var names:Array[String]=[]
	for v in _visits.slice(0,3):names.append(str(v.name).left(40))
	var more:=" and %d others"%(_visits.size()-names.size()) if _visits.size()>names.size() else ""
	var message:="Comfort services: %d wash, %d herbal supply visits. %s%s."%[counts.wash,counts.herbal,", ".join(names),more]
	if counts.has("latrine"):
		var closed:=0
		for id in counts.latrine_sites:
			if int(_pit_used.get(id,0))>=Facilities.LATRINE_CAPACITY:closed+=1
		message="Comfort services: %d wash, %d herbal, %d latrine visits; %d pits newly full/closed. %s%s."%[counts.wash,counts.herbal,counts.latrine,closed,", ".join(names),more]
	if counts.has("preventive"):message+=" %d targeted preventive washes."%int(counts.preventive)
	return [{"key":"hygiene-care:%d"%last_day,"day":last_day,"kind":"event","text":message.left(240)}]

func advance_day(day:int,survival,techs:Array,era:String,occupied_ids:Array=[],care_patients:Array=[],careers=null)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or not survival.synchronized(day-1) or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending():return {"ok":false,"reason":"Comfort services require completed local day and preceding citizen registry."}
	var sites:=_sites(techs,era)
	var has_preventive:bool=sites.any(func(site):return site.definition_id in Facilities.Preventive.IDS)
	var people:Dictionary={};var candidates:Array=[];var risks:Dictionary={}
	for p in survival.all_residents():
		var id:=str(p.entity_id);people[id]=p
		if not p.alive or int(p.joined_day)>=day or day-int(p.birth_day)<5*365 or id in occupied_ids or id in care_patients:continue
		var need:Dictionary=survival.sanitation_need(id) if _preventive_priority or has_preventive else {}
		var exposed:int=int(need.get("exposure",0));var ill:int=int(need.get("illness_days",0))
		if (_preventive_priority or has_preventive) and (exposed>0 or ill>0):risks[id]={"exposure":exposed,"illness_days":ill}
		if int(p.wellbeing)<95 or risks.has(id):candidates.append(id)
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
		if _preventive_priority or has_preventive:
			sites.sort_custom(func(a,b):
				var ap:bool=a.definition_id in Facilities.Preventive.IDS
				var bp:bool=b.definition_id in Facilities.Preventive.IDS
				if ap!=bp:return ap
				var aw:bool=a.definition_id in [Facilities.BATH,Facilities.LATRINE]
				var bw:bool=b.definition_id in [Facilities.BATH,Facilities.LATRINE]
				return aw if aw!=bw else str(a.station)<str(b.station))
		for site in sites:
			if pool.is_empty() or candidates.is_empty() or staff.size()>=MAX_STAFF or limit==0:break
			var worker:String=careers.choose(pool,"care_worker") if careers!=null else str(pool[0])
			if worker.is_empty() or worker not in pool or not _staff_willing(worker):break
			var type:=str(site.definition_id);var inputs:=Facilities.inputs(type);var seats:=mini(int(site.capacity),limit)
			for resource in inputs:
				seats=mini(seats,floori(float(maxi(0,_stock.available(resource)-int(needed.get(resource,0))))/float(inputs[resource])))
			if type in [Facilities.BATH,Facilities.LATRINE]+Facilities.Preventive.IDS:seats=mini(seats,floori(float(maxi(0,reserve_available-int(needed.get("rainwater",0))))/float(inputs["rainwater"])))
			if seats<=0:continue
			var served:Array=[]
			var ordered:=candidates
			if type in Facilities.Preventive.IDS or _preventive_priority:
				var wash:bool=type in [Facilities.BATH,Facilities.LATRINE]+Facilities.Preventive.IDS
				if wash:
					ordered=candidates.filter(func(id):return risks.has(id)) if type in Facilities.Preventive.IDS else candidates.duplicate()
					ordered.sort_custom(func(a,b):
						var ar:Dictionary=risks.get(a,{});var br:Dictionary=risks.get(b,{})
						var ae:int=int(ar.get("exposure",0));var be:int=int(br.get("exposure",0))
						var ai:int=int(ar.get("illness_days",0));var bi:int=int(br.get("illness_days",0))
						if ae!=be:return ae>be
						if ai!=bi:return ai>bi
						return int(people[a].wellbeing)<int(people[b].wellbeing) if people[a].wellbeing!=people[b].wellbeing else str(a)<str(b))
				else:
					# A high-wellbeing exposure-only candidate never spends
					# a herbal kit; those are supportive visits, not washing.
					ordered=candidates.filter(func(id):return int(people[id].wellbeing)<95)
			elif has_preventive:
				ordered=candidates.filter(func(id):return int(people[id].wellbeing)<95)
			for candidate in ordered:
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
		var record:=_record(visits,_witness_washes);var receipt:=_receipt(day,record)
		if not _stock.reserve_inputs(needed,receipt):return {"ok":false,"reason":"Actual comfort supply reservation failed"}
		if not _stock.consume_reservation(receipt):_stock.release_reservation(receipt);return {"ok":false,"reason":"Actual comfort supply consumption failed"}
		_history[str(day)]=record
		if record.has("wash_sites"):_has_wash_witness=true
		if record.has("preventive_sites"):_has_preventive_witness=true
		for id in record.get("latrine_sites",{}):_pit_used[id]=int(_pit_used.get(id,0))+int(record.latrine_sites[id])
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
		for station in _history[key].get("preventive_sites",{}):
			var b:Dictionary=_owner.get_instance(station)
			var gate:=Facilities.gate(str(b.get("definition_id","")))
			if gate.is_empty() or not purchased.has(gate) or not _whole(purchased[gate],0,day) or not _existed_for_preventive(b,day):return false
		for lane in ["wash","herbal","latrine"]:
			if int(_history[key].get(lane,0))<=0:continue
			var gate:=Facilities.gate(Facilities.LATRINE if lane=="latrine" else (Facilities.BATH if lane=="wash" else Facilities.CENTER))
			if not purchased.has(gate) or not _whole(purchased[gate],0,day) or not earliest.has(lane) or int(earliest[lane])>day:return false
	return true

func snapshot()->Dictionary:
	var result:Dictionary={"schema":SCHEMA if _pit_used.is_empty() else LATRINE_SCHEMA,"last_day":last_day,"start_day":start_day,"history":_history.duplicate(true),"staff":_staff.duplicate(true),"visits":_visits.duplicate(true)}
	if _preventive_priority:result.schema=PREVENTIVE_SCHEMA;result["preventive_priority"]=true
	if _has_wash_witness:result.schema=WASH_SITE_SCHEMA
	if _has_preventive_witness:result.schema=PREVENTIVE_SITE_SCHEMA
	return result

func restore(raw:Variant,completed_day:int,survival,production_data:Dictionary)->bool:
	if survival==null or not production_data.get("reservations") is Dictionary:return false
	if raw==null or (raw is Dictionary and raw.is_empty()):
		for id in production_data.reservations:
			if str(id).begins_with("hygiene-care:"):return false
		last_day=survival.last_day;start_day=last_day;_history={};_pit_used={};_staff=[];_visits=[];_preventive_priority=false;_has_wash_witness=false;_has_preventive_witness=false;_witness_washes=false;return last_day>=maxi(0,completed_day-1) and last_day<=completed_day
	if not raw is Dictionary or not _whole(raw.get("schema"),SCHEMA,PREVENTIVE_SITE_SCHEMA) or not _whole(raw.get("last_day"),maxi(0,completed_day-1),completed_day) or not _whole(raw.get("start_day"),0,int(raw.last_day)):return false
	var priority:bool=raw.has("preventive_priority")
	if priority and (int(raw.schema)<PREVENTIVE_SCHEMA or raw.size()!=7 or not raw.get("preventive_priority") is bool or not raw.preventive_priority):return false
	if not priority and int(raw.schema)==PREVENTIVE_SCHEMA:return false
	if int(raw.schema)>=WASH_SITE_SCHEMA and raw.size()!=(7 if priority else 6):return false
	var day:=int(raw.last_day)
	if not (survival.synchronized(day) or (day>0 and day==completed_day and survival.synchronized(day-1))):return false
	if not raw.get("history") is Dictionary or raw.history.size()>MAX_HISTORY or not raw.get("staff") is Array or raw.staff.size()>MAX_STAFF or not raw.get("visits") is Array or raw.visits.size()>MAX_VISITS:return false
	var history:Dictionary={};var expected:Dictionary={};var fills:Dictionary={};var has_wash_witness:=false;var has_preventive_witness:=false
	for key in raw.history:
		var r=raw.history[key]
		if not key is String or not key.is_valid_int() or str(int(key))!=key or int(key)<=int(raw.start_day) or int(key)>day or not r is Dictionary or not _whole(r.get("wash"),0,MAX_VISITS) or not _whole(r.get("herbal"),0,MAX_VISITS):return false
		var daily:={"wash":int(r.wash),"herbal":int(r.herbal)}
		if r.has("latrine"):
			if int(raw.schema)<LATRINE_SCHEMA or not _owner.tile_placement_enabled() or not _whole(r.get("latrine"),1,MAX_VISITS) or not r.get("latrine_sites") is Dictionary or r.latrine_sites.is_empty() or r.latrine_sites.size()>MAX_STAFF:return false
			var counted:=0;var per_site:Dictionary={}
			for id in r.latrine_sites:
				if not id is String or not _whole(r.latrine_sites[id],1,Facilities.LATRINE_DAILY):return false
				var instance:Dictionary=_owner.get_instance(id);var units:=int(r.latrine_sites[id])
				if instance.is_empty() or instance.definition_id!=Facilities.LATRINE or int(instance.created_day)>=int(key) or int(instance.stage_index)!=_owner.definition(Facilities.LATRINE).stages.size() or not _reachable(instance):return false
				if not Facilities.latrine_ground_error(_world,float(instance.lat),float(instance.lon),int(key)).is_empty():return false
				fills[id]=int(fills.get(id,0))+units
				if int(fills[id])>Facilities.LATRINE_CAPACITY:return false
				counted+=units;per_site[id]=units
			if counted!=int(r.latrine):return false
			daily["latrine"]=counted;daily["latrine_sites"]=per_site
		if r.has("wash_sites"):
			if int(raw.schema)<WASH_SITE_SCHEMA or not r.wash_sites is Dictionary or r.wash_sites.is_empty() or r.wash_sites.size()>MAX_STAFF:return false
			var counted:=0;var per_site:Dictionary={}
			for id in r.wash_sites:
				if not id is String:return false
				var instance:Dictionary=_owner.get_instance(id)
				if instance.is_empty() or instance.definition_id!=Facilities.BATH or int(instance.created_day)>=int(key) or int(instance.stage_index)!=_owner.definition(Facilities.BATH).stages.size() or not _reachable(instance) or not _existed_for_wash(instance,int(key)):return false
				if not _whole(r.wash_sites[id],1,Facilities.visit_capacity(Facilities.BATH,_owner.definition(Facilities.BATH))):return false
				var units:=int(r.wash_sites[id]);counted+=units;per_site[id]=units
			if counted!=int(r.wash):return false
			daily["wash_sites"]=per_site;has_wash_witness=true
		if r.has("preventive"):
			if int(raw.schema)!=PREVENTIVE_SITE_SCHEMA or not _owner.tile_placement_enabled() or not _whole(r.preventive,1,MAX_VISITS) or not r.get("preventive_sites") is Dictionary or r.preventive_sites.is_empty() or r.preventive_sites.size()>MAX_STAFF:return false
			var counted:=0;var per_site:Dictionary={}
			for id in r.preventive_sites:
				if not id is String:return false
				var instance:Dictionary=_owner.get_instance(id)
				var type:=str(instance.get("definition_id",""))
				if type not in Facilities.Preventive.IDS or not _reachable(instance) or not _existed_for_preventive(instance,int(key)):return false
				if not _whole(r.preventive_sites[id],1,Facilities.visit_capacity(type,_owner.definition(type))):return false
				var units:=int(r.preventive_sites[id]);counted+=units;per_site[id]=units
			if counted!=int(r.preventive):return false
			daily["preventive"]=counted;daily["preventive_sites"]=per_site;has_preventive_witness=true
		if r.size()!=daily.size():return false
		var total:=int(daily.wash)+int(daily.herbal)+int(daily.get("latrine",0))+int(daily.get("preventive",0))
		if total<1 or total>MAX_VISITS:return false
		var receipt:=_receipt(int(key),daily);var held:Dictionary=_stock.reservation(receipt)
		if held.get("status")!="consumed" or int(held.get("hour",-1))!=int(key)*24 or held.get("requirements")!=_requirements(daily):return false
		expected[receipt]=true;history[key]=daily
	if int(raw.schema)<PREVENTIVE_SITE_SCHEMA and (int(raw.schema)==WASH_SITE_SCHEMA)!=has_wash_witness:return false
	if (int(raw.schema)==PREVENTIVE_SITE_SCHEMA)!=has_preventive_witness:return false
	if int(raw.schema)<PREVENTIVE_SCHEMA and (int(raw.schema)==LATRINE_SCHEMA)!=(not fills.is_empty()):return false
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
		if r.definition_id==Facilities.BATH and not _existed_for_wash(b,day):return false
		if r.definition_id in Facilities.Preventive.IDS and not _existed_for_preventive(b,day):return false
		workers[r.entity_id]=r;sites[r.station]=0
	var seen:Dictionary={}
	for r in raw.visits:
		if not r is Dictionary or r.size()!=5 or not r.get("entity_id") is String or not r.get("name") is String or not r.get("station") is String or not r.get("definition_id") is String or not r.get("worker_id") is String or seen.has(r.entity_id) or workers.has(r.entity_id) or not people.has(r.entity_id) or not workers.has(r.worker_id):return false
		var worker:Dictionary=workers[r.worker_id];var p:Dictionary=people[r.entity_id]
		if worker.station!=r.station or worker.definition_id!=r.definition_id or str(p.display_name)!=r.name or day-int(p.birth_day)<5*365 or int(p.joined_day)>=day or (int(p.death_day)>=0 and int(p.death_day)<day) or _roll(day,r.entity_id,r.station)<250:return false
		seen[r.entity_id]=true;sites[r.station]=int(sites[r.station])+1
		if int(sites[r.station])>Facilities.visit_capacity(r.definition_id,_owner.definition(r.definition_id)):return false
		if r.definition_id==Facilities.LATRINE and not Facilities.latrine_site_error(_world,_owner,float(_owner.get_instance(r.station).lat),float(_owner.get_instance(r.station).lon),day).is_empty():return false
	for station in sites:
		if sites[station]==0:return false
	var totals:=_record(raw.visits,history.get(str(day),{}).has("wash_sites"))
	if totals!=history.get(str(day),{"wash":0,"herbal":0}):return false
	last_day=day;start_day=int(raw.start_day);_history=history;_pit_used=fills;_staff=raw.staff.duplicate(true);_visits=raw.visits.duplicate(true);_preventive_priority=priority;_has_wash_witness=has_wash_witness;_has_preventive_witness=has_preventive_witness;_witness_washes=false;return true
