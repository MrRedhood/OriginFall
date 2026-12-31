extends RefCounted
## Bounded daily location-based thermal refuge. Canonical paid hearth and
## roofed meeting shelter only. No electrical or district-energy authority.
const Clothing=preload("res://game/scripts/city_thermal_clothing.gd")
const Portable=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const IDS:=["BLD-000031","BLD-000037"]
const HEAT_ID:="BLD-000031"
const SHADE_ID:="BLD-000037"
const FUEL:="dry_firewood"
const HEATING_THRESHOLD_C:=18.0
const MAX_DAILY_HEARTHS:=16
const MAX_FUEL_HISTORY:=100000
const MAX_PEOPLE:=256
const MAX_NEAR:=48
# Integer radians at 1e-12 precision; stable JSON round trips even on
# the legacy giant-sphere provider (submillimetre quantization there).
const COORD_SCALE:=1000000000000.0
var _world
var _stock
var _construction
var _camp
var _latest_day:=-1
var _latest:Dictionary={}
var _fuel_history:Dictionary={}
var _fuel_count:=0
var _used:Dictionary={}
var _techs:Array=[]
var clothing

func _init(w,p,c,camp)->void:
	_world=w;_stock=p;_construction=c;_camp=camp;clothing=Clothing.new(p)

static func spec(id:String)->Dictionary:
	if id==HEAT_ID:return {"mode":"heat","radius_m":12.0,"delta_c":12.0,"capacity":15,"resource":FUEL,"units":1,"technology":"Starter warmth; paid hearth and owned dry firewood"}
	if id==SHADE_ID:return {"mode":"cool","radius_m":6.0,"delta_c":-4.0,"capacity":20,"resource":"","units":0,"technology":"Existing Neolithic meeting shelter; passive shade"}
	return {}

func status(id:String)->Dictionary:
	var row:Dictionary=_latest.get(id,{}).duplicate(true)
	if not row.is_empty():row["lat"]=float(row.lat_q)/COORD_SCALE;row["lon"]=float(row.lon_q)/COORD_SCALE
	return row

func set_research(techs:Array)->void:_techs=techs.duplicate()

func _researched(definition_id:String,techs:Array)->bool:
	if definition_id==HEAT_ID:return true
	if definition_id!=SHADE_ID:return false
	var d:Dictionary=_construction.definition(definition_id)
	if d.is_empty():return false
	for tech in d.get("techs",[]):
		if tech not in techs:return false
	var gate:String=_construction.research_family(definition_id) if _construction.has_method("research_family") else ""
	return gate.is_empty() or "research."+gate in techs

func coverage_site(instance_id:String,day:int)->Dictionary:
	var row:Dictionary=_construction.get_instance(instance_id)
	var s:=spec(str(row.get("definition_id","")))
	if s.is_empty() or row.get("status")=="cancelled":return {}
	var op:bool=_construction.is_operational(instance_id)
	var researched:=_researched(str(row.definition_id),_techs)
	var funded:bool=day==_latest_day and instance_id in _fuel_history.get(str(day),[])
	var used:int=int(_used.get(instance_id,0)) if day==_latest_day else 0
	return {"instance_id":instance_id,"definition_id":str(row.definition_id),"lat":float(row.lat),"lon":float(row.lon),"radius_m":s.radius_m,"mode":s.mode,"delta_c":s.delta_c,"capacity":s.capacity,"resource":s.resource,"units":s.units,"operational":op,"researched":researched,"funded":funded,"active":op and researched and used>0 and (funded or s.mode=="cool"),"day":day,"served":used,"ledger_full":_fuel_count>=MAX_FUEL_HISTORY}

func coverage(day:int)->Array:
	var out:Array=[]
	if _camp==null or _camp.point.size()!=2:return out
	for row in _construction.building_view_nearest(float(_camp.point[0]),float(_camp.point[1]),2000.0,MAX_NEAR,IDS):
		var r:=coverage_site(str(row.id),day)
		if not r.is_empty():out.append(r)
	return out

