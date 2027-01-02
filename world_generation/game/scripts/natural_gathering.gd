class_name OriginFallNaturalGathering
extends RefCounted
## Player-facing natural-source receipts. No independent resource stock owner.
## Living ecology owns finite source; production is sole destination stock.
const API_VERSION:=1
const SCHEMA:=1
const MAX_RECEIPTS:=50000
const REACH_M:=160.0
const WOODLAND_RESERVE_M:=96.0
const WOODLAND_RESERVE_COUNT:=2
const BindingCatalog=preload("res://game/scripts/gather_binding_catalog.gd")
const PATH:=BindingCatalog.BASE_PATH
const HabitatRules=preload("res://habitats.gd")
const SEED_ASSETS:=["PLT-000042","PLT-000061"]
const SEED_SEASON_ERROR:="Mature seed stock is collectible only in this species’ suitable local summer/autumn or wet season"
const FLOATING_STOCK:=["PLT-000185","PLT-000186"]
const SHORE_ERROR:="A reachable dry lake bank within 4 m and calm unfrozen shallow freshwater are required"
var ecology
var production
var world
var plants
var bindings:Dictionary={}
var binding_digest:String=""
var valid:=false
var receipts:Dictionary={}
var last_registration_error:=""
var _ranger_safety:WeakRef
func _init(source_ecology,stock_backend)->void:
	ecology=source_ecology;production=stock_backend
	if ecology==null or production==null:return
	world=ecology.world;plants=ecology.plants
	if world==null or plants==null or not production.catalog.valid:return
	var revision:int=world.flora_revision() if world.has_method("flora_revision") else 0
	var data:Dictionary=BindingCatalog.for_revision(revision)
	if data.is_empty():return
	for asset in data.profiles:
		if not plants.profiles.has(asset):return
		var row:Dictionary=data.profiles[asset]
		if not row.get("lanes") is Dictionary:return
		for kind in row.lanes:
			if kind not in ["edible","wood","seed"] or not row.lanes[kind] is String or not production.catalog.has_resource(row.lanes[kind]):return
			if kind=="edible" and int(plants.profiles[asset].edible_capacity)==0:return
			if kind=="wood" and int(plants.profiles[asset].wood_capacity)==0:return
	bindings=data.profiles;binding_digest=data.digest;valid=true

func set_ranger_safety(safety)->void:
	_ranger_safety=weakref(safety) if safety!=null else null

func ranger_protection(source_id:String)->Dictionary:
	if _ranger_safety==null or not selective_felling_enabled() or not ecology.plant_locations.has(source_id):return {}
	var safety=_ranger_safety.get_ref()
	if safety==null:return {}
	var loc:Dictionary=ecology.plant_locations[source_id]
	return safety.ranger_protection(float(loc.lat),float(loc.lon),int(ecology.tick)/ecology.DAY_TICKS)

func _boundary()->bool:
	return valid and not plants.pending and ecology.pending.is_empty() and ecology.fast_day==0 and not production.is_tick_pending()

