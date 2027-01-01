extends RefCounted
## Advisory until explicitly enrolled. One local response each day. This owner
## never creates weather, people, materials, repair labor or emergency beds.
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const MAX_SITES:=32
const MAX_DAYS:=2048
const RADIUS:=180.0
const SPREAD_M:=36.0
const WATER:="rainwater"
const COST:=3
const IMPACT:={"flood":1700,"drought":80,"early_frost":120,"storm":900,"heat":90,"hail":550,"wildfire":3800}
var _world
var _owner
var _stock
var _people
var _journal
var _last:int
var _history:Array=[]
var _burning:Dictionary={}
var _mode:int

func _init(world,owner,stock,people,journal,day:int,severity:int=0)->void:
	_world=world
	_owner=owner
	_stock=stock
	_people=people
	_journal=journal
	_last=day
	_mode=clampi(severity,0,2)

static func hazards(sample:Dictionary)->Array:
	var c:Variant=sample.get("climate")
	if not c is Dictionary:return []
	var flags:Array=[]
	for k in ["temperature_c","humidity","precipitation_mm_day"]:
		if typeof(c.get(k)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(c[k])):return []
	if c.humidity<0 or c.humidity>1 or c.precipitation_mm_day<0:return []
	if c.precipitation_mm_day>=20 and (sample.get("soil_moisture",0)>=0.8 or "flood exposure" in sample.get("hazards",[])):flags.append("flood")
	if c.get("drought",false):flags.append("drought")
	if c.get("freeze",false) and c.get("season_slot",-1)==2:flags.append("early_frost")
	if c.get("storm",false):flags.append("storm")
	if c.temperature_c>=38:flags.append("heat")
	# Explicit authoritative hail / wildfire only. Do not infer hail from rain.
	for name in ["hail","wildfire"]:
		if c.get(name)==true or name in sample.get("hazards",[]):flags.append(name)
	return flags

func _near(target:Dictionary,prior:Dictionary)->bool:
	for key in prior:
		if int(prior[key])<=0:continue
		var source:Dictionary=_owner.get_instance(key)
		if source.get("status")!="complete":continue
		if _world.distance_m(source.lat,source.lon,target.lat,target.lon)<=SPREAD_M:return true
	return false

func survey(day:int)->Dictionary:
	if _mode==0 or day!=_last+1 or _history.size()>=MAX_DAYS or _owner.pending_work() or _owner.current_day()!=day or _stock.clock!=day*24 or _stock.is_tick_pending() or not _people.synchronized(day):return {}
	var center:Array=_owner.camp_center
	if center.size()!=2:return {}
	var sites:Dictionary={}
	var fire:Dictionary={}
	var local:Array=_owner.building_view_nearest(center[0],center[1],RADIUS,MAX_SITES+1)
	if local.size()>MAX_SITES:return {"blocked":"Reduce the survey radius or subdivide the response district."}
	for row in local:
		var b:Dictionary=_owner.get_instance(row.id)
		if not _owner.can_take_incident_damage(str(row.id),day):continue
		var tile:Dictionary=_world.sample(b.lat,b.lon,day+180)
		var flags:=hazards(tile)
		var c:Dictionary=tile.get("climate",{})
		var fuel:=int(_burning.get(row.id,0))
		if not "wildfire" in flags and not (_burning.has(row.id) and fuel==0) and c.get("precipitation_mm_day",100)<1.0:
			if fuel>0 or ("drought" in flags and _near(b,_burning)):flags.append("wildfire")
		if flags.is_empty():continue
		if "wildfire" in flags:fire[row.id]=maxi(0,fuel-1) if _burning.has(row.id) else 2
		var damage:=0
		for flag in flags:damage+=int(IMPACT[flag])*_mode
		sites[row.id]={"flags":flags,"opening":int(b.condition),"damage":mini(int(b.condition),damage)}
	return {"day":day,"sites":sites,"fire":fire}

