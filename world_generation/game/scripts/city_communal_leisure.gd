extends RefCounted
## Bounded voluntary visits in the camp district, abstract leisure only.
## No visits assign work, create culture credentials, resources or research.
const Variants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
# Civil months are zero-based. Celebrations never create tickets or extra seats.
const FAIRS:={2:"First Furrow",7:"Summer Gathering",10:"Harvest Lights"}
static func celebration(day:int)->String:
	var date:=Calendar.date(day)
	return str(FAIRS.get(date.month,"")) if int(date.day)<=3 else ""

const SCHEMA:=1
const MAX_DAY:=40000000
const MAX_VISITS:=48
const REACH_M:=160.0
var _world
var _stock
var _owner
var _camp
var last_day:=0
var start_day:=0
var _visits:Array=[]
var _totals:Dictionary={}

func _init(world,production,construction,camp)->void:
	_world=world;_stock=production;_owner=construction;_camp=camp
func synchronized(day:int)->bool:return last_day==day
func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and float(v)>=lo and float(v)<=hi
func _roll(day:int,id:String,site:String)->int:return ("%s:leisure:%d:%s:%s"%[str(_world.world_seed),day,id,site]).sha256_text().left(8).hex_to_int()%1000
func _reachable(row:Dictionary)->bool:
	if _camp==null or _camp.point.size()!=2:return false
	var dist:float=_world.distance_m(_camp.point[0],_camp.point[1],float(row.lat),float(row.lon))
	return is_finite(dist) and dist<=REACH_M
func _eligible_definition(id:String)->bool:
	return Variants.is_leisure(id) and (id!=Variants.BASE_MEETING or _owner.tile_placement_enabled())

func _sites(techs:Array,era:String)->Array:
	var out:Array=[]
	for b in _owner.list_instances():
		var id:=str(b.definition_id);var gate:=Variants.gate(id)
		if not _eligible_definition(id) or not _owner.is_operational(str(b.id)) or not _reachable(b):continue
		var d:Dictionary=_owner.definition(id)
		if d.is_empty() or (not gate.is_empty() and "research."+gate not in techs) or not _stock.catalog.era_allows(era,str(d.era)):continue
		out.append({"station":str(b.id),"definition_id":id,"capacity":int(d.capacity),"relief":Variants.leisure_relief(id)})
	out.sort_custom(func(a,b):return str(a.station)<str(b.station))
	return out
func benefits()->Dictionary:
	var out:Dictionary={}
	var bonus:=int(not celebration(last_day).is_empty())
	for row in _visits:out[row.entity_id]=Variants.leisure_relief(row.definition_id)+bonus
	return out
func view()->Dictionary:
	return {"festival":celebration(last_day),"day":last_day,"visits_today":_visits.duplicate(true),"total_by_venue":_totals.duplicate(true),"scope":"Voluntary local communal leisure; modest wellbeing support only."}
func report_since(day:int)->Array:
	if last_day<=day or _visits.is_empty():return []
	var event:=celebration(last_day)
	if not event.is_empty():
		return [{"key":"communal-leisure:%d"%last_day,"day":last_day,"kind":"event","text":"%s · %d residents attended local gatherings for extra wellbeing."%[event,_visits.size()]}]
	var names:Array[String]=[]
	for row in _visits.slice(0,3):names.append(str(row.name).left(48))
	var extra: String=" and %d others"%(_visits.size()-names.size()) if _visits.size()>names.size() else ""
	return [{"key":"communal-leisure:%d"%last_day,"day":last_day,"kind":"event","text":"%d citizens chose communal leisure: %s%s."%[_visits.size(),", ".join(names),extra]}]
