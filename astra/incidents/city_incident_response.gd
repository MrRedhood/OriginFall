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
	var listed:Variant=sample.get("hazards",[])
	if not (listed is Array or listed is PackedStringArray):listed=[]
	var moisture:Variant=sample.get("soil_moisture",0)
	var wet:bool=typeof(moisture) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(moisture)) and float(moisture)>=0.8 and float(moisture)<=1.0
	if c.precipitation_mm_day>=20 and (wet or "flood exposure" in listed):flags.append("flood")
	if c.get("drought") is bool and c.drought:flags.append("drought")
	if c.get("freeze") is bool and c.freeze and c.get("season_slot",-1)==2:flags.append("early_frost")
	if c.get("storm") is bool and c.storm:flags.append("storm")
	if c.temperature_c>=38:flags.append("heat")
	for name in ["hail","wildfire"]:
		if (c.get(name) is bool and c[name]) or name in listed:flags.append(name)
	return flags

func _near(target:Dictionary,prior:Dictionary)->bool:
	for key in prior:
		if int(prior[key])<=0:continue
		var source:Dictionary=_owner.get_instance(key)
		if source.get("status")!="complete":continue
		if _world.distance_m(source.lat,source.lon,target.lat,target.lon)<=SPREAD_M:return true
	return false

# Keep the spatial query for small towns. On overflow, scan the owner's
# bounded scalar rows. Keep active fires first and rotate other eligible
# sites. Pending plans never consume a weather sample.
func _district(center:Array,day:int)->Dictionary:
	var local:Array=_owner.building_view_nearest(center[0],center[1],RADIUS,MAX_SITES+1)
	if local.size()<=MAX_SITES:return {"rows":local,"deferred":0}
	var active:Array=[]
	var candidates:Array=[]
	for row in _owner.building_view_rows():
		if row.status!="complete" or not _owner.can_take_incident_damage(row.id,day):continue
		if _world.distance_m(center[0],center[1],row.lat,row.lon)>RADIUS:continue
		if int(_burning.get(row.id,0))>0:active.append(row)
		else:candidates.append(row)
	active.sort_custom(func(a,b):return a.id<b.id)
	candidates.sort_custom(func(a,b):return a.id<b.id)
	var slots:=mini(MAX_SITES-active.size(),candidates.size())
	for offset in slots:active.append(candidates[posmod(day*slots+offset,candidates.size())])
	return {"rows":active,"deferred":candidates.size()-slots}

func survey(day:int)->Dictionary:
	if _owner==null or _people==null or not _owner.matches_view_world(_world) or not _owner.matches_view_production(_stock):return {}
	if _people._construction!=_owner or _people._stock!=_stock or _people._world!=_world:return {}
	if _mode==0 or day!=_last+1 or _history.size()>=MAX_DAYS or _owner.pending_work() or _owner.current_day()!=day or _stock.clock!=day*24 or _stock.is_tick_pending() or not _people.synchronized(day):return {}
	var center:Array=_owner.camp_center
	if center.size()!=2:return {}
	var sites:Dictionary={}
	var fire:Dictionary={}
	var district:=_district(center,day)
	for row in district.rows:
		if not _owner.can_take_incident_damage(str(row.id),day):continue
		var b:Dictionary=row
		var tile:Dictionary=_world.sample(b.lat,b.lon,day+180)
		var flags:=hazards(tile)
		var climate:Variant=tile.get("climate")
		if not climate is Dictionary:continue
		var rain:Variant=climate.get("precipitation_mm_day")
		if typeof(rain) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(rain)) or rain<0:continue
		var fuel:=int(_burning.get(row.id,0))
		if not "wildfire" in flags and not (_burning.has(row.id) and fuel==0) and rain<1.0:
			if fuel>0 or ("drought" in flags and _near(b,_burning)):flags.append("wildfire")
		if flags.is_empty():continue
		if "wildfire" in flags:fire[row.id]=maxi(0,fuel-1) if _burning.has(row.id) else 2
		var damage:=0
		for flag in flags:damage+=int(IMPACT[flag])*_mode
		sites[row.id]={"flags":flags,"opening":int(b.condition),"damage":mini(int(b.condition),damage)}
	return {"day":day,"sites":sites,"fire":fire,"deferred":district.deferred}