func _response(day:int,target:String,safety,careers)->String:
	if safety==null or careers==null or not safety.synchronized(day):return ""
	var b:Dictionary=_owner.get_instance(target)
	for worker in safety.staff_assignments():
		if worker.role!="watch" or not careers.willing(worker.entity_id,"watch") or not _owner.is_operational(worker.station):continue
		var station:Dictionary=_owner.get_instance(worker.station)
		var resident:Dictionary=_people.resident_profile(worker.entity_id)
		if not resident.get("alive",false) or not _people.families.adult(worker.entity_id,day):continue
		if _world.distance_m(b.lat,b.lon,station.lat,station.lon)<=60.0:return worker.entity_id
	return ""

func settle(day:int,choice:String,target:String="",safety=null,careers=null)->Dictionary:
	if choice not in ["observe","bucket_watch"] or (choice=="observe" and not target.is_empty()):return {}
	var report:=survey(day)
	if not report.has("sites"):return {}
	var responder:=""
	var receipt:=""
	if choice=="bucket_watch":
		if "wildfire" not in report.sites.get(target,{}).get("flags",[]):return {}
		responder=_response(day,target,safety,careers)
		if responder.is_empty() or _stock.available(WATER)<COST+_people.living_count():return {}
		receipt="incident-watch:%s:%d"%[str(_world.world_seed),day]
		if not _stock.reserve_inputs({WATER:COST},receipt):return {}
		if not _stock.consume_reservation(receipt):
			_stock.release_reservation(receipt)
			return {}
		report.fire.erase(target)
		report.sites[target].damage=ceili(report.sites[target].damage*0.5)
	var displaced:Dictionary={}
	var before:Dictionary=_people._current_households().assigned if not report.sites.is_empty() else {}
	for id in report.sites:
		var hit:Dictionary=report.sites[id]
		# This is a reviewed construction-owner method in the proposed diff.
		_owner.apply_incident_wear(id,day,hit.damage)
		hit["closing"]=int(_owner.get_instance(id).condition)
		if hit.opening>=_owner.MIN_OPERATIONAL_CONDITION and hit.closing<_owner.MIN_OPERATIONAL_CONDITION:
			for person in before:
				if before[person].id==id:displaced[person]=id
	var relocation:Dictionary={}
	if not displaced.is_empty():
		var after:Dictionary=_people._current_households().assigned
		for person in displaced:relocation[person]=after.get(person,{}).get("id","")
	var date:=Calendar.date(day)
	var record:={"day":day,"month":date.month,"year":date.year,"choice":choice,"target":target,"worker":responder,"receipt":receipt,"sites":report.sites,"displaced":displaced,"bed_plan":relocation}
	_burning=report.fire
	_last=day
	_history.append(record)
	if _journal!=null and not report.sites.is_empty():
		_journal.record(day,"%s Y%d · %s · %d damaged sites, %d displaced, %d without another bed. %d rainwater spent."%[date.name,date.year,choice.replace("_"," "),report.sites.size(),displaced.size(),relocation.values().count(""),COST if not responder.is_empty() else 0],"result")
	return record.duplicate(true)

func recovery(id:String,day:int)->Dictionary:
	if _last!=day or _owner.current_day()!=day or _owner.pending_work() or int(_burning.get(id,0))>0:return {}
	for i in range(_history.size()-1,-1,-1):
		if _history[i].sites.has(id):return _owner.maintenance_repair_quote(id)
	return {}

func snapshot()->Array:return _history.duplicate(true)

## Verify against deterministic replay on an independently staged checkpoint.
## No mutation of the running town or trust in stored damage/bed assignments.
func matches_replay(candidate:Variant)->bool:
	if not candidate is Array or candidate.size()!=_history.size():return false
	return JSON.stringify(candidate,"",true)==JSON.stringify(JSON.parse_string(JSON.stringify(_history)),"",true)
