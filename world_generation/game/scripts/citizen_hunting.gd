extends RefCounted
## V2 independent town workforce hunting. This is an abstract, deterministic
## expedition, not a new wildlife simulator or an OriginAI human agent planner.
## Only actual admitted, nearby, wild adult deer/rabbits/boar may be harvested.
## The ordinary animal carcass pool is the only source of the stock receipts.
const POLICY:="originfall.citizen_hunting.v1"
const INTERVAL_DAYS:=3
const REACH_M:=360.0
const CREW:=2
const MAX_RECORDS:=8192
const DEATH_REASON:="citizen hunting"
const METHOD:="research.animal_processing"
const FAT_STATION:="BLD-000085" # smoke-curing hut (existing animal-food workshop)
const FEATHER_STATION:="BLD-000100" # felt-making textile workshop
const TOOL_MATERIALS:=["flint","river_flint_nodule","chert"]
const BOAR_ASSET:="FAU-000029"
const BASIC:={"FAU-000030":{"deer_meat":10,"deer_hide":2},"FAU-000031":{"rabbit_meat":6,"rabbit_pelt":1},BOAR_ASSET:{"boar_meat":10,"boar_hide":3}}
const SPECIAL:={"FAU-000030":{"deer_fat":2,"deer_bone":2,"deer_sinew":1},"FAU-000031":{"rabbit_bone":1},BOAR_ASSET:{"boar_fat":2,"boar_bone":2}}
const DAY_TICKS:=21600

static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"]

static func empty_state()->Dictionary:
	return {"version":1,"last_day":0,"attempts":0,"records":{},"origin":[]}

static func _whole(v:Variant,low:int,high:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floorf(float(v))==float(v) and v>=low and v<=high

static func _tool_material(stock)->String:
	for key in TOOL_MATERIALS:
		if int(stock.available(key))>=1:return key
	return ""

static func _station(owner,stock,id:String)->String:
	# Never count an unfinished, disabled or busy recipe station.
	var candidates:Array[String]=[]
	for row in owner.list_instances():
		if row.definition_id==id and owner.is_operational(str(row.id)) and not stock.station_busy(str(row.id)):
			candidates.append(str(row.id))
	candidates.sort()
	return candidates[0] if not candidates.is_empty() else ""

static func advanced_ready(owner,stock,techs:Array,era:String)->Dictionary:
	if METHOD not in techs or "stone_tools" not in techs or not stock.catalog.era_allows(era,"Neolithic"):return {}
	var tool:=_tool_material(stock)
	var station:=_station(owner,stock,FAT_STATION)
	return {"tool":tool,"station":station} if not tool.is_empty() and not station.is_empty() else {}

static func feather_ready(owner,stock,techs:Array,era:String)->bool:
	# Naturally shed feathers retain their existing finite source ledger, but
	# V2 enables collecting them only once the textile method and actual workshop
	# are available. Tool blanks are reusable for gathering loose feathers.
	return METHOD in techs and "stone_tools" in techs and stock.catalog.era_allows(era,"Bronze Age") and not _tool_material(stock).is_empty() and not _station(owner,stock,FEATHER_STATION).is_empty()

static func _eligible(ecology,a:Dictionary)->bool:
	return not a.is_empty() and a.get("alive")==true and a.get("life_stage")=="adult" and a.get("owner")=="" and int(a.get("represented_count",0))==1 and BASIC.has(a.get("species_id")) and (str(a.get("id","")).begins_with("W:") or str(a.get("id","")).begins_with("B:")) and ecology.profiles.get(a.species_id,{}).get("management")=="wild"

static func _roll_limit(species:String)->int:
	# A more cautious abstract expedition chance for wild boar; no new
	# combat, weapon or fabricated injury simulation.
	return 45 if species==BOAR_ASSET else 70

static func _has_meat(quantities:Dictionary)->bool:
	return quantities.has("deer_meat") or quantities.has("rabbit_meat") or quantities.has("boar_meat")

static func _point_ok(world,p:Variant)->bool:
	if not p is Array or p.size()!=2:return false
	for v in p:
		if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)):return false
	return absf(float(p[0]))<=PI/2 and absf(float(p[1]))<=PI and world.valid_location(float(p[0]),float(p[1]))

static func _reachable(world,origin:Array,a:Dictionary,day:int)->bool:
	# Bounded direct land-corridor test, not a claim of per-citizen navigation.
	# Do not teleport hunter outcomes across rivers, ocean or steep relief.
	var distance:float=world.distance_m(float(origin[0]),float(origin[1]),float(a.lat),float(a.lon))
	if distance>REACH_M:return false
	var intervals:=clampi(ceili(distance/20.0),1,18)
	var previous:=0.0
	for i in range(intervals+1):
		var fraction:=float(i)/intervals
		var lat:=lerpf(float(origin[0]),float(a.lat),fraction);var lon:=lerpf(float(origin[1]),float(a.lon),fraction)
		var q:Dictionary=world.sample(lat,lon,180+day)
		if q.get("water","outside world")!="none" or not is_finite(float(q.get("height",INF))) or bool(q.get("climate",{}).get("storm",false)):return false
		var height:float=q.height
		if i>0 and distance>1.0 and rad_to_deg(atan2(absf(height-previous),distance/intervals))>30:return false
		previous=height
	return true