func _position_ok(lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI

func _request_ok(id:String)->bool:
	if id.is_empty() or id.length()>80:return false
	for ch in id:
		if not ch in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-:":return false
	return true

func _receipt_id(request_id:String)->String:
	return "gather:"+str(world.world_seed)+":"+request_id

func _failure(reason:String)->Dictionary:
	return {"ok":false,"error":reason,"units":0}

func _seasonal_seed(asset:String,loc:Dictionary,day:int)->bool:
	if asset not in SEED_ASSETS:return true
	if not world.has_method("flora_revision") or world.flora_revision()<8 or day<0:return false
	var f:Dictionary=world.sample(float(loc.lat),float(loc.lon),180+day)
	return HabitatRules.seed_stock_season_eligible(int(asset.substr(4)),f)

func quote(source_id:String,kind:String,actor_lat:float,actor_lon:float,era:String,permitted:bool=false)->Dictionary:
	if not permitted:return {"ready":false,"reason":"Explicit gathering access is required"}
	if not _boundary():return {"ready":false,"reason":"Wait for the current simulation step"}
	if not _position_ok(actor_lat,actor_lon):return {"ready":false,"reason":"Invalid player location"}
	if not ecology.plant_locations.has(source_id):
		return {"ready":false,"reason":"No authoritative finite plant source; geology and water gathering are not yet enabled"}
	var loc:Dictionary=ecology.plant_locations[source_id]
	var state:Dictionary=plants.view(source_id)
	if state.is_empty() or loc.get("asset")!=state.get("asset"):return {"ready":false,"reason":"Unvalidated source"}
	var distance:float=world.distance_m(actor_lat,actor_lon,float(loc.lat),float(loc.lon))
	if not is_finite(distance) or distance>REACH_M:return {"ready":false,"reason":"Source is outside gathering reach"}
	if state.asset in FLOATING_STOCK and not world.aquatic_shore_access(float(loc.lat),float(loc.lon),actor_lat,actor_lon,int(ecology.tick)/ecology.DAY_TICKS):return {"ready":false,"reason":SHORE_ERROR}
	var mapping:Dictionary=bindings.get(state.asset,{})
	var resource_id:String=mapping.get("lanes",{}).get(kind,"")
	if resource_id.is_empty():return {"ready":false,"reason":"No verified canonical resource stock lane for this species and action"}
	var meta:Dictionary=production.resource(resource_id)
	if not production.catalog.era_allows(era,meta.get("era","")):return {"ready":false,"reason":"Requires "+str(meta.get("era","supported era"))}
	if state.stage!="mature":return {"ready":false,"reason":"Source is not mature and harvest-ready"}
	if kind=="seed" and state.asset in SEED_ASSETS:
		if not _seasonal_seed(state.asset,loc,int(ecology.tick)/ecology.DAY_TICKS) or int(state.get("stress",1))!=0 or not bool(state.get("habitat",{}).get("growth_active",false)):return {"ready":false,"reason":SEED_SEASON_ERROR}
	var field:String={"edible":"edible","seed":"seeds","wood":"wood"}.get(kind,"")
	var available_units:int=int(state.get(field,0))
	if available_units<=0:return {"ready":false,"reason":"Source stock depleted"}
	var room:int=production.MAX_STOCK-production.available(resource_id)
	if room<=0 or (kind=="wood" and room<available_units):return {"ready":false,"reason":"Insufficient destination capacity"}
	var result:Dictionary={"ready":true,"reason":"","source_id":source_id,"asset":state.asset,"generation":state.generation,"kind":kind,"resource_id":resource_id,"resource_name":meta.name,"available":mini(room,available_units),"source_stock":available_units,"whole":kind=="wood","distance_m":distance,"location":{"lat":loc.lat,"lon":loc.lon},"evidence":mapping.evidence[kind]}
	if kind=="wood":
		var protection:=ranger_protection(source_id)
		if not protection.is_empty():result["ranger_protection"]=protection
	return result

func register_candidate(item:Dictionary,actor_lat:float,actor_lon:float,permitted:bool=false,verified_loose_mapping:bool=false)->bool:
	## Explicit selection can materialize a genuine procedural source.
	## Verify against actual deterministic geography before registration.
	last_registration_error=""
	if not permitted or not _boundary() or not _position_ok(actor_lat,actor_lon):
		last_registration_error="Gathering not authorized or simulation step incomplete";return false
	if not item.get("id") is String or not str(item.id).begins_with("PLANT:") or not item.get("asset") is String or not item.has("lat") or not item.has("lon"):
		last_registration_error="Invalid selected plant identity";return false
	if typeof(item.lat) not in [TYPE_FLOAT,TYPE_INT] or typeof(item.lon) not in [TYPE_FLOAT,TYPE_INT]:
		last_registration_error="Invalid plant location";return false
	var lat:=float(item.lat);var lon:=float(item.lon)
	if not _position_ok(lat,lon) or world.distance_m(actor_lat,actor_lon,lat,lon)>REACH_M:
		last_registration_error="Plant outside gathering reach";return false
	if item.asset in FLOATING_STOCK and not world.aquatic_shore_access(lat,lon,actor_lat,actor_lon,int(ecology.tick)/ecology.DAY_TICKS):
		last_registration_error=SHORE_ERROR;return false
	if ecology.plant_locations.has(item.id):
		var known:Dictionary=ecology.plant_locations[item.id]
		var matches:bool=known.asset==item.asset and world.distance_m(lat,lon,known.lat,known.lon)<.05
		if not matches:last_registration_error="Existing source identity mismatch"
		return matches
	# Only the trusted loose-source owner supplies verified_loose_mapping,
	# after resolving its exact resource/asset mapping. Geographic proof
	# and bounded registration below remain identical.
	if not bindings.has(item.asset) and not verified_loose_mapping:
		last_registration_error="No verified canonical stock mapping for species";return false
	var view=world.render_snapshot();view.set_anchor(lat,lon)
	for z in range(-1,1):
		for x in range(-1,1):
			for row in view.natural_instances(Vector2i(x,z),180):
				if row.id==item.id and row.asset==item.asset and row.has("lat") and world.distance_m(lat,lon,row.lat,row.lon)<.05:
					if ecology.register_plant(row,true):return true
					last_registration_error=ecology.last_registration_error
					return false
	last_registration_error="Selected source does not match deterministic procedural identity"
	return false

func selective_felling_enabled()->bool:
	return world!=null and not ecology.test_mode and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"]

## Read-only conservative materialized woodland reserve. Never count
## unloaded visuals, saplings, non-timber stock, depleted/felled trees or
## duplicate plant IDs. The existing bounded patch index is the authority.
func woodland_reserve(source_id:String)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if not selective_felling_enabled() or not _boundary() or not ecology.plant_locations.has(source_id):return result
	var source:Dictionary=ecology.plant_locations[source_id]
	var tile:Vector2i=ecology.tile(float(source.lat),float(source.lon))
	var candidates:Dictionary={}
	for z in range(-1,2):
		for x in range(-1,2):
			var row:Dictionary=ecology.patches.get(ecology.key(tile+Vector2i(x,z)),{})
			for id in row.get("plant_ids",[]):
				if id!=source_id:candidates[id]=true
	var ordered:=candidates.keys();ordered.sort()
	for id in ordered:
		var loc:Dictionary=ecology.plant_locations.get(id,{})
		if loc.is_empty() or not bindings.get(loc.asset,{}).get("lanes",{}).has("wood"):continue
		var distance:float=world.distance_m(float(source.lat),float(source.lon),float(loc.lat),float(loc.lon))
		if not is_finite(distance) or distance>WOODLAND_RESERVE_M:continue
		var state:Dictionary=plants.view(id)
		if state.get("asset")!=loc.asset or state.get("stage")!="mature" or int(state.get("wood",0))<=0:continue
		result.append({"source_id":id,"generation":int(state.generation)})
		if result.size()>=WOODLAND_RESERVE_COUNT:break
	return result

func gather(command:Dictionary,actor_lat:float,actor_lon:float,era:String,permitted:bool=false)->Dictionary:
	if not permitted:return _failure("Explicit gathering access is required")
	if command.get("api")!=API_VERSION or command.get("action")!="gather_plant" or not command.get("request_id") is String or not _request_ok(command.request_id) or not command.get("source_id") is String or command.get("kind") not in ["edible","wood","seed"]:return _failure("Invalid gathering command")
	if command.has("retain_mature") and (typeof(command.get("retain_mature"))!=TYPE_BOOL or not command.retain_mature or command.kind!="wood" or not selective_felling_enabled()):return _failure("Invalid selective felling request")
	var quantity=command.get("quantity")
	if typeof(quantity) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(quantity)) or float(quantity)!=floorf(float(quantity)) or quantity<1 or quantity>1000000:return _failure("Invalid requested stock units")
	var id:String=command.request_id
	if receipts.has(id):
		var old:Dictionary=receipts[id]
		if old.source_id!=command.source_id or old.kind!=command.kind or old.units!=int(quantity) or old.has("woodland_reserve")!=command.has("retain_mature"):return _failure("Conflicting replay request")
		var replay:=old.duplicate(true);replay.ok=true;replay.replayed=true
		return replay
	if receipts.size()>=MAX_RECEIPTS:return _failure("Gathering receipt limit reached")
	var q:=quote(command.source_id,command.kind,actor_lat,actor_lon,era,true)
	if not q.ready:return _failure(q.reason)
	if command.kind=="wood" and q.has("ranger_protection") and not command.has("retain_mature"):return _failure("Staffed forest ranger protection: choose selective felling and retain two other actual mature timber trees within 96 m.")
	var retained:Array[Dictionary]=[]
	if command.has("retain_mature"):
		retained=woodland_reserve(command.source_id)
		if retained.size()<WOODLAND_RESERVE_COUNT:return _failure("Selective felling needs two other actual mature timber trees within 96 m. Leave this tree standing or inspect other trees first.")
	if quantity>q.available or (q.whole and quantity!=q.source_stock):return _failure("Requested units exceed stock or require complete tree harvest")
	var receipt_id:=_receipt_id(id)
	if not production.can_credit_external(q.resource_id,int(quantity),receipt_id):return _failure("Unavailable destination receipt or capacity")
	var transferred:int=plants.transfer_stock(command.source_id,command.kind,int(quantity),func(amount:int)->bool:
		return production.credit_external(q.resource_id,amount,receipt_id))
	if transferred!=int(quantity):return _failure("Stock transfer declined; source unchanged")
	if command.kind=="wood":ecology.wood_harvested+=transferred
	var record:Dictionary={"request_id":id,"receipt_id":receipt_id,"source_id":command.source_id,"asset":q.asset,"generation":int(q.generation),"kind":command.kind,"resource_id":q.resource_id,"units":transferred,"ecology_tick":int(ecology.tick),"production_hour":int(production.clock)}
	if q.asset in FLOATING_STOCK:record["shore_actor"]={"lat":actor_lat,"lon":actor_lon}
	if command.has("retain_mature"):record["woodland_reserve"]=retained
	receipts[id]=record
	var result:=record.duplicate(true);result.ok=true;result.replayed=false
	return result