func _whole(v:Variant,lo:int,hi:int)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi

func _temp10(lat:float,lon:float,day:int)->Variant:
	var sample:Dictionary=_world.sample(lat,lon,180+day)
	var temp:Variant=sample.get("temp",sample.get("climate",{}).get("temperature_c",null))
	if not (temp is int or temp is float) or not is_finite(float(temp)) or absf(float(temp))>250.0:return null
	return roundi(float(temp)*10.0)

# Camp weather is a planning estimate. Actual shifts, clothing and location
# samples still determine the daily debit. Never issue gear or reserve fuel here.
func home_heating_outlook(day:int,days:int,homes:Array,sites:Dictionary)->Dictionary:
	var low:=INF
	var heat_days:=0
	for offset in range(1,days+1):
		var reading:Variant=_temp10(_camp.point[0],_camp.point[1],day+offset)
		if reading==null:return {"reason":"Heating forecast unavailable"}
		var temp:=float(reading)/10.0
		low=minf(low,temp)
		if temp<HEATING_THRESHOLD_C:heat_days+=1
	var used:Dictionary={}
	var missing:=0
	var rule:=spec(HEAT_ID)
	if heat_days>0:
		for home in homes:
			var room:Dictionary=sites[home.id]
			var demand:int=room.people.size()+room.expected
			if demand==0:continue
			var lat:=roundi(float(home.lat)*COORD_SCALE)/COORD_SCALE
			var lon:=roundi(float(home.lon)*COORD_SCALE)/COORD_SCALE
			for row in _construction.building_view_nearest(lat,lon,rule.radius_m,MAX_NEAR,IDS):
				if row.definition_id!=HEAT_ID or not _construction.is_operational(row.id):continue
				if not used.has(row.id) and used.size()>=MAX_DAILY_HEARTHS:continue
				var occupied:=int(used.get(row.id,0))
				var served:=mini(demand,int(rule.capacity)-occupied)
				used[row.id]=occupied+served
				demand-=served
				if demand==0:break
			missing+=demand
	var required:=heat_days*used.size()*int(rule.units)
	var available:int=_stock.available(FUEL)
	var warning:=""
	if missing>0:warning="%d beds need hearth coverage within %d m"%[missing,int(rule.radius_m)]
	elif required>MAX_FUEL_HISTORY-_fuel_count:warning="Hearth service record limit reached"
	elif required>available:warning="Need %d more dry firewood"%(required-available)
	return {"low":low,"days":heat_days,"hearths":used.size(),"uncovered":missing,"required":required,"available":available,"warning":warning,"reason":warning if low<=0.0 else ""}

func _feels(v:float)->String:return "cold" if v<HEATING_THRESHOLD_C else ("hot" if v>27.0 else "comfortable")