# A single duty slot is shared by all surveyed fires. The session supplies
# elapsed simulation seconds. No wall clock and no separate worker inventory.
const Flow=preload("res://game/scripts/city_commute_flow.gd")
var _trip:Dictionary={}
var _elapsed:=0

func _route(day:int,target:String,safety,careers)->Dictionary:
	if not _owner.tile_placement_enabled() or safety==null or careers==null:return {}
	if safety._owner!=_owner or careers._owner!=_owner or not safety.synchronized(day) or not careers.synchronized(day):return {}
	var endpoints:Dictionary={target:true}
	var candidates:Array=[]
	for worker in safety.staff_assignments():
		if worker.role!="watch" or worker.station==target or not _owner.is_operational(worker.station):continue
		var who:String=worker.entity_id
		if not careers.willing(who,"watch") or not _people.families.adult(who,day) or not _people.resident_profile(who).get("alive",false):continue
		candidates.append(worker)
		endpoints[worker.station]=true
	if candidates.is_empty():return {}
	var graph=_owner.commute_graph(endpoints,day)
	if graph==null:return {}
	var best:Dictionary={}
	for worker in candidates:
		var who:String=worker.entity_id
		# Each route is a mutually exclusive alternative. A direct walk is
		# not permitted for a loaded responder, even when it would be faster.
		var trip:={"person":who,"home":worker.station,"work":target,"direct":float(Flow.START_WINDOW+1)}
		var flow:=Flow.simulate(graph,[trip],true)
		if flow.get("routed",0)!=1 or not flow.late.is_empty():continue
		var roads:Array=[]
		for leg in flow.walkers[who].legs:
			if not leg.route.is_empty() and leg.route not in roads:roads.append(leg.route)
		if roads.is_empty():continue
		var eta:int=flow.walkers[who].arrival_s
		if not best.is_empty() and (eta>best.eta or (eta==best.eta and who>=best.worker)):continue
		best={"worker":who,"station":worker.station,"target":target,"day":day,"roads":roads,"eta":eta,"flow":flow}
	return best

func _fire(day:int,target:String)->bool:
	return "wildfire" in survey(day).get("sites",{}).get(target,{}).get("flags",[])

func dispatch(day:int,target:String,safety,careers)->Dictionary:
	if not _trip.is_empty() or not _fire(day,target) or _stock.available(WATER)<COST+_people.living_count():return {}
	_trip=_route(day,target,safety,careers)
	_elapsed=0
	return travel()

func travel()->Dictionary:
	if _trip.is_empty():return {}
	return _progress(_trip,_elapsed)

func _progress(trip:Dictionary,elapsed:int)->Dictionary:
	var step:=Flow.status(trip.flow,trip.worker,elapsed)
	return {"worker":trip.worker,"target":trip.target,"station":trip.station,"roads":trip.roads.duplicate(),"elapsed":elapsed,"eta":trip.eta,"step":step}

# Present sites in risk order. The player can override the order, but not
# assign a second duty or draw from tomorrow's incident survey.
func fire_queue(day:int)->Array:
	var report:=survey(day)
	var rows:Array=[]
	if not report.has("sites"):return rows
	var assigned:Dictionary=_people._current_households().assigned
	var counts:Dictionary={}
	for home in assigned.values():counts[home.id]=int(counts.get(home.id,0))+1
	for id in report.sites:
		var hit:Dictionary=report.sites[id]
		if "wildfire" not in hit.flags:continue
		var closes:bool=hit.opening>=_owner.MIN_OPERATIONAL_CONDITION and hit.opening-hit.damage<_owner.MIN_OPERATIONAL_CONDITION
		var status:="waiting"
		if _trip.get("target")==id:status="arrived" if _elapsed==_trip.eta else "en_route"
		rows.append({"id":id,"deferred":report.deferred,"at_risk":int(counts.get(id,0)) if closes else 0,"closing":closes,"damage":hit.damage,"status":status})
	rows.sort_custom(func(a,b):
		if a.at_risk!=b.at_risk:return a.at_risk>b.at_risk
		if a.closing!=b.closing:return a.closing
		if a.damage!=b.damage:return a.damage>b.damage
		return a.id<b.id)
	return rows

# Resume only after the host has reconstructed the same prior incident history
# and supplied the dispatch target and elapsed time from its command replay.
# Treat saved route metadata as evidence, never as a grant of service.
func pending_snapshot()->Dictionary:
	if _trip.is_empty():return {}
	return _checkpoint(_trip,_elapsed)