func snapshot()->Dictionary:
	return {"schema":SCHEMA,"api":API_VERSION,"seed":str(world.world_seed) if world!=null else "","binding_digest":binding_digest,"receipts":receipts.duplicate(true)}

func _whole(x:Variant,lo:int,hi:int)->bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(x)) and float(x)==floorf(float(x)) and float(x)>=lo and float(x)<=hi

## Observed mature episodes, not reconstructed complete biological history.
## Every accepted stock lane required a mature source. A new generation
## consumes a seed only after the prior generation died/was felled, then
## needs one growing step per growth_tick. Unsuitable weather, occupation
## and unsuccessful intervening generations can only lengthen this time.
func _observe_mature(episodes:Dictionary,generation:int,day:int)->void:
	if not episodes.has(generation):episodes[generation]=[day,day]
	else:
		episodes[generation][0]=mini(int(episodes[generation][0]),day)
		episodes[generation][1]=maxi(int(episodes[generation][1]),day)

func _possible_mature_episodes(state:Dictionary,profile:Dictionary,episodes:Dictionary,plant_day:int)->bool:
	var delay_growth:int=int(profile.seed_delay_ticks)+int(profile.growth_ticks)
	# The current mature/felled plant is another observed mature episode.
	# plant_day is an upper bound including a genuinely partial plant day.
	if state.stage in ["mature","felled"]:_observe_mature(episodes,int(state.generation),plant_day)
	var generations:Array=episodes.keys();generations.sort()
	var previous_day:=-1
	for generation in generations:
		var bounds:Array=episodes[generation]
		# Initial terrain-distributed generation0 is already mature when
		# registered. Later mature generations cannot skip seed maturation.
		if int(generation)>0 and int(bounds[0])-int(state.registered_tick)<delay_growth:return false
		# A completed ecology tick can be one calendar day ahead of the
		# plant owner at a legitimate detailed boundary. Allow that slack
		# between observations; no exact historical plant clock is claimed.
		if previous_day>=0 and int(bounds[0])-previous_day<maxi(0,delay_growth-1):return false
		previous_day=int(bounds[1])
	return true