# Read only. All fuel is included in the single atomic daily survival stock
# receipt with food/water. No fuel debited and no service minted on error.
func prepare(day:int,positions:Dictionary,ids:Array,techs:Array,adults:Dictionary={})->Dictionary:
	if ids.size()>MAX_PEOPLE or day<=_latest_day:return {"ok":false,"reason":"Invalid thermal day"}
	var rows:Dictionary={};var used:Dictionary={};var paid:Array=[];var samples:Dictionary={};var candidates:Dictionary={}
	var gear:Dictionary=clothing.plan()
	var max_fuel:=mini(MAX_DAILY_HEARTHS,mini(_stock.available(FUEL),MAX_FUEL_HISTORY-_fuel_count))
	for value in ids:
		var id:=str(value);var p:Dictionary=positions[id]
		var lat_q:=roundi(float(p.lat)*COORD_SCALE);var lon_q:=roundi(float(p.lon)*COORD_SCALE)
		var lat:float=float(lat_q)/COORD_SCALE;var lon:float=float(lon_q)/COORD_SCALE
		var key:=JSON.stringify([lat,lon],"",true,true)
		if not samples.has(key):samples[key]=_temp10(lat,lon,day)
		if samples[key]==null:return {"ok":false,"reason":"Invalid daily location temperature"}
		var ambient:float=float(samples[key])/10.0
		var garment:String=clothing.choose(id,day,ambient,adults.has(id),gear)
		var perceived:float=clothing.perceived(ambient,garment)
		var effective:=perceived;var chosen:=""
		var kind:=str(p.kind)
		if kind!="transit" and (perceived<HEATING_THRESHOLD_C or perceived>27.0):
			if not candidates.has(key):candidates[key]=_construction.building_view_nearest(lat,lon,12.0,MAX_NEAR,IDS)
			for candidate in candidates[key]:
				var s:=spec(str(candidate.definition_id));var sid:=str(candidate.id)
				if s.is_empty() or (s.mode=="heat")!=(perceived<HEATING_THRESHOLD_C) or float(candidate.distance_m)>float(s.radius_m) or int(used.get(sid,0))>=int(s.capacity) or not _construction.is_operational(sid) or not _researched(str(candidate.definition_id),techs):continue
				if s.mode=="heat" and sid not in paid:
					if paid.size()>=max_fuel:continue
					paid.append(sid)
				chosen=sid;used[sid]=int(used.get(sid,0))+1
				# Never overshoot into the opposite comfort danger.
				effective=minf(22.0,perceived+float(s.delta_c)) if s.mode=="heat" else maxf(23.0,perceived+float(s.delta_c))
				break
		rows[id]={"day":day,"temperature_c":ambient,"effective_c":effective,"feels":_feels(effective),"service_id":chosen,"location_kind":kind,"location_id":str(p.get("id","")),"lat_q":lat_q,"lon_q":lon_q}
		if not garment.is_empty():rows[id]["garment"]=garment
	paid.sort()
	return {"ok":true,"latest":rows,"used":used,"paid":paid,"fuel":paid.size(),"techs":techs.duplicate(),"clothing":gear}

func commit(day:int,result:Dictionary)->void:
	_latest_day=day;_latest=result.latest;_used=result.used;_techs=result.techs;clothing.commit(result.clothing)
	if not result.paid.is_empty():_fuel_history[str(day)]=result.paid;_fuel_count+=result.paid.size()

func fuel_on_day(day:int)->int:return _fuel_history.get(str(day),[]).size()

func snapshot()->Dictionary:
	var gear:Dictionary=clothing.snapshot()
	if _latest_day<0 and gear.is_empty():return {}
	var result:Dictionary={"schema":1,"day":_latest_day,"latest":_latest.duplicate(true),"fuel_history":_fuel_history.duplicate(true)}
	if not gear.is_empty():result.schema=2;result["clothing"]=gear
	return result

func _built_by(id:String,day:int,production:Dictionary,proofs:Dictionary)->bool:
	if not proofs.has(id):
		var row:Dictionary=_construction.get_instance(id)
		if row.is_empty() or str(row.definition_id) not in IDS:return false
		var d:Dictionary=_construction.definition(str(row.definition_id))
		if d.is_empty():return false
		var rec:Variant=production.reservations.get("build:"+id+":stage:"+str(d.stages.size()-1),{})
		if not rec is Dictionary or rec.get("status")!="consumed" or not _whole(rec.get("hour"),0,40000000*24):return false
		proofs[id]={"created_day":int(row.created_day),"hour":int(rec.hour),"definition_id":str(row.definition_id)}
	var proof:Dictionary=proofs[id]
	return int(proof.created_day)<day and int(proof.hour)<=day*24