func _checkpoint(trip:Dictionary,elapsed:int)->Dictionary:
	var row:=_progress(trip,elapsed)
	# Position is reconstructed from the validated integer clock, never
	# persisted as a fractional display value.
	row.step.erase("fraction")
	return {"version":1,"day":trip.day,"severity":_mode,"journey":row}

# JSON numbers may be floats. Reject fractional clocks, coercions and
# missing or extra fields before publishing any restored state.
static func _equal_evidence(value:Variant,expected:Variant)->bool:
	if expected is int:
		return (value is int or value is float) and is_finite(float(value)) and value==expected
	if typeof(value)!=typeof(expected):return false
	if expected is Dictionary:
		if value.size()!=expected.size():return false
		for key in expected:
			if not value.has(key) or not _equal_evidence(value[key],expected[key]):return false
		return true
	if expected is Array:
		if value.size()!=expected.size():return false
		for i in expected.size():
			if not _equal_evidence(value[i],expected[i]):return false
		return true
	return value==expected

func resume_response(raw:Variant,day:int,target:String,elapsed:int,safety,careers)->bool:
	if not _trip.is_empty() or not raw is Dictionary or elapsed<0 or not _fire(day,target):return false
	var fresh:=_route(day,target,safety,careers)
	if fresh.is_empty() or elapsed>fresh.eta:return false
	var expected:=_checkpoint(fresh,elapsed)
	if not _equal_evidence(raw,expected):return false
	_trip=fresh
	_elapsed=elapsed
	return true

func advance_response(day:int,seconds:int,safety,careers)->Dictionary:
	if _trip.is_empty() or _trip.day!=day or seconds<=0 or seconds>_trip.eta-_elapsed:return {}
	if not _fire(day,_trip.target) or _route(day,_trip.target,safety,careers)!=_trip:
		_trip={}
		_elapsed=0
		return {}
	_elapsed+=seconds
	return travel()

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
		var burning:bool="wildfire" in report.sites.get(target,{}).get("flags",[])
		if _owner.tile_placement_enabled():
			if _trip.is_empty() or _trip.target!=target or _elapsed!=_trip.eta:return {}
			if not burning or _route(day,target,safety,careers)!=_trip:
				_trip={}
				_elapsed=0
				return {}
			responder=_trip.worker
		else:
			if not burning:return {}
			responder=_response(day,target,safety,careers)
		if responder.is_empty() or _stock.available(WATER)<COST+_people.living_count():return {}
		receipt="incident-watch:%s:%d"%[str(_world.world_seed),day]
		if not _stock.reserve_inputs({WATER:COST},receipt):return {}
		if not _stock.consume_reservation(receipt):
			_stock.release_reservation(receipt)
			return {}
		report.fire.erase(target)
		# Mitigate only fire. Weather damage is still applied in full, then
		# capped against the remaining condition of this building.
		var hit:Dictionary=report.sites[target]
		var remaining:=0
		for flag in hit.flags:
			var loss:=int(IMPACT[flag])*_mode
			remaining+=ceili(loss*0.5) if flag=="wildfire" else loss
		hit.damage=mini(int(hit.opening),remaining)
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
	if not _trip.is_empty():
		record["dispatch"]=_checkpoint(_trip,_elapsed).journey
		record.dispatch["outcome"]="served" if choice=="bucket_watch" else "stood_down"
		_trip={}
		_elapsed=0
	if report.deferred>0:record["deferred"]=report.deferred
	_burning=report.fire
	_last=day
	_history.append(record)
	if _journal!=null and not report.sites.is_empty():
		if record.has("dispatch"):
			var duty:Dictionary=record.dispatch
			_journal.record(day,"Watch %s · %s · %s · %d/%d seconds · %d route segments"%[duty.worker,duty.target,duty.outcome.replace("_"," "),duty.elapsed,duty.eta,duty.roads.size()],"result")
		var scope:="" if report.deferred==0 else " · %d deferred"%report.deferred
		_journal.record(day,"%s Y%d · %s · %d damaged sites, %d displaced, %d without another bed. %d rainwater spent."%[date.name,date.year,choice.replace("_"," "),report.sites.size(),displaced.size(),relocation.values().count(""),COST if not responder.is_empty() else 0]+scope,"result")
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
	return _equal_evidence(candidate,_history)