func validate_snapshot(data:Dictionary,stock_save:Dictionary,life_save:Dictionary)->bool:
	# Pure preflight for root's one-envelope save, before any owner mutation.
	if not valid or data.get("schema")!=SCHEMA or data.get("api")!=API_VERSION or data.get("seed")!=str(world.world_seed) or data.get("binding_digest")!=binding_digest or not data.get("receipts") is Dictionary:return false
	if data.receipts.size()>MAX_RECEIPTS or not stock_save.get("external") is Dictionary or not life_save.get("plant_locations") is Dictionary or not life_save.get("plants") is Dictionary or not life_save.plants.get("plants") is Dictionary:return false
	var total_wood:=0;var seen:Dictionary={};var wood_generations:Dictionary={}
	var yield_totals:Dictionary={};var mature_episodes:Dictionary={};var seasonal_seed_history:Dictionary={}
	var plant_day:int=int(life_save.plants.get("clock",-1))+(1 if life_save.plants.get("pending",false) else 0)
	if plant_day<0:return false
	for id in data.receipts:
		var r=data.receipts[id]
		if not id is String or not _request_ok(id) or not r is Dictionary or r.get("request_id")!=id or r.get("receipt_id")!=_receipt_id(id):return false
		if not r.get("source_id") is String or not life_save.plant_locations.has(r.source_id) or not life_save.plants.plants.has(r.source_id):return false
		if not r.source_id.begins_with("PLANT:"+str(world.world_seed)+":"):return false
		var parts:Array=r.source_id.split(":")
		if parts.size()!=4:return false
		if not bool(life_save.get("test_mode",false)) and (not str(parts[2]).is_valid_int() or not str(parts[3]).is_valid_int()):return false
		var loc:Dictionary=life_save.plant_locations[r.source_id];var state:Dictionary=life_save.plants.plants[r.source_id]
		if typeof(loc.get("lat")) not in [TYPE_INT,TYPE_FLOAT] or typeof(loc.get("lon")) not in [TYPE_INT,TYPE_FLOAT] or not _position_ok(float(loc.lat),float(loc.lon)):return false
		if r.get("asset")!=loc.get("asset") or r.asset!=state.get("asset") or not bindings.has(r.asset):return false
		if r.get("kind") not in ["edible","wood","seed"] or not bindings[r.asset].lanes.has(r.kind) or r.get("resource_id")!=bindings[r.asset].lanes[r.kind]:return false
		if not _whole(r.get("generation"),0,int(state.get("generation",-1))) or not _whole(r.get("units"),1,1000000) or not _whole(r.get("ecology_tick"),0,int(life_save.get("tick",-1))) or not _whole(r.get("production_hour"),0,int(stock_save.get("clock",-1))):return false
		if r.asset in FLOATING_STOCK:
			var shore=r.get("shore_actor")
			if not shore is Dictionary or typeof(shore.get("lat")) not in [TYPE_INT,TYPE_FLOAT] or typeof(shore.get("lon")) not in [TYPE_INT,TYPE_FLOAT] or not _position_ok(float(shore.lat),float(shore.lon)):return false
			if not world.aquatic_shore_access(float(loc.lat),float(loc.lon),float(shore.lat),float(shore.lon),int(r.ecology_tick)/ecology.DAY_TICKS):return false
		var profile:Dictionary=plants.profiles[r.asset]
		var elapsed_days:int=plant_day-int(state.get("registered_tick",-1))
		if elapsed_days<0 or int(r.ecology_tick)/ecology.DAY_TICKS<int(state.get("registered_tick",0)) or int(state.generation)>elapsed_days+1:return false
		if not yield_totals.has(r.source_id):yield_totals[r.source_id]={"edible":0,"seed":0}
		if not mature_episodes.has(r.source_id):mature_episodes[r.source_id]={}
		_observe_mature(mature_episodes[r.source_id],int(r.generation),int(r.ecology_tick)/ecology.DAY_TICKS)
		if r.kind in ["edible","seed"]:yield_totals[r.source_id][r.kind]=int(yield_totals[r.source_id][r.kind])+int(r.units)
		if r.kind=="edible" and int(r.units)>int(profile.edible_capacity):return false
		if r.kind=="seed" and int(r.units)>plants.MAX_SEEDS:return false
		if r.kind=="seed" and r.asset in SEED_ASSETS:
			var receipt_day:int=int(r.ecology_tick)/ecology.DAY_TICKS
			if not _seasonal_seed(r.asset,loc,receipt_day):return false
			if not seasonal_seed_history.has(r.source_id):seasonal_seed_history[r.source_id]=[]
			seasonal_seed_history[r.source_id].append([receipt_day,int(r.generation),int(r.units)])

		if r.kind=="wood":
			if int(r.units)!=int(profile.wood_capacity):return false
			# A harvested generation cannot still be a standing usable tree.
			if int(r.generation)==int(state.generation) and (state.get("stage")!="felled" or int(state.get("wood",-1))!=0):return false
			var source_generation:String=r.source_id+":"+str(int(r.generation))
			if wood_generations.has(source_generation):return false
			wood_generations[source_generation]=true
		if r.has("woodland_reserve"):
			if r.kind!="wood" or not selective_felling_enabled() or not r.woodland_reserve is Array or r.woodland_reserve.size()!=WOODLAND_RESERVE_COUNT:return false
			var prior:=""
			for witness in r.woodland_reserve:
				if not witness is Dictionary or witness.size()!=2 or not witness.get("source_id") is String:return false
				var rid:String=witness.source_id
				if rid==r.source_id or rid<=prior or not life_save.plant_locations.has(rid) or not life_save.plants.plants.has(rid):return false
				prior=rid
				var neighbor:Dictionary=life_save.plant_locations[rid]
				var tree:Dictionary=life_save.plants.plants[rid]
				if neighbor.get("asset")!=tree.get("asset") or not bindings.get(tree.asset,{}).get("lanes",{}).has("wood"):return false
				var distance:float=world.distance_m(float(loc.lat),float(loc.lon),float(neighbor.lat),float(neighbor.lon))
				var receipt_day:int=int(r.ecology_tick)/ecology.DAY_TICKS
				if not is_finite(distance) or distance>WOODLAND_RESERVE_M or int(tree.registered_tick)>receipt_day or not _whole(witness.get("generation"),0,int(tree.generation)):return false
				if not yield_totals.has(rid):yield_totals[rid]={"edible":0,"seed":0}
				if not mature_episodes.has(rid):mature_episodes[rid]={}
				_observe_mature(mature_episodes[rid],int(witness.generation),receipt_day)
		if not stock_save.external.has(r.receipt_id) or seen.has(r.receipt_id):return false
		var receipt:Dictionary=stock_save.external[r.receipt_id]
		if receipt.get("resource")!=r.resource_id or receipt.get("quantity")!=r.units or receipt.get("hour")!=r.production_hour:return false
		seen[r.receipt_id]=true
		if r.kind=="wood":total_wood+=int(r.units)
	for ext in stock_save.external:
		if str(ext).begins_with("gather:") and not seen.has(ext):return false
	# Conservative upper supply bounds from actual plant generation and days.
	# Historical animal consumption and weather-limited regrowth are not fully
	# logged, so this is an impossibility check, not reconstructed history.
	for source_id in yield_totals:
		var state:Dictionary=life_save.plants.plants[source_id]
		var profile:Dictionary=plants.profiles[state.asset]
		if not _possible_mature_episodes(state,profile,mature_episodes[source_id],plant_day):return false
		var elapsed:int=plant_day-int(state.registered_tick)
		var generation:int=int(state.generation)
		var edible_limit:int=int(profile.edible_capacity)*(generation+1)
		if not bool(profile.annual):edible_limit+=elapsed*int(profile.edible_regen_units)
		var seed_limit:int=1+generation+elapsed/maxi(1,int(profile.seed_interval_ticks))
		if seasonal_seed_history.has(source_id):
			var history:Array=seasonal_seed_history[source_id]
			history.sort_custom(func(a,b):return int(a[0])<int(b[0]) if a[0]!=b[0] else int(a[1])<int(b[1]))
			var previous_day:=-1;var day_units:=0;var cumulative:=0
			for entry in history:
				var receipt_day:=int(entry[0])
				if receipt_day!=previous_day:day_units=0;previous_day=receipt_day
				day_units+=int(entry[2]);cumulative+=int(entry[2])
				var possible:int=1+int(entry[1])+(receipt_day-int(state.registered_tick))/maxi(1,int(profile.seed_interval_ticks))
				if day_units>plants.MAX_SEEDS or cumulative>possible:return false

		if int(yield_totals[source_id].edible)+int(state.edible)>edible_limit or int(yield_totals[source_id].seed)+int(state.seeds)>seed_limit:return false
	# Prior visual-only timber cut counters may coexist; they cannot be below
	# authoritative accepted player receipts. Full biological historical yield
	# replay is not reconstructible from current regenerated stock alone.
	return total_wood<=int(life_save.get("wood_harvested",-1))

func restore(data:Dictionary)->bool:
	if not validate_snapshot(data,production.validation_external_snapshot("gather:"),ecology.source_validation_snapshot(true)):return false
	var next:Dictionary=data.receipts.duplicate(true)
	for id in next:
		for key in ["generation","units","ecology_tick","production_hour"]:next[id][key]=int(next[id][key])
		for witness in next[id].get("woodland_reserve",[]):witness.generation=int(witness.generation)
	receipts=next
	return true