func advance_day(day:int,survival,techs:Array,era:String,occupied_ids:Array=[],care_patients:Array=[])->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or not survival.synchronized(day-1) or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending():return {"ok":false,"reason":"Leisure requires the completed local day and preceding citizen registry."}
	var available:Array=[]
	for p in survival.all_residents():
		if bool(p.alive) and int(p.joined_day)<day and int(p.get("wellbeing",100))<98 and day-int(p.birth_day)>=5*365 and p.entity_id not in occupied_ids and p.entity_id not in care_patients:available.append(p)
	available.sort_custom(func(a,b):return int(a.wellbeing)<int(b.wellbeing) if a.wellbeing!=b.wellbeing else str(a.entity_id)<str(b.entity_id))
	var visits:Array=[]
	var remaining:=maxi(0,MAX_VISITS-care_patients.size())
	for site in _sites(techs,era):
		if available.is_empty() or remaining==0:break
		var served:Array=[]
		for p in available:
			if served.size()>=int(site.capacity) or remaining==0:break
			if _roll(day,str(p.entity_id),str(site.station))<250:continue
			visits.append({"entity_id":str(p.entity_id),"name":str(p.display_name),"station":str(site.station),"definition_id":str(site.definition_id)})
			served.append(p);remaining-=1
		for p in served:available.erase(p)
		if not served.is_empty():_totals[site.definition_id]=int(_totals.get(site.definition_id,0))+served.size()
	_visits=visits;last_day=day
	return {"ok":true,"day":day,"events":report_since(day-1)}
func snapshot()->Dictionary:return {"schema":SCHEMA,"last_day":last_day,"start_day":start_day,"visits":_visits.duplicate(true),"totals":_totals.duplicate(true)}
func restore(raw:Variant,completed_day:int,survival)->bool:
	if not raw is Dictionary or survival==null:return false
	if raw.is_empty():
		if survival.last_day<maxi(0,completed_day-1) or survival.last_day>completed_day:return false
		start_day=survival.last_day;last_day=start_day;_visits=[];_totals={};return true
	if raw.get("schema")!=SCHEMA or not _whole(raw.get("last_day"),maxi(0,completed_day-1),completed_day) or not _whole(raw.get("start_day"),0,int(raw.last_day)):return false
	var day:=int(raw.last_day)
	if not (survival.synchronized(day) or (day>0 and day==completed_day and survival.synchronized(day-1))):return false
	if not raw.get("visits") is Array or raw.visits.size()>MAX_VISITS or not raw.get("totals") is Dictionary or raw.totals.size()>Variants.LEISURE_IDS.size()+Variants.PUBLIC_LEISURE_IDS.size()+(1 if _owner.tile_placement_enabled() else 0):return false
	if day==int(raw.start_day) and (not raw.visits.is_empty() or not raw.totals.is_empty()):return false
	var people:Dictionary={}
	for p in survival.all_residents():people[str(p.entity_id)]=p
	var seen:Dictionary={};var counts:Dictionary={};var by_type:Dictionary={}
	for r in raw.visits:
		if not r is Dictionary or r.size()!=4 or not r.get("entity_id") is String or not r.get("name") is String or not r.get("definition_id") is String or not r.get("station") is String:return false
		if seen.has(r.entity_id) or not people.has(r.entity_id) or not _eligible_definition(r.definition_id):return false
		var p:Dictionary=people[r.entity_id];var b:Dictionary=_owner.get_instance(r.station);var d:Dictionary=_owner.definition(r.definition_id)
		if str(p.display_name)!=r.name or int(p.joined_day)>=day or day-int(p.birth_day)<5*365 or (int(p.death_day)>=0 and int(p.death_day)<day):return false
		if b.is_empty() or str(b.definition_id)!=r.definition_id or d.is_empty() or int(b.created_day)>=day or int(b.stage_index)!=d.stages.size() or not _reachable(b) or _roll(day,r.entity_id,r.station)<250:return false
		seen[r.entity_id]=true;counts[r.station]=int(counts.get(r.station,0))+1
		by_type[r.definition_id]=int(by_type.get(r.definition_id,0))+1
		if int(counts[r.station])>int(d.capacity):return false
	var sum:=0
	for id in raw.totals:
		if not id is String or not _eligible_definition(id) or not _whole(raw.totals[id],maxi(1,int(by_type.get(id,0))),MAX_VISITS*(day-int(raw.start_day))):return false
		sum+=int(raw.totals[id])
	if sum>MAX_VISITS*(day-int(raw.start_day)):return false
	for id in by_type:
		if not raw.totals.has(id):return false
	last_day=day;start_day=int(raw.start_day);_visits=raw.visits.duplicate(true);_totals={}
	for id in raw.totals:_totals[id]=int(raw.totals[id])
	return true