func restore(raw:Variant,survival_day:int,first:int,people:Dictionary,states:Dictionary,production:Dictionary)->bool:
	if not raw is Dictionary or not _whole(raw.get("schema"),1,2) or raw.size()!=(5 if int(raw.schema)==2 else 4) or (raw.get("day")!=-1 and not _whole(raw.get("day"),first+1,survival_day)) or not raw.get("fuel_history") is Dictionary or not raw.get("latest") is Dictionary or raw.latest.size()>MAX_PEOPLE or raw.fuel_history.size()>MAX_FUEL_HISTORY:return false
	var day:=int(raw.day)
	var gear=Clothing.new(_stock)
	if int(raw.schema)==2 and not gear.restore(raw.get("clothing"),first,survival_day,people,states,production,int(_world.world_seed)):return false
	if day<0 and (int(raw.schema)!=2 or not raw.latest.is_empty() or not raw.fuel_history.is_empty() or not gear.history.is_empty()):return false
	var fuel_count:=0;var history:Dictionary={};var used:Dictionary={};var latest:Dictionary={};var proofs:Dictionary={};var samples:Dictionary={};var housing_counts:Dictionary={}
	for key in raw.fuel_history:
		if not key is String or not key.is_valid_int() or str(int(key))!=key or not _whole(int(key),first+1,day):return false
		var paid:Variant=raw.fuel_history[key]
		if not paid is Array or paid.is_empty() or paid.size()>MAX_DAILY_HEARTHS:return false
		var prior:=""
		for id in paid:
			if not id is String or id<=prior or not _built_by(id,int(key),production,proofs) or proofs[id].definition_id!=HEAT_ID:return false
			prior=id
		fuel_count+=paid.size()
		if fuel_count>MAX_FUEL_HISTORY:return false
		var receipt:Variant=production.reservations.get("survival:%s:%s"%[str(_world.world_seed),key],{})
		if not receipt is Dictionary or receipt.get("status")!="consumed" or not _whole(receipt.get("hour"),int(key)*24,int(key)*24) or not receipt.get("requirements") is Dictionary or not _whole(receipt.requirements.get(FUEL),paid.size(),paid.size()):return false
		history[key]=paid.duplicate()
	var expected_people:=0
	for id in people:
		if int(people[id].joined_day)<day and (int(states[id].death_day)<0 or int(states[id].death_day)>=day):expected_people+=1
	if day>=0 and raw.latest.size()!=expected_people:return false
	for id in raw.latest:
		var r:Variant=raw.latest[id]
		if not people.has(id) or not states.has(id) or int(people[id].joined_day)>=day or (int(states[id].death_day)>=0 and int(states[id].death_day)<day):return false
		if not r is Dictionary or r.size()!=(10 if r.has("garment") else 9) or (r.has("garment") and int(raw.schema)!=2) or not _whole(r.get("day"),day,day) or not r.get("location_kind") in ["camp","shelter","worksite","visit","transit"] or not r.get("location_id") is String or not r.get("service_id") is String:return false
		if not _whole(r.get("lat_q"),-ceili(PI/2*COORD_SCALE),ceili(PI/2*COORD_SCALE)) or not _whole(r.get("lon_q"),-ceili(PI*COORD_SCALE),ceili(PI*COORD_SCALE)):return false
		var lat:float=float(r.lat_q)/COORD_SCALE;var lon:float=float(r.lon_q)/COORD_SCALE
		if _world.has_method("valid_location") and not _world.valid_location(lat,lon):return false
		var point_key:=JSON.stringify([lat,lon],"",true,true)
		if not samples.has(point_key):samples[point_key]=_temp10(lat,lon,day)
		var actual:Variant=samples[point_key]
		if actual==null or not (r.get("temperature_c") is int or r.get("temperature_c") is float) or not is_equal_approx(float(r.temperature_c),float(actual)/10.0):return false
		var ambient:float=float(actual)/10.0
		var garment:String=gear.worn(id,day,ambient,day-int(people[id].birth_day)>=18*365)
		if r.get("garment","")!=garment:return false
		var expected:float=gear.perceived(ambient,garment)
		if r.location_kind in ["camp","transit"]:
			if not r.location_id.is_empty() or float(_world.distance_m(float(_camp.point[0]),float(_camp.point[1]),lat,lon))>.01:return false
		else:
			var location:Dictionary=_construction.get_instance(r.location_id)
			if location.is_empty() or int(location.created_day)>day:return false
			# Portable dwellings can legitimately move after a daily observation.
			if not Portable.has(str(location.definition_id)) and float(_world.distance_m(float(location.lat),float(location.lon),lat,lon))>.01:return false
			if r.location_kind=="shelter":
				var d:Dictionary=_construction.definition(str(location.definition_id))
				housing_counts[r.location_id]=int(housing_counts.get(r.location_id,0))+1
				var beds:int=_construction.housing_capacity_for_definition(str(location.definition_id)) if _construction.has_method("housing_capacity_for_definition") else int(d.get("capacity",0)) if d.get("role")=="shelter" else 0
				if beds<=0 or int(housing_counts[r.location_id])>beds or _world.distance_m(float(_camp.point[0]),float(_camp.point[1]),lat,lon)>2000.01:return false
				if day==survival_day and int(states[id].death_day)<0 and not bool(states[id].sheltered):return false
		if not r.service_id.is_empty():
			if r.location_kind=="transit" or not _built_by(r.service_id,day,production,proofs):return false
			var building:Dictionary=_construction.get_instance(r.service_id);var s:=spec(str(building.definition_id))
			if _world.distance_m(float(building.lat),float(building.lon),lat,lon)>float(s.radius_m)+.001:return false
			if s.mode=="heat":
				if expected>=HEATING_THRESHOLD_C or r.service_id not in history.get(str(day),[]):return false
				expected=minf(22.0,expected+float(s.delta_c))
			else:
				if expected<=27.0:return false
				expected=maxf(23.0,expected+float(s.delta_c))
			used[r.service_id]=int(used.get(r.service_id,0))+1
			if int(used[r.service_id])>int(s.capacity):return false
		if not (r.get("effective_c") is int or r.get("effective_c") is float) or not is_equal_approx(float(r.effective_c),expected) or r.get("feels")!=_feels(expected):return false
		latest[id]={"day":day,"temperature_c":float(r.temperature_c),"effective_c":expected,"feels":r.feels,"service_id":r.service_id,"location_kind":r.location_kind,"location_id":r.location_id,"lat_q":int(r.lat_q),"lon_q":int(r.lon_q)}
		if not garment.is_empty():latest[id]["garment"]=garment
	for id in history.get(str(day),[]):
		if int(used.get(id,0))<=0:return false
	# Latest observations are historical read-only; future effects must
	# rederive actual positions, climate and available fuel.
	_latest_day=day;_latest=latest;_fuel_history=history;_fuel_count=fuel_count;_used=used;clothing=gear
	return true

