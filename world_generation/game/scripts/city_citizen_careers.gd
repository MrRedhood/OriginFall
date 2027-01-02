extends RefCounted
## Autonomous career interests and actual worked-role history. Only positions
## reported by the authoritative work owners become professions. Aspirations
## alone never produce jobs, crime accusations, companies or legal powers.
const SCHEMA:=3
const HAUL_SCHEMA:=4
const SURFACE_SCHEMA:=5
const MARKET_SCHEMA:=6
const MAX_SURFACE_WORKERS:=32
const MAX_HAUL_WORKERS:=32
const MAX_WATER_WORKERS:=32
const MAX_WATER_TRANSFER:=10
const MAX_DAILY_WORKERS:=256
const Portable=preload("res://game/scripts/city_portable_relocation.gd")
const FarmRules=preload("res://game/scripts/city_crop_farms.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const Forage=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const MAX_DAY:=40000000
const MAX_PEOPLE:=4096
const MAX_EVENTS:=256
const SUPPORTED:={"guard":"Guard","watch":"Watch guard","police":"Police officer","teacher":"Teacher","builder":"Builder","farmer":"Farmer","hunter":"Hunter","craftsman":"Production craftsman","care_worker":"Care worker","water_collector":"Water collector","hauler":"Hauler","surface_collector":"Surface collector","merchant":"Merchant"}
const INTERESTS:={"guard":"Guard","watch":"Watch guard","police":"Police officer","teacher":"Teacher","builder":"Builder","farmer":"Farmer","hunter":"Hunter","lawyer":"Lawyer","business_owner":"Business owner","leader":"Community leader","scholar":"Scholar","artisan":"Artisan","craftsman":"Production craftsman","care_worker":"Care worker","water_collector":"Water collector","hauler":"Hauler","surface_collector":"Surface collector","merchant":"Merchant"}
var _world
var _owner
var last_day:=0
var start_day:=0
var _records:Dictionary={}
var _shifts:Dictionary={}
var _events:Array=[]
var _plan:Dictionary={}
var _last_plan:Dictionary={}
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
	for role in INTERESTS:
		if role not in ["hauler","surface_collector","merchant"]:roles.append(role)
	roles.sort_custom(func(a,b):
		var av:=_score(entity_id,a);var bv:=_score(entity_id,b)
		return av>bv if av!=bv else a<b)
	# Additional logistics occupation never reorders the historical preference ladder.
	roles.append("hauler");roles.append("surface_collector");roles.append("merchant")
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

## Authorize named work before any construction or production calculation.
## Daily requested headcounts remain maximums, not orders to named citizens.
func _take_small(pool:Array,role:String,count:int)->Array:
	var result:Array=[]
	for i in mini(count,pool.size()):
		var id:=choose(pool,role)
		if id.is_empty():break
		pool.erase(id);result.append(id)
	return result

# Exactly the same independent willingness, continuity bonus and lexical tie
# as choose(); a batch needs each immutable score only once. No role or
# successful worker is inferred from an offer.
func _rank_willing(pool:Array,role:String)->Array[String]:
	var ordered:Array[String]=[]
	if not SUPPORTED.has(role):return ordered
	var values:Dictionary={}
	for id:String in pool:
		if id.is_empty():continue
		var score:=_score(id,role)
		if score<250:continue
		if _records.get(id,{}).get("last_role","")==role:score+=100
		# A prior general education foundation has priority in the named
		# production lane, but never turns an unwilling adult into a worker.
		if role=="craftsman" and _craft_foundations.has(id):score+=2000
		values[id]=score;ordered.append(id)
	ordered.sort_custom(func(a,b):return int(values[a])>int(values[b]) if values[a]!=values[b] else a<b)
	return ordered

func _take(pool:Array,role:String,count:int)->Array:
	var requested:=mini(count,pool.size())
	if requested<8:return _take_small(pool,role,count)
	# All actual workforce pools contain unique string identities. Keep the
	# previous behavior for unexpected direct/noncanonical callers.
	var distinct:Dictionary={}
	for id in pool:
		if not id is String or distinct.has(id):return _take_small(pool,role,count)
		distinct[id]=true
	var result:Array=_rank_willing(pool,role).slice(0,requested)
	for id in result:distinct.erase(id)
	var remaining:Array=[]
	for id in pool:
		if distinct.has(id):remaining.append(id)
	pool.assign(remaining)
	return result

# The preparation phase only removes workers; their role scores and last
# actually worked role do not change until daily work is reconciled. Reuse
# each local role ranking across projects and priority tiers. Other roles
# may already have consumed an ID, which the shared membership set detects.
func _take_workday(available:Dictionary,orders:Dictionary,cursors:Dictionary,role:String,count:int)->Array:
	if count<=0 or available.is_empty():return []
	if not orders.has(role):orders[role]=_rank_willing(available.keys(),role)
	var ordered:Array=orders[role]
	var cursor:=int(cursors.get(role,0))
	var result:Array=[]
	while cursor<ordered.size() and result.size()<count and not available.is_empty():
		var id:String=ordered[cursor];cursor+=1
		if not available.has(id):continue
		available.erase(id);result.append(id)
	cursors[role]=cursor
	return result

func _construction_before(r:Dictionary)->Dictionary:
	var before:={"status":str(r.status),"stage_index":int(r.stage_index),"stage_labor":int(r.stage_labor),"repair_labor":int(r.repair_labor),"repair_count":r.repair_log.size()}
	if Portable.active(r):before["portable_progress"]=Portable.total_work(r)
	elif r.has("delivered_units") and r.status in ["planned","building"]:before["delivery_units"]=int(r.delivered_units)
	return before
func _job_before(j:Dictionary)->Dictionary:
	return {"labor_done":int(j.labor_done),"elapsed_hours":int(j.elapsed_hours)}

func _trip_cost(home:Dictionary,slot:Dictionary,graph)->float:
	var direct:float=_world.distance_m(home.lat,home.lon,slot.lat,slot.lon)
	if graph==null:return direct
	return graph.estimate(home.id,slot.site,direct).get("cost",direct)

# Only exchange already accepted offers in the same role and priority.
# Each person can move once, and neither commute may get longer.
func _shorten_commutes(slots:Array,homes:Dictionary,graph=null)->int:
	var matched:Dictionary={}
	var swaps:=0
	for i in slots.size():
		if matched.has(i):continue
		var a:Dictionary=slots[i]
		var first:String=a.people[a.index]
		var origin:Dictionary=homes[first]
		var old_a:float=_trip_cost(origin,a,graph)
		var best:=-1
		var gain:=0
		for j in range(i+1,mini(i+13,slots.size())):
			if matched.has(j):continue
			var b:Dictionary=slots[j]
			if a.site==b.site:continue
			var other:Dictionary=homes[b.people[b.index]]
			if origin.id==other.id:continue
			var new_a:float=_trip_cost(origin,b,graph)
			if new_a>old_a:continue
			var old_b:float=_trip_cost(other,b,graph)
			var new_b:float=_trip_cost(other,a,graph)
			if new_b>old_b:continue
			var saved:=roundi(old_a+old_b-new_a-new_b)
			if saved>gain:
				gain=saved;best=j
		if best>=0:
			var chosen:Dictionary=slots[best]
			a.people[a.index]=chosen.people[chosen.index]
			chosen.people[chosen.index]=first
			matched[best]=true
			swaps+=1
	return swaps

func _match_sites(jobs:Dictionary,homes:Dictionary,production,prioritized:bool)->void:
	if homes.size()<2:return
	var groups:Dictionary={}
	for job in jobs.values():
		if job.people.is_empty():continue
		var site:String=job.station
		if job.role=="craftsman":site=str(production.job(site).get("station_instance",""))
		if site.is_empty():continue
		var building:Dictionary=_owner.get_instance(site)
		if building.is_empty():continue
		var tier:int=_owner.work_priority(job.station) if prioritized else 1
		var key:="%s:%d"%[job.role,tier]
		if not groups.has(key):groups[key]=[]
		for index in job.people.size():
			if homes.has(job.people[index]):
				groups[key].append({"site":site,"lat":building.lat,"lon":building.lon,"people":job.people,"index":index})
	if not groups.values().any(func(slots):return slots.size()>1):return
	var endpoints:Dictionary={}
	var trips:Array=[]
	for slots in groups.values():
		for slot in slots:
			var id:String=slot.people[slot.index]
			var home:Dictionary=homes[id]
			endpoints[slot.site]=true
			endpoints[home.id]=true
			trips.append({"person":id,"home":home.id,"work":slot.site,"direct":_world.distance_m(home.lat,home.lon,slot.lat,slot.lon)})
	var graph=_owner.commute_graph(endpoints) if endpoints.size()>=3 and _owner.has_method("commute_graph") else null
	# Freeze a single load estimate from all initial named commute offers,
	# including single-position professions. Swaps still preserve every
	# offered role/priority and neither worker may incur a longer estimate.
	if graph!=null and graph.has_method("set_work_demand"):graph.set_work_demand(trips)
	for slots in groups.values():
		if slots.size()>1:_shorten_commutes(slots,homes,graph)

# Transient only during preparation. Saved named offers stay authoritative
# and can resume through the original API without re-evaluating education.
var _preparation_education=null
var _craft_foundations:Dictionary={}
func prepare_educated_workday(day:int,survival,production,farms,education)->bool:
	_preparation_education=education
	var prepared:=prepare_workday(day,survival,production,farms)
	_preparation_education=null
	_craft_foundations.clear()
	return prepared

## Yesterday's recorded occupation is not a permanent assignment.
## A named craftsman whose exact job has ended may help construction when
## no requested crafts are outstanding. Likewise a farmer whose field
## cycle has ended may return between crop seasons. Protect ANY remaining
## paid craft or seasonal farm work rather than guessing that specialty
## workers are expendable. Permanent professions and essential service
## roles still remain outside the supplemental building pool.
func _automatic_idle_role(person:String,production,farms,craft_pending:bool)->bool:
	var previous:Dictionary=_shifts.get(person,{})
	match str(previous.get("role","")):
		"","builder":return true
		"craftsman":
			if craft_pending:return false
			var job:Dictionary=production.job(str(previous.get("station","")))
			return job.get("status","") in ["completed","cancelled"]
		"farmer":
			return farms!=null and farms.active.is_empty() and not _owner.get_instance(str(previous.get("station",""))).is_empty()
	return false

func prepare_workday(day:int,survival,production,farms=null)->bool:
	if _plan.get("day",-1)==day:return apply_workday(day,production)
	if day!=last_day+1 or survival==null or production==null or not survival.synchronized(day-1) or _owner.current_day()!=day-1 or _owner.pending_work() or production.is_tick_pending():return false
	var pool:Array=[]
	var idle:Dictionary={}
	# One pass over current actual recipe requests. A paused batch with no
	# requested workers is not an active staffed duty, but only an exact
	# completed/cancelled previous job can release its former craftsman.
	var ids:Array=production.active_jobs();ids.sort()
	var craft_pending:bool=_owner.automatic_construction and ids.any(func(id):return int(production.job(id).get("workers",0))>0)
	for p in survival.workforce_residents():
		if _adult_at(p,day):
			var person:=str(p.entity_id)
			pool.append(person)
			# Current actual assignments stay protected; the last completed
			# craft/harvest shift alone does not keep an otherwise idle adult
			# from returning to voluntary construction.
			if _owner.automatic_construction and str(p.get("profession","")).is_empty() and _automatic_idle_role(person,production,farms,craft_pending):idle[person]=true
	pool.sort()
	if pool.size()>MAX_DAILY_WORKERS:return false
	var jobs:Dictionary={}
	var available:Dictionary={}
	for id in pool:available[id]=true
	var ranked:bool=available.size()==pool.size()
	var orders:Dictionary={};var cursors:Dictionary={}
	var builds:Array=_owner.list_instances();builds.sort_custom(func(a,b):return str(a.id)<str(b.id))
	# Only actual prior graduation records are considered, and only on a
	# fresh named workday. Interrupted saves retain their existing offers.
	if not ids.is_empty() and _preparation_education!=null and _preparation_education.synchronized(day-1):
		for id in pool:
			if _preparation_education.prior_craft_foundation(str(id),day):_craft_foundations[id]=true
	# With no overrides, retain the original builder-first stable ordering
	# and single pass. Explicit overrides only reorder who gets first offer;
	# willingness and all role/identity checks stay unchanged.
	var prioritized:bool=_owner.has_work_priorities()
	var tiers:Array=[2,1,0] if prioritized else [1]
	# Protect ordinary production duties and a real food/water/care reserve
	# before offering even the default one-worker automatic construction
	# position. Existing manually authorized legacy work stays unchanged.
	var essentials:=0;var craft_remaining:=0
	if ranked and _owner.automatic_construction:
		essentials=mini(pool.size(),maxi(4,ceili(float(pool.size())*.15)))
		var reserve:Dictionary=survival.ration_reserve_view()
		var accessible:Dictionary=_owner.accessible_starter_rations()
		reserve.food+=int(accessible.get("hazelnut",0));reserve.water+=int(accessible.get("rainwater",0))
		if int(reserve.food)<int(reserve.population)*5 or int(reserve.water)<int(reserve.population)*5:essentials=mini(pool.size(),maxi(essentials,ceili(float(pool.size())*.40)))
		if farms!=null and not farms.active.is_empty():essentials=mini(pool.size(),maxi(essentials,ceili(float(pool.size())*.35)))
		for id in ids:craft_remaining+=int(production.job(id).workers)
	for tier in tiers:
		for r in builds:
			if (r.status in ["planned","building","repairing"] or Portable.active(r)) and (int(r.crew)>0 or _owner.automatic_work_requested(r)) and (not prioritized or _owner.work_priority(str(r.id))==tier):
				var requested:=maxi(int(r.crew),1) if _owner.automatic_work_requested(r) else int(r.crew)
				var people:Array=[]
				if ranked and _owner.automatic_construction and r.has("delivered_units") and r.status in ["planned","building"]:
					requested=mini(requested,mini(_owner.automatic_useful_crew(r),maxi(0,available.size()-essentials-craft_remaining)))
					var idle_pool:Array=[]
					for person in available:
						if idle.has(person):idle_pool.append(person)
					people=_take(idle_pool,"builder",requested)
					for person in people:available.erase(person)
				else:people=_take_workday(available,orders,cursors,"builder",requested) if ranked else _take(pool,"builder",requested)
				jobs["builder:"+str(r.id)]={"role":"builder","station":str(r.id),"people":people,"before":_construction_before(r)}
		for id in ids:
			if prioritized and _owner.work_priority(str(id))!=tier:continue
			var j:Dictionary=production.job(id)
			if int(j.workers)<=0:continue
			craft_remaining=maxi(0,craft_remaining-int(j.workers))
			var people:=_take_workday(available,orders,cursors,"craftsman",int(j.workers)) if ranked else _take(pool,"craftsman",int(j.workers))
			jobs["craftsman:"+str(id)]={"role":"craftsman","station":str(id),"people":people,"before":_job_before(j)}
	# Once ordinary requested production and construction duty offers
	# are made, use genuinely idle willing adults for useful paid building
	# shifts. Keep an essential reserve for food/water, clearance, health,
	# school, public safety and active seasonal farming.
	if ranked and _owner.automatic_construction and not available.is_empty():
		essentials=mini(available.size(),essentials)
		var candidates:Dictionary={}
		for person in available:
			if idle.has(person):candidates[person]=true
		var auto_orders:Dictionary={};var auto_cursors:Dictionary={}
		for tier in tiers:
			for r in builds:
				if available.size()<=essentials or candidates.is_empty():break
				if r.get("status") not in ["planned","building"] or not r.has("delivered_units") or (prioritized and _owner.work_priority(str(r.id))!=tier):continue
				var key:="builder:"+str(r.id)
				if not jobs.has(key):continue
				var extra:=mini(available.size()-essentials,maxi(0,_owner.automatic_useful_crew(r)-jobs[key].people.size()))
				var workers:=_take_workday(candidates,auto_orders,auto_cursors,"builder",extra)
				for person in workers:
					available.erase(person)
					jobs[key].people.append(person)
	if ranked and jobs.size()>1 and survival.has_method("registered_locations"):
		_match_sites(jobs,survival.registered_locations(),production,prioritized)
	if ranked:
		var free:Array=[]
		for id in pool:
			if available.has(id):free.append(id)
		pool=free
	var farm_before:Dictionary={}
	if farms!=null:
		for id in farms.active.values():
			var row:Dictionary=farms.rows[id]
			farm_before[id]={"field":str(row.field),"sow_work":int(row.sow_work),"harvest_work":int(row.harvest_work)}
	var farm_pool:=_take(pool.duplicate(),"farmer",pool.size()) if farms!=null else []
	_plan={"day":day,"jobs":jobs,"free":pool,"farm_before":farm_before,"farm_pool":farm_pool,"farm_used":0,"base_done":false,"worked":{},"hunt":[],"hunt_done":false,"hunt_attempt":false,"hunt_before":-1,"hunt_evidence":{},"water_authorized":false,"water_done":false,"water_offered":[],"water_receipts":[]}
	return apply_workday(day,production)

func apply_workday(day:int,production)->bool:
	# Legacy partially completed save had no pre-work authorization. It must
	# finish that one old day using its prior anonymous simulation semantics.
	if int(_plan.get("day",-1))!=day:return true
	if production==null:return false
	var builds:Dictionary={};var jobs:Dictionary={}
	for row in _plan.jobs.values():
		if row.role=="builder":builds[row.station]=row.people.size()
		else:jobs[row.station]=row.people.size()
	return _owner.set_named_workday(day,builds) and production.set_named_workday(day,jobs)

func has_workday(day:int)->bool:return int(_plan.get("day",-1))==day
func farm_capacity(day:int)->int:
	return _plan.farm_pool.size() if int(_plan.get("day",-1))==day else MAX_DAILY_WORKERS
func _base_work(plan:Dictionary,production,farms)->Dictionary:
	var worked:Dictionary={}
	for row in plan.jobs.values():
		var before:Dictionary=row.before
		var actual:=false;var actual_people:Array=row.people
		if row.role=="builder":
			var current:Dictionary=_owner.get_instance(row.station)
			if current.is_empty():return {"ok":false}
			if before.has("portable_progress"):
				actual=Portable.worked_on(current,int(plan.day)) and Portable.work_before(current,int(plan.day))==int(before.portable_progress)
			elif before.status=="repairing":
				actual=int(current.repair_labor)>int(before.repair_labor) or current.repair_log.size()>int(before.repair_count)
			else:
				actual=int(current.stage_index)>int(before.stage_index) or (int(current.stage_index)==int(before.stage_index) and int(current.stage_labor)>int(before.stage_labor))
				if before.has("delivery_units") and int(current.stage_index)==int(before.stage_index):
					var carried:=int(current.get("delivered_units",0))-int(before.delivery_units)
					actual=actual or carried>0
					if carried>0 and current.has("delivery_rows"):
						# A material shortfall/other project may leave fewer
						# genuine deliveries than offered workers. Only the
						# useful named shifts get actual career credit.
						actual_people=row.people.slice(0,ceili(float(carried)/_owner.CARRY_UNITS_PER_SHIFT))
		else:
			if production==null:return {"ok":false}
			var current:Dictionary=production.job(row.station)
			if current.is_empty():return {"ok":false}
			actual=int(current.labor_done)>int(before.labor_done) or int(current.elapsed_hours)>int(before.elapsed_hours)
		if actual:
			if actual_people.is_empty():return {"ok":false}
			for id in actual_people:worked[id]={"role":row.role,"station":row.station}
	var farm_used:=0
	if farms!=null:
		var keys:Array=plan.farm_before.keys();keys.sort()
		for key in keys:
			if not farms.rows.has(key):return {"ok":false}
			var before:Dictionary=plan.farm_before[key];var current:Dictionary=farms.rows[key]
			if before.field!=current.field:return {"ok":false}
			var sow:=int(current.sow_work)-int(before.sow_work);var harvest:=int(current.harvest_work)-int(before.harvest_work)
			if sow<0 or harvest<0:return {"ok":false}
			var n:=ceili(float(sow)/FarmRules.SOW_TILES_PER_WORKER)+ceili(float(harvest)/FarmRules.HARVEST_TILES_PER_WORKER)
			if farm_used+n>plan.farm_pool.size():return {"ok":false}
			for i in n:
				var id:String=plan.farm_pool[farm_used+i]
				worked[id]={"role":"farmer","station":str(before.field)}
			farm_used+=n
		if farm_used!=int(farms.crew_spent_today):return {"ok":false}
	elif not plan.farm_before.is_empty():return {"ok":false}
	return {"ok":true,"worked":worked,"farm_used":farm_used}

func finish_base_work(day:int,production,farms=null)->bool:
	if int(_plan.get("day",-1))!=day:return true
	if bool(_plan.base_done):return true
	if _owner.current_day()!=day or _owner.pending_work() or production==null or production.is_tick_pending() or (farms!=null and not farms.synchronized(day)):return false
	var actual:=_base_work(_plan,production,farms)
	if not actual.ok:return false
	_plan.worked=actual.worked;_plan.farm_used=actual.farm_used;_plan.base_done=true
	return true

func authorize_hunt(day:int,hunt_state:Dictionary={})->bool:
	if int(_plan.get("day",-1))!=day:return true
	if not bool(_plan.base_done):return false
	if bool(_plan.hunt_done):return bool(_plan.hunt_attempt)
	if int(_plan.hunt_before)<0 and not hunt_state.is_empty():
		if not _whole(hunt_state.get("attempts"),0,MAX_DAY) or not _whole(hunt_state.get("last_day"),0,day-1):return false
		_plan.hunt_before=int(hunt_state.attempts)
	if not _plan.hunt.is_empty():return _plan.hunt.size()==2
	var pool:Array=_plan.free.duplicate()
	for i in int(_plan.farm_used):pool.erase(_plan.farm_pool[i])
	_plan.hunt=_take(pool,"hunter",2)
	return _plan.hunt.size()==2

func record_hunt(day:int,attempted:bool,hunt_state:Dictionary={})->bool:
	if int(_plan.get("day",-1))!=day:return true
	if not bool(_plan.base_done):return false
	if bool(_plan.hunt_done):return bool(_plan.hunt_attempt)==attempted
	if attempted:
		if _plan.hunt.size()!=2 or int(_plan.hunt_before)<0 or hunt_state.get("attempts")!=int(_plan.hunt_before)+1 or hunt_state.get("last_day")!=day or not hunt_state.get("records") is Dictionary:return false
		var prey:="";var claims:Array=[]
		for id in hunt_state.records:
			var row:Dictionary=hunt_state.records[id]
			if int(row.day)!=day:continue
			if not prey.is_empty() or int(row.crew)!=2:return false
			prey=str(id);claims=row.claim_ids.duplicate()
		_plan.hunt_evidence={"attempts":int(hunt_state.attempts),"last_day":day,"prey":prey,"claims":claims}
	elif int(_plan.hunt_before)>=0 and not hunt_state.is_empty() and int(hunt_state.get("attempts",-1))!=int(_plan.hunt_before):return false
	_plan.hunt_done=true;_plan.hunt_attempt=attempted
	if attempted:
		for id in _plan.hunt:_plan.worked[id]={"role":"hunter","station":"wilderness:%d"%day}
	return true

## Water collection is offered only after named construction, craft, crop
## and hunting work; unused offers never reserve a shift or earn a salary.
func authorize_water(day:int,limit:int=MAX_WATER_WORKERS)->Array:
	if int(_plan.get("day",-1))!=day or not bool(_plan.base_done) or not bool(_plan.hunt_done) or limit<0 or limit>MAX_WATER_WORKERS:return []
	if bool(_plan.water_authorized):return _plan.water_offered.duplicate()
	var pool:Array=_plan.free.duplicate()
	for i in int(_plan.farm_used):pool.erase(_plan.farm_pool[i])
	if bool(_plan.hunt_attempt):
		for id in _plan.hunt:pool.erase(id)
	_plan.water_offered=_take(pool,"water_collector",limit);_plan.water_authorized=true
	return _plan.water_offered.duplicate()

func _water_receipts(day:int,offered:Array,water_service)->Variant:
	if water_service==null:return [] if offered.is_empty() else null
	if int(water_service.staffed_day)!=day:return null
	var rows:Array=water_service.staffed_assignments(day)
	if rows.size()>offered.size() or rows.size()>MAX_WATER_WORKERS:return null
	var out:Array=[];var index:=-1;var receipts:Dictionary={}
	for r in rows:
		if not r is Dictionary or r.size()!=4 or not r.get("entity_id") is String or not r.get("building_id") is String or not r.get("receipt_id") is String or not _whole(r.get("units"),1,MAX_WATER_TRANSFER) or receipts.has(r.receipt_id):return null
		var next_index:=offered.find(r.entity_id)
		if next_index<=index:return null
		index=next_index;receipts[r.receipt_id]=true
		var proof:Dictionary=water_service.staffed_receipt(r.receipt_id)
		if proof.get("day")!=day or proof.get("entity_id")!=r.entity_id or proof.get("building_id")!=r.building_id or proof.get("units")!=r.units or proof.get("receipt_id")!=r.receipt_id:return null
		out.append({"entity_id":r.entity_id,"building_id":r.building_id,"units":int(r.units),"receipt_id":r.receipt_id})
	return out

func record_water(day:int,water_service)->bool:
	if int(_plan.get("day",-1))!=day:return true
	if not bool(_plan.base_done) or not bool(_plan.hunt_done) or not bool(_plan.water_authorized):return false
	var evidence:Variant=_water_receipts(day,_plan.water_offered,water_service)
	if evidence==null:return false
	if bool(_plan.water_done):return evidence==_plan.water_receipts
	for r in evidence:
		if _plan.worked.has(r.entity_id):return false
	_plan.water_receipts=evidence;_plan.water_done=true
	for r in evidence:_plan.worked[r.entity_id]={"role":"water_collector","station":r.building_id}
	return true

# Presence of a named and actually reconciled shift is authoritative;
# visual locations/actions never grant stock, labor or a profession.
func construction_visual_assignments(day:int)->Dictionary:
	var result:Dictionary={}
	if int(_last_plan.get("day",-1))!=day or not bool(_last_plan.get("base_done",false)):return result
	for job in _last_plan.jobs.values():
		if job.role!="builder":continue
		var site:Dictionary=_owner.get_instance(str(job.station))
		if site.is_empty() or site.status=="cancelled":continue
		var action:="repair" if job.before.status=="repairing" else "build"
		if job.before.has("delivery_units") and int(site.stage_index)==int(job.before.stage_index) and int(site.get("delivered_units",0))>int(job.before.delivery_units):action="collect"
		var source:Array=_owner.construction_delivery_point(str(job.station),day) if action=="collect" else []
		var actual_routes:Array=_owner.construction_delivery_routes(str(job.station),day) if action=="collect" else []
		var route_cursor:=0;var route_used:=0
		for id in job.people:
			if _last_plan.worked.get(id,{}).get("station","")!=job.station or _shifts.get(id,{})!=_last_plan.worked[id]:continue
			var view:={"day":day,"site":[float(site.lat),float(site.lon)],"action":action,"site_open":site.status in ["planned","building","repairing"],"radius":maxf(1.0,_owner._record_radius(site)+0.85)}
			if actual_routes.is_empty():
				if source.size()==2:view["source"]=source.duplicate()
			else:
				var capacity:int=_owner.CARRY_UNITS_PER_SHIFT
				var routes:Array=[]
				while capacity>0 and route_cursor<actual_routes.size():
					var actual:Dictionary=actual_routes[route_cursor]
					var n:=mini(capacity,int(actual.units)-route_used)
					if n>0:
						var leg:=actual.duplicate(true);leg.units=n;routes.append(leg)
					capacity-=n;route_used+=n
					if route_used>=int(actual.units):route_cursor+=1;route_used=0
				if not routes.is_empty():
					view["routes"]=routes
					# The first leg is a real committed source. Rendering may
					# cycle later legs but cannot invent untraveled sources.
					view["source"]=routes[0].source.duplicate()
			result[id]=view
	var storage:Dictionary=_owner.starter_delivery_assignments(day)
	for id in storage:
		if not result.has(id):result[id]=storage[id]
	return result

func occupied_work_ids(day:int)->Array:
	var out:Array=[]
	if int(_plan.get("day",-1))!=day:return out
	for row in _plan.jobs.values():out.append_array(row.people)
	for i in int(_plan.farm_used):out.append(_plan.farm_pool[i])
	if bool(_plan.hunt_attempt):out.append_array(_plan.hunt)
	for r in _plan.water_receipts:out.append(r.entity_id)
	out.sort();return out

## Logistics is offered after all earlier paid/duty allocations. The caller
## supplies occupied/excluded identities; this owner independently validates adulthood,
## willingness, current workday and deterministic continuity preference.
func haul_candidates(day:int,blocked:Array,survival,education=null,limit:int=MAX_HAUL_WORKERS)->Array:
	return _local_candidates(day,blocked,survival,education,limit,"hauler",MAX_HAUL_WORKERS)
func surface_candidates(day:int,blocked:Array,survival,education=null,limit:int=MAX_SURFACE_WORKERS)->Array:
	return _local_candidates(day,blocked,survival,education,limit,"surface_collector",MAX_SURFACE_WORKERS)
func _local_candidates(day:int,blocked:Array,survival,education,limit:int,role:String,maximum:int)->Array:
	if survival==null or day!=last_day+1 or day!=_owner.current_day() or _owner.pending_work() or not (survival.synchronized(day-1) or survival.synchronized(day)) or limit<0 or limit>maximum or blocked.size()>MAX_PEOPLE:return []
	if _plan.get("day",-1)==day and (not bool(_plan.base_done) or not bool(_plan.hunt_done) or not bool(_plan.water_done)):return []
	var occupied:Dictionary={}
	for id in occupied_work_ids(day):occupied[id]=true
	for id in blocked:occupied[str(id)]=true
	var pool:Array=[];var seen:Dictionary={}
	var workforce:Array=survival.workforce_residents()
	if workforce.size()>MAX_DAILY_WORKERS:return []
	for c in workforce:
		var id:String=str(c.get("entity_id","")) if c is Dictionary else str(c)
		if not c is Dictionary or not _adult_at(c,day) or occupied.has(id) or seen.has(id) or not willing(id,role,education):continue
		seen[id]=true;pool.append(id)
	pool.sort()
	return _take(pool,role,limit)

func _haul_rows(haul,day:int)->Variant:
	if haul==null:return []
	if not haul.has_method("daily_assignments") or not haul.has_method("proof"):return null
	var rows:Variant=haul.daily_assignments(day)
	var historical:=int(haul.last_day)!=day
	if historical:
		if not haul.has_method("lifetime_assignments"):return null
		var history:Variant=haul.lifetime_assignments()
		if not history is Array or history.size()>32768:return null
		rows=[]
		for prior in history:
			if prior is Dictionary and prior.get("day")==day:rows.append(prior)
	if not rows is Array or rows.size()>MAX_HAUL_WORKERS:return null
	var seen:Dictionary={};var checked:Array=[]
	for row in rows:
		if not row is Dictionary or row.size()!=4 or not row.get("entity_id") is String or row.entity_id.is_empty() or seen.has(row.entity_id) or not row.get("station") is String or not _whole(row.get("day"),day,day) or row.get("action") not in ["assemble","haul cargo","return cargo"]:return null
		var prefix:="CARRIER-" if row.action=="assemble" else "HAUL-"
		var station:String=row.station
		if not station.begins_with(prefix) or station.length()!=prefix.length()+8 or not station.substr(prefix.length()).is_valid_int() or int(station.substr(prefix.length()))<=0:return null
		var proof:Variant=row if historical else haul.proof(row.entity_id,day)
		if not proof is Dictionary or proof.size()!=4 or proof.get("entity_id")!=row.entity_id or proof.get("station")!=row.station or proof.get("action")!=row.action or proof.get("day")!=day:return null
		seen[row.entity_id]=true;checked.append(row)
	return checked

func _surface_rows(surface,day:int)->Variant:
	if surface==null:return []
	if not surface.has_method("daily_assignments") or not surface.has_method("proof"):return null
	var rows:Variant=surface.daily_assignments(day)
	if not rows is Array or rows.size()>MAX_SURFACE_WORKERS:return null
	var seen:Dictionary={}
	for row in rows:
		if not row is Dictionary or row.size()!=8 or not row.get("entity_id") is String or row.entity_id.is_empty() or seen.has(row.entity_id) or not row.get("station") is String or not _whole(row.get("day"),day,day) or not _whole(row.get("units"),1,4) or not row.get("source_id") is String or not row.get("resource_id") is String or not row.get("request_id") is String or not row.get("receipt_id") is String:return null
		var building:Dictionary=_owner.get_instance(row.station)
		if building.is_empty() or surface.proof(row.entity_id,day)!=row:return null
		if Forage.admitted(_owner,building):
			if int(row.units)>(4 if Forage.mode(str(building.definition_id))=="seed" else 2):return null
		elif _owner.definition(str(building.definition_id)).get("role")!="surface_collection" or int(row.units)>2:return null
		seen[row.entity_id]=true
	return rows

func synchronized(day:int)->bool:return last_day==day
func last_profession(id:String)->String:return str(SUPPORTED.get(_records.get(id,{}).get("last_role",""),""))
# Compact historical evidence for a deceased citizen. Do not claim an
# aspiration, current assignment, or a role from after the requested date.
func last_profession_record(id:String,through_day:int)->Dictionary:
	var record:Dictionary=_records.get(id,{})
	var day:=int(record.get("last_day",-1));var name:=str(SUPPORTED.get(record.get("last_role",""),""))
	return {"name":name,"day":day} if not name.is_empty() and day>=0 and day<=through_day else {}


func _actual_shifts(education,safety,civic=null,named:Dictionary={},haul=null,day:int=0,hygiene=null,surface=null,market=null)->Dictionary:
	var out:Dictionary=named.duplicate(true)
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
	for care_owner in [civic,hygiene]:
		if care_owner==null:continue
		for row in care_owner.staff_assignments():
			var id:String=str(row.entity_id)
			if out.has(id) or str(row.role)!="care_worker":return {"ok":false}
			out[id]={"role":"care_worker","station":str(row.station)}
	var haul_rows:Variant=_haul_rows(haul,day)
	if haul_rows==null:return {"ok":false}
	for row in haul_rows:
		var id:String=row.entity_id
		if out.has(id):return {"ok":false}
		out[id]={"role":"hauler","station":str(row.station)}
	var surface_rows:Variant=_surface_rows(surface,day)
	if surface_rows==null:return {"ok":false}
	for row in surface_rows:
		var id:String=row.entity_id
		if out.has(id):return {"ok":false}
		out[id]={"role":"surface_collector","station":str(row.station)}
	if market!=null:
		var rows:Variant=market.staff_assignments(day)
		if not rows is Array or rows.size()>8:return {"ok":false}
		for row in rows:
			if not row is Dictionary or not row.get("entity_id") is String or not row.get("station") is String or row.get("role")!="merchant" or out.has(row.entity_id):return {"ok":false}
			out[row.entity_id]={"role":"merchant","station":str(row.station)}
	return {"ok":true,"shifts":out}

func _people(survival)->Dictionary:
	var out:Dictionary={}
	if survival!=null:
		for p in survival.all_residents():out[str(p.entity_id)]=p
	return out

# Ordinary daily work already supplies exact independently authorized
# shifts. Resolve only those identities; restore still validates all
# historical career records against the complete lifetime registry.
func _daily_people(survival,ids:Array)->Dictionary:
	var out:Dictionary={}
	if survival.has_method("career_identity") and survival.has_method("lifetime_resident_count"):
		if int(survival.lifetime_resident_count())>MAX_PEOPLE:return {"ok":false,"people":{}}
		for id in ids:
			var row:Dictionary=survival.career_identity(str(id))
			if not row.is_empty():out[str(id)]=row
	else:
		# Retain compatibility with existing explicit fixture/adapter owners.
		out=_people(survival)
		if out.size()>MAX_PEOPLE:return {"ok":false,"people":{}}
	return {"ok":true,"people":out}

func _adult_at(p:Dictionary,day:int)->bool:
	return int(p.joined_day)<day and day-int(p.birth_day)>=18*365 and (int(p.death_day)<0 or int(p.death_day)>=day)

func _event(p:Dictionary,id:String,role:String,day:int)->Dictionary:
	return {"key":"career:%s:%d"%[id,day],"day":day,"kind":"event","entity_id":id,"name":str(p.display_name),"role":role,"text":"%s chose and worked a shift as %s."%[str(p.display_name),SUPPORTED[role]]}

func advance_day(day:int,survival,education,safety,civic=null,haul=null,hygiene=null,surface=null,market=null)->Dictionary:
	if day==last_day:
		if hygiene!=null or surface!=null or market!=null:
			var actual_replay:=_actual_shifts(education,safety,civic,_last_plan.get("worked",{}),haul,day,hygiene,surface,market)
			if not actual_replay.ok or actual_replay.shifts!=_shifts:return {"ok":false,"reason":"Conflicting repeated comfort staff shifts."}
		if haul!=null:
			var rows:Variant=_haul_rows(haul,day)
			if rows==null:return {"ok":false,"reason":"Invalid repeated haul proof."}
			var replay:Dictionary={}
			for row in rows:replay[row.entity_id]={"role":"hauler","station":row.station}
			var prior:Dictionary={}
			for id in _shifts:
				if _shifts[id].role=="hauler":prior[id]=_shifts[id]
			if prior!=replay:return {"ok":false,"reason":"Conflicting repeated haul shift."}
		return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or _owner==null or _owner.current_day()!=day or _owner.pending_work() or not (survival.synchronized(day-1) or survival.synchronized(day)):return {"ok":false,"reason":"Careers require a completed day boundary."}
	if education!=null and not education.synchronized(day) or safety!=null and not safety.synchronized(day) or civic!=null and not civic.synchronized(day) or haul!=null and int(haul.last_day)!=day or hygiene!=null and not hygiene.synchronized(day) or surface!=null and not surface.synchronized(day) or market!=null and not market.synchronized(day):return {"ok":false,"reason":"Careers wait for actual work-owner shifts."}
	var named:Dictionary={}
	if int(_plan.get("day",-1))==day:
		if not bool(_plan.base_done) or not bool(_plan.hunt_done) or not bool(_plan.water_done):return {"ok":false,"reason":"Named workday remains unfinished."}
		named=_plan.worked
	var actual:=_actual_shifts(education,safety,civic,named,haul,day,hygiene,surface,market)
	if not actual.ok:return {"ok":false,"reason":"Overlapping/invalid citizen shifts."}
	var shifts:Dictionary=actual.shifts
	var ids:=shifts.keys();ids.sort()
	var evidence:=_daily_people(survival,ids)
	if not evidence.ok:return {"ok":false,"reason":"Citizen career limit exceeded."}
	var people:Dictionary=evidence.people
	for id in ids:
		var shift:Dictionary=shifts[id]
		if not people.has(id) or not _adult_at(people[id],day) or not willing(id,shift.role,education) or (shift.role in ["hauler","surface_collector","merchant"] and id in occupied_work_ids(day)):return {"ok":false,"reason":"Invalid or unwilling actual career placement "+id}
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
	_last_plan=_plan.duplicate(true) if int(_plan.get("day",-1))==day else {}
	return {"ok":true,"day":day,"events":events}

func profile(entity_id:String)->Dictionary:
	var ranked:=preferences(entity_id)
	var interests:Array=[]
	for role in ranked:interests.append({"role":role,"name":INTERESTS[role],"implemented":SUPPORTED.has(role),"willing":willing(entity_id,role)})
	var record:Dictionary=_records.get(entity_id,{})
	var shift:Dictionary=_shifts.get(entity_id,{})
	var current:=str(SUPPORTED.get(shift.get("role",""),""))
	if shift.get("role")=="surface_collector":
		var building:Dictionary=_owner.get_instance(str(shift.get("station","")))
		if Forage.admitted(_owner,building):current=Forage.profession(str(building.definition_id))
	return {"entity_id":entity_id,"interests":interests,"preferred":INTERESTS[ranked[0]],"current_role":current,"last_profession":last_profession(entity_id),"last_work_day":int(record.get("last_day",0)),"work_history":record.get("roles",{}).duplicate(true),"current_station":str(shift.get("station",""))}

# Bounded selected-job display; only actual reconciled craft shifts.
func station_worker_names(job_id:String,survival,day:int,limit:int=16)->Array:
	if job_id.is_empty() or day!=last_day or survival==null or limit<1 or limit>32:return []
	var names:Array=[]
	for id in _shifts:
		var row:Dictionary=_shifts[id]
		if row.get("role")!="craftsman" or row.get("station")!=job_id:continue
		var person:Dictionary=survival.resident_profile(str(id))
		if not person.is_empty():names.append(str(person.get("display_name","Citizen")))
		if names.size()>=limit:break
	return names

func workplace_specialty(entity_id:String,production)->Dictionary:
	var shift:Dictionary=_shifts.get(entity_id,{})
	if shift.get("role")!="craftsman" or production==null:return {}
	var job:Dictionary=production.job(str(shift.station))
	if job.is_empty():return {}
	var recipe:Dictionary=production.recipe(str(job.recipe_id))
	var building:Dictionary=_owner.get_instance(str(job.station_instance))
	var definition:Dictionary=_owner.definition(str(building.get("definition_id","")))
	var physical_id:=str(building.get("definition_id",""))
	# A real job at the exact paid Industrial alias shares the canonical
	# kiln recipe but not its physical ID. Display only its verified
	# specialty; assignment and ordinary craftsman role stay unchanged.
	var mapped_glass:=Glass.has(physical_id) and Glass.matches(definition) and Glass.accepts(recipe) and str(job.get("station_type",""))==Glass.STATION and str(job.get("recipe_id",""))==Glass.RECIPE
	var mapped_tool:=WoodTool.has(physical_id) and WoodTool.matches(definition) and WoodTool.accepts(recipe) and str(job.get("station_type",""))==WoodTool.STATION and str(job.get("recipe_id",""))==WoodTool.RECIPE
	var mapped_tub:=WoodTub.has(physical_id) and WoodTub.matches(definition) and WoodTub.accepts(recipe) and str(job.get("station_type",""))==WoodTub.STATION and str(job.get("recipe_id",""))==WoodTub.RECIPE
	var mapped_cobbler:=Cobbler.has(physical_id) and Cobbler.matches(definition) and Cobbler.accepts(recipe) and str(job.get("station_type",""))==Cobbler.STATION and str(job.get("recipe_id",""))==Cobbler.RECIPE
	var mapped_tailor:=Tailor.has(physical_id) and Tailor.matches(definition) and Tailor.accepts(recipe) and str(job.get("station_type",""))==Tailor.STATION
	var mapped_manual:=ManualWorkshops.has(physical_id) and ManualWorkshops.matches(definition) and ManualWorkshops.accepts(physical_id,recipe) and str(job.get("station_type",""))==ManualWorkshops.station(physical_id)
	var specialty:=Industry.profession(physical_id) if str(recipe.get("workstation",""))==physical_id or mapped_glass or mapped_tool or mapped_tub or mapped_cobbler or mapped_tailor or mapped_manual else ""
	return {"job_id":str(job.id),"recipe_id":str(job.recipe_id),"recipe_name":str(recipe.get("name",job.recipe_id)),"station_id":str(job.station_instance),"station_name":str(definition.get("name",job.station_instance)),"specialty_title":specialty}
# Aggregate read path used by the staffing view; no named shift map copy.
func current_role_counts()->Dictionary:
	var counts:Dictionary={}
	for role in SUPPORTED:counts[role]=0
	for s in _shifts.values():counts[s.role]+=1
	return counts

func current_craft_foundation_shifts(education,day:int)->int:
	if education==null or day!=last_day or not education.synchronized(day):return 0
	var count:=0
	for id in _shifts:
		if _shifts[id].role=="craftsman" and education.prior_craft_foundation(str(id),day):count+=1
	return count

func view()->Dictionary:
	var counts:=current_role_counts()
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

func snapshot()->Dictionary:
	var schema:=SCHEMA
	for r in _records.values():
		if r.roles.has("merchant"):schema=MARKET_SCHEMA;break
		if r.roles.has("surface_collector"):schema=maxi(schema,SURFACE_SCHEMA)
		if r.roles.has("hauler"):schema=maxi(schema,HAUL_SCHEMA)
	return {"schema":schema,"start_day":start_day,"last_day":last_day,"records":_records.duplicate(true),"shifts":_shifts.duplicate(true),"events":_events.duplicate(true),"plan":_plan.duplicate(true),"last_plan":_last_plan.duplicate(true)}

func restore(raw,completed_day:int,survival,education=null,safety=null,civic=null,production=null,farms=null,hunt_state:Dictionary={},water_service=null,haul=null,hygiene=null,surface=null,market=null)->bool:
	if raw==null or raw=={}:
		if market!=null and not market.lifetime_assignments().is_empty():return false
		if hygiene!=null and not hygiene.expected_reservation_ids().is_empty():return false
		if surface!=null and not surface.lifetime_assignments().is_empty():return false
		# Pre-career saves never had a named haul service. Do not silently
		# erase actual recorded logistics work from a malformed new save.
		if haul!=null and haul.has_method("lifetime_assignments") and not haul.lifetime_assignments().is_empty():return false
		start_day=completed_day;last_day=completed_day;_records={};_shifts={};_events=[];_plan={};_last_plan={};return true
	if raw is Dictionary and raw.get("schema")==1 and raw.size()==6:
		raw=raw.duplicate(true);raw.schema=SCHEMA;raw.plan={};raw.last_plan={}
	if raw is Dictionary and raw.get("schema")==2 and raw.size()==8:
		raw=raw.duplicate(true);raw.schema=SCHEMA
		for key in ["plan","last_plan"]:
			if not raw.get(key) is Dictionary:return false
			var p:Dictionary=raw[key]
			if p.is_empty():continue
			if p.size()!=13 or not _whole(p.get("day"),1,MAX_DAY) or not _whole(raw.get("last_day"),0,MAX_DAY):return false
			var completed:=int(p.day)<=int(raw.last_day)
			p.water_authorized=completed;p.water_done=completed;p.water_offered=[];p.water_receipts=[]
	if not raw is Dictionary or raw.size()!=8 or not _whole(raw.get("schema"),SCHEMA,MARKET_SCHEMA) or not _whole(raw.get("start_day"),0,completed_day) or not _whole(raw.get("last_day"),int(raw.start_day),completed_day):return false
	var first:=int(raw.start_day);var final_day:=int(raw.last_day)
	if final_day<completed_day-1 or not raw.get("records") is Dictionary or raw.records.size()>MAX_PEOPLE or not raw.get("shifts") is Dictionary or not raw.get("events") is Array or raw.events.size()>MAX_EVENTS:return false
	var people:=_people(survival)
	if people.size()>MAX_PEOPLE:return false
	if not raw.get("plan") is Dictionary or not raw.get("last_plan") is Dictionary:return false
	if not _validate_plan(raw.plan,people,final_day,completed_day,production,farms,hunt_state,water_service) or not _validate_plan(raw.last_plan,people,final_day,completed_day,production,farms,hunt_state,water_service):return false
	if not raw.plan.is_empty() and int(raw.plan.day)<final_day or not raw.last_plan.is_empty() and int(raw.last_plan.day)!=final_day:return false
	if not raw.plan.is_empty() and int(raw.plan.day)==final_day and raw.plan!=raw.last_plan:return false
	var normalized:Dictionary={}
	for id in raw.records:
		var r=raw.records[id]
		if not people.has(id) or not r is Dictionary or r.size()!=4 or not SUPPORTED.has(r.get("last_role")) or not _whole(r.get("first_day"),first+1,final_day) or not _whole(r.get("last_day"),int(r.first_day),final_day) or not _adult_at(people[id],int(r.first_day)) or not _adult_at(people[id],int(r.last_day)):return false
		if not r.get("roles") is Dictionary or r.roles.is_empty() or not r.roles.has(r.last_role):return false
		var total:=0;var min_day:=final_day;var max_day:=0;var roles:Dictionary={}
		for role in r.roles:
			var rr=r.roles[role]
			if role=="hauler" and (int(raw.schema)<HAUL_SCHEMA or haul==null):return false
			if role=="surface_collector" and (int(raw.schema)<SURFACE_SCHEMA or surface==null):return false
			if role=="merchant" and (int(raw.schema)!=MARKET_SCHEMA or market==null):return false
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
	if final_day>first and (education==null or education.synchronized(final_day)) and (safety==null or safety.synchronized(final_day)) and (civic==null or civic.synchronized(final_day)) and (hygiene==null or hygiene.synchronized(final_day)) and (surface==null or surface.last_day in [final_day,final_day+1]) and (market==null or market.last_day in [final_day,final_day+1]):
		var actual:=_actual_shifts(education,safety,civic,raw.last_plan.get("worked",{}),haul,final_day,hygiene,surface,market)
		if not actual.ok or actual.shifts!=shifts:return false
	if not _validate_haul_history(haul,normalized,people,first,final_day,int(raw.schema)) or not _validate_surface_history(surface,haul,normalized,people,first,final_day,int(raw.schema)) or not _validate_market_history(market,haul,surface,normalized,people,first,final_day,int(raw.schema)):return false
	var events:Array=[];var prior_day:=first;var prior_id:=""
	for e in raw.events:
		if not e is Dictionary or not _whole(e.get("day"),first+1,final_day) or not e.get("entity_id") is String or not normalized.has(e.entity_id) or not SUPPORTED.has(e.get("role")) or not normalized[e.entity_id].roles.has(e.role):return false
		var d:=int(e.day);var rr:Dictionary=normalized[e.entity_id].roles[e.role]
		if d<int(rr.first) or d>int(rr.last) or not _adult_at(people[e.entity_id],d) or d<prior_day or (d==prior_day and str(e.entity_id)<=prior_id):return false
		var expected:=_event(people[e.entity_id],e.entity_id,e.role,d)
		if e.get("key")!=expected.key or e.get("kind")!=expected.kind or e.get("text")!=expected.text or e.get("name")!=expected.name:return false
		events.append(expected);prior_day=d;prior_id=e.entity_id
	start_day=first;last_day=final_day;_records=normalized;_shifts=shifts;_events=events;_plan=_normalize_plan(raw.plan);_last_plan=_normalize_plan(raw.last_plan)
	return true

## Exact historical shift counts are derived from the haul owner, not from
## career/wage claims. This is checked on load, not on each game tick.
func _validate_haul_history(haul,records:Dictionary,people:Dictionary,first:int,final_day:int,schema:int)->bool:
	var claimed:Dictionary={}
	for id in records:
		if records[id].roles.has("hauler"):claimed[id]=records[id].roles.hauler
	if haul==null:return claimed.is_empty() and schema!=HAUL_SCHEMA
	if not haul.has_method("lifetime_assignments"):return claimed.is_empty() and schema!=HAUL_SCHEMA and _haul_rows(haul,final_day)==[]
	var rows:Variant=haul.lifetime_assignments()
	if not rows is Array or rows.size()>32768:return false
	var actual:Dictionary={};var seen:Dictionary={}
	for r in rows:
		if not r is Dictionary or not _whole(r.get("day"),1,MAX_DAY) or not r.get("entity_id") is String:return false
		var day:=int(r.day);var id:String=r.entity_id
		if day<=first:return false
		if day>final_day:continue
		if not people.has(id) or not _adult_at(people[id],day) or not willing(id,"hauler"):return false
		var key:=str(day)+":"+id
		if seen.has(key):return false
		seen[key]=true
		var stat:Dictionary=actual.get(id,{"first":day,"last":day,"days":0})
		stat.first=mini(int(stat.first),day);stat.last=maxi(int(stat.last),day);stat.days+=1;actual[id]=stat
	return actual==claimed and (schema>=SURFACE_SCHEMA or (schema==HAUL_SCHEMA)==(not claimed.is_empty()))

func _validate_surface_history(surface,haul,records:Dictionary,people:Dictionary,first:int,final_day:int,schema:int)->bool:
	var claimed:Dictionary={}
	for id in records:
		if records[id].roles.has("surface_collector"):claimed[id]=records[id].roles.surface_collector
	if surface==null:return claimed.is_empty() and schema!=SURFACE_SCHEMA
	var rows:Variant=surface.lifetime_assignments()
	if not rows is Array or rows.size()>16384:return false
	var actual:Dictionary={};var seen:Dictionary={}
	if haul!=null and haul.has_method("lifetime_assignments"):
		for r in haul.lifetime_assignments():
			if r is Dictionary:seen[str(r.get("day"))+":"+str(r.get("entity_id"))]=true
	for r in rows:
		if not r is Dictionary or not _whole(r.get("day"),1,MAX_DAY) or not r.get("entity_id") is String:return false
		var day:=int(r.day);var id:String=r.entity_id
		if day<=first:return false
		if not people.has(id) or not _adult_at(people[id],day) or not willing(id,"surface_collector") or surface.proof(id,day)!=r:return false
		var key:=str(day)+":"+id
		if seen.has(key):return false
		seen[key]=true
		if day>final_day:continue
		var stat:Dictionary=actual.get(id,{"first":day,"last":day,"days":0})
		stat.last=maxi(int(stat.last),day);stat.first=mini(int(stat.first),day);stat.days+=1;actual[id]=stat
	return actual==claimed and (schema==MARKET_SCHEMA or (schema==SURFACE_SCHEMA)==(not claimed.is_empty()))

func _validate_market_history(market,haul,surface,records:Dictionary,people:Dictionary,first:int,final_day:int,schema:int)->bool:
	var claimed:Dictionary={}
	for id in records:
		if records[id].roles.has("merchant"):claimed[id]=records[id].roles.merchant
	if market==null:return claimed.is_empty() and schema!=MARKET_SCHEMA
	var seen:Dictionary={}
	for prior in [haul,surface]:
		if prior==null or not prior.has_method("lifetime_assignments"):continue
		for row in prior.lifetime_assignments():
			if row is Dictionary:seen[str(row.get("day"))+":"+str(row.get("entity_id"))]=true
	for row in market.lifetime_participants(final_day):
		var key:=str(row.day)+":"+str(row.entity_id)
		if seen.has(key):return false
		seen[key]=true
	var actual:Variant=market.lifetime_assignments(final_day)
	if not actual is Dictionary or actual.size()>MAX_PEOPLE:return false
	for id in actual:
		var row:Dictionary=actual[id]
		if not people.has(id) or not willing(id,"merchant") or not _whole(row.get("first"),first+1,final_day) or not _whole(row.get("last"),int(row.first),final_day) or not _whole(row.get("days"),1,int(row.last)-int(row.first)+1) or not _adult_at(people[id],int(row.first)) or not _adult_at(people[id],int(row.last)):return false
	return actual==claimed and (schema==MARKET_SCHEMA)==(not claimed.is_empty())

func _normalize_plan(p:Dictionary)->Dictionary:
	if p.is_empty():return {}
	var out:=p.duplicate(true)
	out.day=int(out.day);out.farm_used=int(out.farm_used);out.hunt_before=int(out.hunt_before)
	if not out.hunt_evidence.is_empty():out.hunt_evidence.attempts=int(out.hunt_evidence.attempts);out.hunt_evidence.last_day=int(out.hunt_evidence.last_day)
	for r in out.water_receipts:r.units=int(r.units)
	for row in out.jobs.values():
		for field in row.before:
			if field!="status":row.before[field]=int(row.before[field])
	for row in out.farm_before.values():
		row.sow_work=int(row.sow_work);row.harvest_work=int(row.harvest_work)
	return out

func _validate_plan(p:Dictionary,people:Dictionary,final_day:int,completed_day:int,production,farms,hunt_state:Dictionary,water_service)->bool:
	if p.is_empty():return true
	if p.size()!=17 or not _whole(p.get("day"),maxi(1,final_day),completed_day+1) or not p.get("jobs") is Dictionary or p.jobs.size()>3072 or not p.get("free") is Array or not p.get("farm_before") is Dictionary or p.farm_before.size()>1024 or not p.get("farm_pool") is Array or not _whole(p.get("farm_used"),0,p.farm_pool.size()) or not p.get("base_done") is bool or not p.get("worked") is Dictionary or not p.get("hunt") is Array or p.hunt.size()>2 or not p.get("hunt_done") is bool or not p.get("hunt_attempt") is bool or not _whole(p.get("hunt_before"),-1,MAX_DAY) or not p.get("hunt_evidence") is Dictionary or not p.get("water_authorized") is bool or not p.get("water_done") is bool or not p.get("water_offered") is Array or p.water_offered.size()>MAX_WATER_WORKERS or not p.get("water_receipts") is Array or p.water_receipts.size()>p.water_offered.size():return false
	var day:=int(p.day)
	var allocated:Dictionary={}
	for key in p.jobs:
		var r=p.jobs[key]
		if not r is Dictionary or r.size()!=4 or r.get("role") not in ["builder","craftsman"] or not r.get("station") is String or key!=str(r.role)+":"+str(r.station) or not r.get("people") is Array or r.people.size()>(16 if r.get("role")=="builder" else 100) or not r.get("before") is Dictionary:return false
		if r.role=="builder":
			var current:Dictionary=_owner.get_instance(r.station)
			if current.is_empty():return false
			if r.before.has("portable_progress"):
				if r.before.size()!=6 or r.before.get("status")!="complete" or r.people.size()>1 or not _whole(r.before.portable_progress,0,MAX_DAY) or Portable.work_before(current,day)!=int(r.before.portable_progress) or not current.has("portable_moves"):return false
			elif r.before.has("delivery_units"):
				if not _owner.automatic_construction or not current.has("delivered_units") or r.before.size()!=6 or r.before.get("status") not in ["planned","building"] or not _whole(r.before.delivery_units,0,MAX_DAY):return false
				if int(r.before.stage_index)==int(current.stage_index) and int(r.before.delivery_units)>int(current.delivered_units):return false
			elif r.before.size()!=5 or r.before.get("status") not in ["planned","building","repairing"]:return false
			for field in ["stage_index","stage_labor","repair_labor","repair_count"]:
				if not _whole(r.before.get(field),0,MAX_DAY):return false
		else:
			if production==null or production.job(r.station).is_empty() or r.before.size()!=2:return false
			for field in ["labor_done","elapsed_hours"]:
				if not _whole(r.before.get(field),0,MAX_DAY):return false
		for id in r.people:
			if allocated.has(id) or not people.has(id) or not _adult_at(people[id],day) or not willing(id,r.role):return false
			allocated[id]={"role":r.role,"station":r.station}
	var free:Dictionary={}
	for id in p.free:
		if allocated.has(id) or free.has(id) or not people.has(id) or not _adult_at(people[id],day):return false
		free[id]=true
	if allocated.size()+free.size()>MAX_DAILY_WORKERS:return false
	for key in p.farm_before:
		var row=p.farm_before[key]
		if not row is Dictionary or row.size()!=3 or not row.get("field") is String or not _whole(row.get("sow_work"),0,MAX_DAY) or not _whole(row.get("harvest_work"),0,MAX_DAY) or farms==null or not farms.rows.has(key):return false
	var seen:Dictionary={}
	for id in p.farm_pool:
		if not free.has(id) or seen.has(id) or not willing(id,"farmer"):return false
		seen[id]=true
	for i in int(p.farm_used):
		var id:String=p.farm_pool[i]
		allocated[id]={"role":"farmer","station":str(p.worked.get(id,{}).get("station",""))}
	var hunt_seen:Dictionary={}
	for id in p.hunt:
		if not free.has(id) or allocated.has(id) or hunt_seen.has(id) or not willing(id,"hunter"):return false
		hunt_seen[id]=true
		if p.hunt_attempt:allocated[id]={"role":"hunter","station":"wilderness:%d"%day}
	if p.hunt_attempt:
		var e:Dictionary=p.hunt_evidence
		if not p.hunt_done or p.hunt.size()!=2 or p.hunt_before<0 or e.size()!=4 or not _whole(e.get("attempts"),int(p.hunt_before)+1,int(p.hunt_before)+1) or e.get("last_day")!=day or not e.get("prey") is String or not e.get("claims") is Array or hunt_state.is_empty() or int(hunt_state.get("attempts",-1))<int(e.attempts) or int(hunt_state.get("last_day",-1))<day or not hunt_state.get("records") is Dictionary:return false
		if int(hunt_state.last_day)==day and int(hunt_state.attempts)!=int(e.attempts):return false
		if not str(e.prey).is_empty():
			var receipt:Dictionary=hunt_state.records.get(e.prey,{})
			if int(receipt.get("day",-1))!=day or int(receipt.get("crew",0))!=2 or receipt.get("claim_ids",[])!=e.claims or e.claims.is_empty():return false
		elif not e.claims.is_empty():return false
	elif not p.hunt_evidence.is_empty():return false
	if (p.water_authorized and (not p.base_done or not p.hunt_done)) or (p.water_done and not p.water_authorized) or (not p.water_authorized and not p.water_offered.is_empty()) or (not p.water_done and not p.water_receipts.is_empty()):return false
	if day<=final_day and not p.water_done:return false
	var water_seen:Dictionary={}
	for id in p.water_offered:
		if not free.has(id) or allocated.has(id) or water_seen.has(id) or not willing(id,"water_collector"):return false
		water_seen[id]=true
	var prior_index:=-1;var water_ids:Dictionary={}
	for r in p.water_receipts:
		if not r is Dictionary or r.size()!=4 or not r.get("entity_id") is String or not r.get("building_id") is String or not r.get("receipt_id") is String or not _whole(r.get("units"),1,MAX_WATER_TRANSFER) or water_ids.has(r.receipt_id) or water_service==null:return false
		var i:int=p.water_offered.find(r.entity_id)
		if i<=prior_index:return false
		prior_index=i;water_ids[r.receipt_id]=true
		var proof:Dictionary=water_service.staffed_receipt(r.receipt_id)
		if proof.get("day")!=day or proof.get("entity_id")!=r.entity_id or proof.get("building_id")!=r.building_id or proof.get("units")!=r.units or proof.get("receipt_id")!=r.receipt_id:return false
		allocated[r.entity_id]={"role":"water_collector","station":r.building_id}
		if p.worked.get(r.entity_id,{})!=allocated[r.entity_id]:return false
	if p.water_done and water_service!=null and int(water_service.staffed_day)==day:
		var current:Variant=_water_receipts(day,p.water_offered,water_service)
		if current==null or current.size()!=p.water_receipts.size():return false
		for i in current.size():
			var r:Dictionary=p.water_receipts[i]
			if current[i].entity_id!=r.entity_id or current[i].building_id!=r.building_id or current[i].units!=r.units or current[i].receipt_id!=r.receipt_id:return false
	if not p.base_done and (p.farm_used!=0 or not p.worked.is_empty() or p.hunt_done):return false
	for id in p.worked:
		if not allocated.has(id) or p.worked[id]!=allocated[id]:return false
	if p.base_done and day==completed_day and not _owner.pending_work() and production!=null and not production.is_tick_pending() and (farms==null or farms.synchronized(day)):
		var actual:=_base_work(p,production,farms)
		if not actual.ok or actual.farm_used!=int(p.farm_used):return false
		if p.hunt_attempt:
			for id in p.hunt:actual.worked[id]={"role":"hunter","station":"wilderness:%d"%day}
		for r in p.water_receipts:actual.worked[r.entity_id]={"role":"water_collector","station":r.building_id}
		if actual.worked!=p.worked:return false
	return true