static func _result(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func advance_day(ecology,camp,owner,stock,techs:Array,era:String,day:int,workers_already_used:int=0,named_capacity:int=-1)->Dictionary:
	if not enabled(ecology.world) or ecology.test_mode or camp==null or owner==null or stock==null:return _result("Hunting unavailable in this scenario")
	if day<=0 or int(ecology.tick)!=day*DAY_TICKS or int(stock.clock)!=day*24 or int(owner.current_day())!=day or owner.pending_work() or stock.is_tick_pending() or not ecology.pending.is_empty() or ecology.fast_day!=0 or not ecology.plant_weather_ids.is_empty() or (ecology.plants!=null and ecology.plants.pending):return _result("Await completed world day")
	var state:Dictionary=ecology.hunting_state
	if not _point_ok(ecology.world,camp.point):return _result("No valid settlement site")
	if state.origin.is_empty():state.origin=camp.point.duplicate()
	elif ecology.world.distance_m(float(state.origin[0]),float(state.origin[1]),float(camp.point[0]),float(camp.point[1]))>.00001:return _result("Hunting authority belongs to another settlement")
	if day<=int(state.last_day):return _result("Day already assessed")
	state.last_day=day
	if day%INTERVAL_DAYS!=0:return _result("Between hunting expeditions")
	var available_workers:=mini(named_capacity,int(owner.workforce_snapshot().capacity)) if named_capacity>=0 else int(owner.workforce_snapshot().available)-workers_already_used
	if workers_already_used<0 or camp.residents.size()<CREW or available_workers<CREW or "stone_tools" not in techs:return _result("No free willing hunting crew or basic hunting knowledge")
	if state.records.size()>=MAX_RECORDS:return _result("Hunting history capacity reached")
	# A finite stock target prevents repeated killing simply because time passes.
	if int(stock.available("deer_meat"))+int(stock.available("rabbit_meat"))+int(stock.available("boar_meat"))>=30 and int(stock.available("deer_hide"))+int(stock.available("rabbit_pelt"))+int(stock.available("boar_hide"))>=12:return _result("Food and hide targets already met")
	var prey:Dictionary={}
	var boar_fallback:Dictionary={}
	var considered:=0
	for row in ecology._nearby({"id":"","lat":float(camp.point[0]),"lon":float(camp.point[1])},REACH_M):
		var actor:Dictionary=ecology.entities.get(row.id,{})
		if not _eligible(ecology,actor):continue
		considered+=1
		if _reachable(ecology.world,camp.point,actor,day):
			# Preserve deer/rabbit-first for existing settlements: a boar
			# remains a valid finite alternative, not a guaranteed reward.
			if actor.species_id==BOAR_ASSET:
				if boar_fallback.is_empty():boar_fallback=actor
			else:
				prey=actor;break
		if considered>=12:break
	if prey.is_empty():prey=boar_fallback
	if prey.is_empty():return _result("No admitted adult wild game within the settlement hunting range")
	# No spawned game or offscreen source is conjured to satisfy demand.
	state.attempts+=1
	var roll:=int(("%s:%s:%d:hunt"%[ecology.world.world_seed,prey.id,day]).sha256_text().substr(0,8).hex_to_int()%100)
	if roll>=_roll_limit(str(prey.species_id)):return _result("Hunting expedition returned without game")
	var rid:String=prey.species_id
	var outputs:Dictionary=BASIC[rid].duplicate()
	var advanced:=advanced_ready(owner,stock,techs,era)
	if not advanced.is_empty():
		for key in SPECIAL[rid]:outputs[key]=SPECIAL[rid][key]
	var capacity:int=ecology._carcass_capacity(prey)
	var quantities:Dictionary={}
	var keys:Array=outputs.keys();keys.sort()
	for key in keys:
		var meta:Dictionary=stock.resource(key)
		if meta.is_empty() or not stock.catalog.era_allows(era,str(meta.era)):continue
		var amount:=mini(int(outputs[key]),mini(capacity,stock.MAX_STOCK-int(stock.available(key))))
		if amount>0:quantities[key]=amount;capacity-=amount
	# Do not kill solely for byproducts, nor leave an advanced tool reservation
	# without a real specialized transfer.
	if not _has_meat(quantities):return _result("No food storage capacity")
	if not advanced.is_empty():
		var has_special:=false
		for key in SPECIAL[rid]:
			if quantities.has(key):has_special=true;break
		if not has_special:advanced={}
	var ledger:Dictionary=stock.economy_index_snapshot()
	if ledger.is_empty() or ledger.external.size()+ledger.reservations.size()+quantities.size()+(0 if advanced.is_empty() else 1)>stock.MAX_RECEIPTS or ecology.carcass_claims.size()+quantities.size()>ecology.CARCASS_MAX_RECEIPTS:return _result("Receipt capacity reached")
	var claim_ids:Array[String]=[]
	var serial:int=ecology.carcass_claims.size()+1
	# Preflight every individual destination before altering the animal.
	for key in quantities:
		var receipt:="carcass:%s:%d"%[ecology.world.world_seed,serial]
		if not stock.can_credit_external(key,int(quantities[key]),receipt):return _result("Destination stock rejected")
		claim_ids.append(receipt);serial+=1
	var tool_receipt:=""
	if not advanced.is_empty():
		# The catalog has stone blanks but no separate finished tool item.
		# Charge a genuine owned blank to the abstract specialist preparation
		# method; never pretend a tool inventory/weapon crafting recipe exists.
		tool_receipt="hunt-tool:%s:%d"%[ecology.world.world_seed,day]
		var req:Dictionary={};req[advanced.tool]=1
		if not stock.reserve_inputs(req,tool_receipt):return _result("Specialized tool preparation unavailable")
		if not stock.consume_reservation(tool_receipt):
			stock.release_reservation(tool_receipt)
			return _result("Specialized tool preparation unavailable")
	ecology._kill(prey,DEATH_REASON)
	var committed:Array[String]=[]
	var received:Dictionary={}
	var index:=0
	for key in quantities:
		var amount:int=quantities[key]
		var receipt:String=claim_ids[index];index+=1
		var before:int=prey.carcass_remaining
		# No interleaving producer can change the checked stock ledger while
		# this synchronous boundary transaction executes.
		if not stock.credit_external(key,amount,receipt):
			push_error("Hunt destination changed after validated preflight")
			break
		prey.carcass_remaining-=amount
		prey.carcass_consumed+=amount
		prey.carcass_player_units=int(prey.get("carcass_player_units",0))+amount
		ecology.carcass_claims[receipt]={"receipt_id":receipt,"source_id":str(prey.id),"resource_id":key,"units":amount,"tick":int(ecology.tick),"production_hour":int(stock.clock),"remaining_before":before,"remaining_after":int(prey.carcass_remaining)}
		committed.append(receipt);received[key]=amount
	state.records[str(prey.id)]={"day":day,"crew":CREW,"claim_ids":committed,"station":str(advanced.get("station","")),"tool":str(advanced.get("tool","")),"tool_receipt":tool_receipt}
	return {"ok":true,"source_id":str(prey.id),"day":day,"crew":CREW,"resources":received,"advanced":not advanced.is_empty()}

static func extra_claim_allowed(a:Dictionary,r:Dictionary,hunt_records:Dictionary)->bool:
	# Used only in the carcass save validator, on top of the ordinary capacity,
	# time, source and external-ledger checks.
	if a.get("death_reason")!=DEATH_REASON:return false
	var rec:Dictionary=hunt_records.get(str(a.get("id","")),{})
	if rec.is_empty() or not rec.get("claim_ids") is Array or not rec.claim_ids.has(r.get("receipt_id")):return false
	var rid:String=str(a.get("species_id",""))
	var key:String=str(r.get("resource_id",""))
	var limits:Dictionary=BASIC.get(rid,{}).duplicate()
	if not str(rec.get("station","")).is_empty():
		limits.merge(SPECIAL.get(rid,{}))
	return limits.has(key) and _whole(r.get("units"),1,int(limits[key]))

static func validate_history(raw:Variant,data:Dictionary,archived:Dictionary,world)->bool:
	if raw==null:
		for table in [data.entities,archived]:
			for a in table.values():
				if a.get("death_reason")==DEATH_REASON:return false
		return true
	if not enabled(world) or bool(data.get("test_mode",false)) or not raw is Dictionary or raw.size()!=5 or not _whole(raw.get("version"),1,1) or not raw.get("records") is Dictionary or raw.records.size()>MAX_RECORDS:return false
	var day:int=int(data.tick)/DAY_TICKS
	if not _point_ok(world,raw.get("origin")):return false
	if not _whole(raw.get("last_day"),1,day) or not _whole(raw.get("attempts"),raw.records.size(),int(raw.last_day)/INTERVAL_DAYS):return false
	var seen_days:Dictionary={};var seen_claims:Dictionary={}
	var claims:Dictionary=data.get("carcass_claims",{})
	for id in raw.records:
		var rec:Variant=raw.records[id]
		var a:Dictionary=data.entities.get(id,archived.get(id,{}))
		if not id is String or not rec is Dictionary or rec.size()!=6 or a.is_empty() or a.get("death_reason")!=DEATH_REASON or a.get("alive")!=false or a.get("owner")!="" or a.get("life_stage")!="adult" or int(a.get("represented_count",0))!=1 or not BASIC.has(a.get("species_id")):return false
		if not _whole(rec.get("day"),INTERVAL_DAYS,int(raw.last_day)) or int(rec.day)%INTERVAL_DAYS!=0 or seen_days.has(int(rec.day)) or not _whole(rec.get("crew"),CREW,CREW) or not _whole(a.get("death_tick"),int(rec.day)*DAY_TICKS,int(rec.day)*DAY_TICKS):return false
		seen_days[int(rec.day)]=true
		var roll:=int(("%s:%s:%d:hunt"%[world.world_seed,id,int(rec.day)]).sha256_text().substr(0,8).hex_to_int()%100)
		if roll>=_roll_limit(str(a.species_id)) or not _reachable(world,raw.origin,a,int(rec.day)):return false
		if not rec.get("claim_ids") is Array or rec.claim_ids.is_empty() or rec.claim_ids.size()>5:return false
		for key in ["station","tool","tool_receipt"]:
			if not rec.get(key) is String:return false
		var advanced:bool=not rec.station.is_empty()
		if advanced:
			if rec.tool not in TOOL_MATERIALS or rec.tool_receipt!="hunt-tool:%s:%d"%[world.world_seed,int(rec.day)]:return false
		elif not rec.tool.is_empty() or not rec.tool_receipt.is_empty():return false
		var species:String=a.species_id
		var allowed:Dictionary=BASIC[species].duplicate()
		if advanced:allowed.merge(SPECIAL[species])
		var seen_resources:Dictionary={}
		for claim_id in rec.claim_ids:
			var q:Variant=claims.get(claim_id)
			if not claim_id is String or seen_claims.has(claim_id) or not q is Dictionary or q.get("source_id")!=id or not _whole(q.get("tick"),int(rec.day)*DAY_TICKS,int(rec.day)*DAY_TICKS):return false
			var k:String=str(q.get("resource_id",""))
			if seen_resources.has(k) or not allowed.has(k) or not _whole(q.get("units"),1,int(allowed[k])):return false
			seen_resources[k]=true;seen_claims[claim_id]=true
		if not _has_meat(seen_resources):return false
		if advanced:
			var specialty:=false
			for key in SPECIAL[species]:
				if seen_resources.has(key):specialty=true
			if not specialty:return false
	for table in [data.entities,archived]:
		for id in table:
			if table[id].get("death_reason")==DEATH_REASON and not raw.records.has(id):return false
	return true

static func cross_owner_tool_receipts(data:Dictionary)->Dictionary:
	# The combined save owner uses this before accepting any hunt reservations.
	# External stock is already audited by its ordinary carcass-claim loop.
	var state:Variant=data.get("ecology",{}).get("citizen_hunting",null)
	if state==null:return {"ok":true,"receipts":{}}
	if not data.get("camp") is Dictionary or not state is Dictionary or not state.get("records") is Dictionary or not state.get("origin") is Array or state.origin.size()!=2:return {"ok":false}
	if absf(float(data.camp.get("lat",INF))-float(state.origin[0]))>1e-12 or absf(float(data.camp.get("lon",INF))-float(state.origin[1]))>1e-12:return {"ok":false}
	if int(state.get("last_day",-1))>int(data.get("construction",{}).get("day",-2)):return {"ok":false}
	var reservations:Dictionary=data.get("production",{}).get("reservations",{})
	var buildings:Dictionary={}
	for r in data.get("construction",{}).get("buildings",[]):buildings[str(r.id)]=r
	var research_state:Variant=data.get("research",{})
	if not research_state is Dictionary or not research_state.get("purchased",{}) is Dictionary:return {"ok":false}
	var research:Dictionary=research_state.get("purchased",{})
	var accepted:Dictionary={}
	for row in state.records.values():
		if str(row.station).is_empty():continue
		var building:Dictionary=buildings.get(row.station,{})
		var receipt:Dictionary=reservations.get(row.tool_receipt,{})
		var needed:Dictionary={};needed[row.tool]=1
		if building.get("definition_id")!=FAT_STATION or int(building.get("created_day",1000000000))>int(row.day) or building.get("status") not in ["complete","repairing"] or not research.has("animal_processing") or not _whole(research.animal_processing,0,int(row.day)):return {"ok":false}
		if receipt.get("status")!="consumed" or int(receipt.get("hour",-1))!=int(row.day)*24 or receipt.get("requirements")!=needed or accepted.has(row.tool_receipt):return {"ok":false}
		accepted[row.tool_receipt]=true
	return {"ok":true,"receipts":accepted}