func validate_research(techs:Array)->bool:
	for id in _used:
		var row:Dictionary=_construction.get_instance(id)
		if not _researched(str(row.get("definition_id","")),techs):return false
	set_research(techs);return true

# Full Session restore checks the latest venue/workplace against the existing
# named day owners. If a pending later phase has advanced those owners, the
# earlier measurements remain historical only and do not authorize new heat.
func validate_location_evidence(careers,leisure)->bool:
	var shift_by:Dictionary=careers.view().actual_shifts if careers!=null and careers.last_day==_latest_day else {}
	var visits:Dictionary={}
	if leisure!=null and leisure.last_day==_latest_day:
		for row in leisure.view().visits_today:visits[row.entity_id]=row.station
	for id in _latest:
		var row:Dictionary=_latest[id]
		if row.location_kind=="visit" and (leisure==null or (leisure.last_day==_latest_day and visits.get(id,"")!=row.location_id)):return false
		if row.location_kind=="worksite" and careers==null:return false
		if row.location_kind=="worksite" and careers.last_day==_latest_day:
			var shift:Dictionary=shift_by.get(id,{})
			if shift.is_empty():return false
			var station:=str(shift.get("station",""))
			if shift.get("role")=="craftsman":station=str(_stock.job(station).get("station_instance",""))
			if station!=row.location_id:return false
	return true
