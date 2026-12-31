class_name OriginFallLocalWaterService
extends RefCounted
## Independent local non-potable water authority. No power, sanitation,
## treatment, potable supply or cloud dependency. All units are game stock.
const SCHEMA:=1
const API:=1
const BASIN_TYPE:="BLD-000032"
const FELT_TYPE:="BLD-000100"
const FELT_RECIPE:="felt"
const FELT_BLOCKER:="Process water and cloth washing are not yet simulated"
const RESOURCE:="rainwater"
const BASIN_CAPACITY:=64
const STATION_CAPACITY:=16
const MAX_CATCH_PER_DAY:=16
const MAX_EVAP_PER_DAY:=2
const FELT_WATER:=2
const REACH_M:=160.0
const MAX_TRANSFER:=10
const MAX_STAFFED_WORKERS:=32
const WATER_IDS:=["potable_water","spring_water","well_water","river_freshwater","stream_freshwater","lake_freshwater","rainwater","desalinated_water"]
const MAX_BASINS:=1024
const MAX_DELIVERIES:=10000
const MAX_ACTIVE_DELIVERIES:=64
const MAX_COLLECTIONS:=50000
const MAX_SERVICE_JOBS:=100000
const MAX_DAY:=40000000
const MAX_WEATHER_REVIEW_PER_BASIN:=31
const MAX_WEATHER_REVIEW_TOTAL:=4096
var world
var production
var construction
var valid:=false
var clock:=0
var pending:=false
var pending_ids:Array[String]=[]
var cursor:=0
var basins:Dictionary={}
var stations:Dictionary={}
var collections:Dictionary={}
var deliveries:Dictionary={}
var felt_receipts:Dictionary={}
var collection_serial:=0
var staffed_day:=-1
var _staffed_assignments:Array[Dictionary]=[]
var delivery_serial:=0
var active_delivery_ids:Array[String]=[]
var _restore_proof:Dictionary={}
var last_error:=""

func _init(w,stock,buildings)->void:
	world=w;production=stock;construction=buildings
	if w==null or stock==null or buildings==null:return
	var d:Dictionary=construction.definition(BASIN_TYPE)
	valid=stock.catalog.valid and stock.catalog.has_resource(RESOURCE) and d.get("name")=="Rainwater Catchment Pit" and d.get("role")=="water"
	clock=int(construction.current_day())

func _whole(v:Variant,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floorf(float(v))==float(v) and v>=lo and v<=hi
func _pos(lat:float,lon:float)->bool:return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI
func _fail(msg:String)->Dictionary:
	last_error=msg;return {"ok":false,"reason":msg}
func _boundary(day:int)->bool:
	return valid and not pending and day==clock and construction.current_day()==clock and not construction.pending_work() and int(production.clock)==clock*24 and not production.is_tick_pending()

func _complete_type(id:String,kind:String)->Dictionary:
	var row:Dictionary=construction.get_instance(id)
	if row.get("definition_id")!=kind or row.get("status") not in ["complete","repairing"]:return {}
	return row

func _hex(v:float)->String:
	var bytes:=PackedByteArray();bytes.resize(8);bytes.encode_double(0,v);return bytes.hex_encode()
func _from_hex(v:Variant)->Variant:
	if not v is String or v.length()!=16:return null
	for c in v:
		if not c in "0123456789abcdef":return null
	var b:PackedByteArray=v.hex_decode()
	if b.size()!=8:return null
	var f:=b.decode_double(0)
	return f if is_finite(f) else null
func _compatible(v:Variant,x:Variant)->bool:
	return x!=null and typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and (float(v)==float(x) or float(v)==float(JSON.parse_string(JSON.stringify(x,"",true,true))))

func _new_basin(row:Dictionary,day:int)->Dictionary:
	return {"instance_id":row.id,"registered_day":day,"last_day":day,"lat_bits":_hex(float(row.lat)),"lon_bits":_hex(float(row.lon)),"remaining":0,"rain_potential":0,"captured":0,"overflowed":0,"evaporated":0,"collected":0,"dispatched":0,"returned":0,"last_event":{"day":day,"opening":0,"condition":0,"operational":false,"evaporation":0,"potential":0,"accepted":0}}

func _new_station(row:Dictionary)->Dictionary:
	return {"instance_id":row.id,"lat_bits":_hex(float(row.lat)),"lon_bits":_hex(float(row.lon)),"remaining":0,"delivered":0,"spent":0}
func _basin_pos(id:String)->Array:
	if not basins.has(id):return []
	var b:Dictionary=basins[id]
	return [float(_from_hex(b.lat_bits)),float(_from_hex(b.lon_bits))]
func _climate(id:String,day:int)->Dictionary:
	var pt:=_basin_pos(id)
	return world.sample(pt[0],pt[1],180+day).get("climate",{}) if not pt.is_empty() else {}

func migrate_empty(day:int)->bool:
	# Old saves lack a water ledger, so commission only an empty stock at the
	# current compatible calendar boundary. Never retroactively create rain.
	if not valid or day<0 or day>construction.current_day():return false
	clock=day
	if day==construction.current_day() and not construction.pending_work():
		for row in construction.list_instances():
			if row.definition_id==BASIN_TYPE and row.status in ["complete","repairing"]:
				basins[row.id]=_new_basin(row,day)
	return true

func _basin_ids()->Array[String]:
	var out:Array[String]=[]
	for row in construction.list_instances():
		if row.definition_id==BASIN_TYPE and row.status in ["complete","repairing"]:out.append(row.id)
	out.sort();return out

func _tasks(day:int,for_restore:bool=false,delivery_rows:Variant=null)->Array[String]:
	var out:Array[String]=[]
	for id in _basin_ids():out.append("basin:"+id)
	var rows:Dictionary=deliveries if delivery_rows==null else delivery_rows
	var ids:Array=active_delivery_ids.duplicate() if delivery_rows==null and not for_restore else rows.keys()
	ids.sort()
	for id in ids:
		var d:Dictionary=rows[id]
		if d.status in ["in_transit","waiting"] or (for_restore and d.status=="delivered" and int(d.resolved_day)==day):
			out.append("haul:"+id)
	return out

func _weather_potential(c:Dictionary)->int:
	if c.is_empty() or bool(c.get("freeze",true)):return 0
	var mm=c.get("precipitation_mm_day",0.0)
	if typeof(mm) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(mm)) or mm<=0:return 0
	return mini(MAX_CATCH_PER_DAY,floori(float(mm)*2.0))

func _weather_evaporation(c:Dictionary,opening:int)->int:
	if bool(c.get("freeze",true)):return 0
	var amount:=0
	if bool(c.get("drought",false)):amount=2
	elif float(c.get("temperature_c",0))>25 and float(c.get("humidity",1))<.5:amount=1
	return mini(amount,opening)

func _step_basin(id:String,day:int)->void:
	var row:=_complete_type(id,BASIN_TYPE)
	if row.is_empty():return
	if not basins.has(id):
		basins[id]=_new_basin(row,day);return # no full-day capture before completion
	var b:Dictionary=basins[id]
	if int(b.last_day)>=day:return
	b.last_day=day
	var c:=_climate(id,day)
	var opening:=int(b.remaining)
	var evaporation:=_weather_evaporation(c,opening)
	var operating:bool=construction.is_operational(id)
	# Fictional abstract stock balance, not litres or an engineering sizing
	# calculation. Weather is real game climate, finite catch/day/condition.
	var condition:int=int(row.condition)
	var potential:=int(_weather_potential(c)*condition/10000) if operating else 0
	var accepted:=mini(potential,BASIN_CAPACITY-opening+evaporation)
	b.remaining=opening-evaporation+accepted;b.evaporated+=evaporation
	b.rain_potential+=potential;b.captured+=accepted;b.overflowed+=potential-accepted
	b.last_event={"day":day,"opening":opening,"condition":condition,"operational":operating,"evaporation":evaporation,"potential":potential,"accepted":accepted}

func _local_land_route(a:Array,b:Array,day:int)->bool:
	var distance:float=world.distance_m(a[0],a[1],b[0],b[1])
	if not is_finite(distance) or distance>REACH_M:return false
	if world.has_method("valid_location") and (not world.valid_location(a[0],a[1]) or not world.valid_location(b[0],b[1])):return false
	var dl:=fposmod(float(b[1])-float(a[1])+PI,TAU)-PI
	var bearing:=atan2(sin(dl)*cos(float(b[0])),cos(float(a[0]))*sin(float(b[0]))-sin(float(a[0]))*cos(float(b[0]))*cos(dl))
	# Bounded dry-route assessment for manual local hauling, not a general
	# road system or animated carrier. Check actual terrain in ~10 m steps.
	var segments:=maxi(1,ceili(distance/10.0))
	for i in range(segments+1):
		var stride:=distance*float(i)/segments
		var p:Array=[lerpf(a[0],b[0],float(i)/segments),lerpf(a[1],b[1],float(i)/segments)] if world.has_method("virtual_contract") else world.geodesic(a[0],a[1],stride*sin(bearing),stride*cos(bearing))
		var sample:Dictionary=world.sample(p[0],p[1],180+day)
		var cost:float=sample.get("travel_cost",INF)
		if sample.get("water","unknown")!="none" or not is_finite(cost) or cost>4.0 or "steep terrain" in sample.get("hazards",[]):return false
	return true

func _step_haul(id:String,day:int)->void:
	var d:Dictionary=deliveries[id]
	if d.status not in ["in_transit","waiting"] or int(d.due_day)>day:return
	if not construction.is_operational(d.destination):
		d.status="waiting";return
	var station:Dictionary=stations[d.destination]
	var pt:=_basin_pos(d.source)
	var target:Array=[float(_from_hex(station.lat_bits)),float(_from_hex(station.lon_bits))]
	if not _local_land_route(pt,target,day) or int(station.remaining)+int(d.units)>STATION_CAPACITY:
		d.status="waiting";return
	station.remaining+=int(d.units);station.delivered+=int(d.units)
	d.status="delivered";d.resolved_day=day;active_delivery_ids.erase(id)

func advance_budget(day:int,budget:int)->Dictionary:
	if not valid or budget<=0 or day<clock or day>clock+1 or day>construction.current_day() or construction.pending_work() or production.is_tick_pending():
		return {"clock":clock,"work":0,"complete":day==clock and not pending}
	if day==clock:return {"clock":clock,"work":0,"complete":not pending}
	var work:=0
	if not pending:
		pending_ids=_tasks(day);cursor=0;pending=true
		if pending_ids.is_empty():clock=day;pending=false;return {"clock":clock,"work":1,"complete":true}
	while cursor<pending_ids.size() and work<budget:
		var token:String=pending_ids[cursor]
		if token.begins_with("basin:"):_step_basin(token.substr(6),day)
		else:_step_haul(token.substr(5),day)
		cursor+=1;work+=1
	if cursor==pending_ids.size():
		clock=day;pending=false;cursor=0;pending_ids.clear()
	return {"clock":clock,"work":work,"complete":clock==day and not pending}

func _collection_id(n:int)->String:return "utility:rain:"+str(world.world_seed)+":manual:"+str(n)
func basin_quote(id:String,lat:float,lon:float,day:int)->Dictionary:
	if not _boundary(day):return _fail("Wait for completed utility calendar")
	var row:=_complete_type(id,BASIN_TYPE)
	if row.is_empty() or not construction.is_operational(id) or not basins.has(id):return _fail("Complete and operational rainwater catchment required")
	var pt:=_basin_pos(id)
	if not _pos(lat,lon) or world.distance_m(lat,lon,pt[0],pt[1])>REACH_M:return _fail("Move within local collection reach")
	if bool(_climate(id,day).get("freeze",true)):return _fail("Basin water frozen; no liquid collection")
	var available:=mini(int(basins[id].remaining),production.MAX_STOCK-production.available(RESOURCE))
	if available<=0:return _fail("No accessible rainwater stock or destination capacity")
	return {"ok":true,"instance_id":id,"resource_id":RESOURCE,"available":available,"capacity":BASIN_CAPACITY,"potable":false}

## Exact next ordinary manual collection availability. A full history or
## unavailable destination receipt is not a green water-access service even
## when physical rainwater remains in the basin. Preserve owner error state.
func manual_collection_quote(id:String,lat:float,lon:float,day:int)->Dictionary:
	var prior_error:=last_error
	var q:=basin_quote(id,lat,lon,day)
	last_error=prior_error
	if not q.ok:return q
	if collection_serial>=MAX_COLLECTIONS:return {"ok":false,"reason":"Collection history capacity reached; existing water remains held"}
	var units:=mini(MAX_TRANSFER,int(q.available))
	if units<=0 or not production.can_credit_external(RESOURCE,units,_collection_id(collection_serial+1)):return {"ok":false,"reason":"Communal stock or production receipt capacity cannot accept collection"}
	q["collect_units"]=units
	return q

func collect(id:String,units:int,lat:float,lon:float,day:int,request_serial:int)->Dictionary:
	return _collect(id,units,lat,lon,day,request_serial,"")

# Internal raw-water tank transfer acquisition. Stock and destination escrow
# are one production-ledger transaction; the ordinary basin history remains
# the sole source of captured rain.
func collect_to_reservation(id:String,units:int,lat:float,lon:float,day:int,request_serial:int,reservation_id:String)->Dictionary:
	if not reservation_id.begins_with("raw-water-tank:"):return _fail("Invalid raw-water tank reservation")
	return _collect(id,units,lat,lon,day,request_serial,"",reservation_id)

func _collect(id:String,units:int,lat:float,lon:float,day:int,request_serial:int,worker_id:String,held_receipt:String="")->Dictionary:
	if request_serial<1 or request_serial>MAX_COLLECTIONS:return _fail("Invalid collection serial")
	var key:="manual:"+str(request_serial)
	if collections.has(key):
		var old:Dictionary=collections[key]
		if old.instance_id!=id or int(old.units)!=units or old.get("worker_id","")!=worker_id or old.get("held_receipt","")!=held_receipt:return _fail("Conflicting collection replay")
		var result:=old.duplicate(true);result.ok=true;result.replayed=true;return result
	if request_serial!=collection_serial+1 or units<1 or units>MAX_TRANSFER:return _fail("Invalid collection quantity or order")
	var q:=basin_quote(id,lat,lon,day)
	if not q.ok or units>int(q.available):return _fail(q.get("reason","Insufficient finite basin stock"))
	var receipt_id:=_collection_id(request_serial)
	if held_receipt.is_empty():
		if not production.can_credit_external(RESOURCE,units,receipt_id) or not production.credit_external(RESOURCE,units,receipt_id):return _fail("Production destination cannot accept collection")
	elif not worker_id.is_empty() or not production.credit_external_reserved(RESOURCE,units,receipt_id,held_receipt):return _fail("Atomic collection ownership failed")
	var b:Dictionary=basins[id];b.remaining-=units;b.collected+=units
	var row={"request_id":key,"receipt_id":receipt_id,"instance_id":id,"resource_id":RESOURCE,"units":units,"day":day,"production_hour":int(production.clock)}
	if not worker_id.is_empty():row.worker_id=worker_id
	if not held_receipt.is_empty():row.held_receipt=held_receipt
	collections[key]=row;collection_serial=request_serial
	var result:=row.duplicate(true);result.ok=true;result.replayed=false;return result

func _worker_id_ok(id:Variant)->bool:
	if not id is String or id.is_empty() or id.length()>128:return false
	for c in id:
		if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:_-":return false
	return true

func staffed_assignments(day:int)->Array[Dictionary]:
	return _staffed_assignments.duplicate(true) if day==staffed_day else []

func staffed_receipt(receipt_id:String)->Dictionary:
	var prefix:=_collection_id(0).trim_suffix("0")
	if not receipt_id.begins_with(prefix):return {}
	var suffix:=receipt_id.substr(prefix.length())
	if not suffix.is_valid_int() or suffix.length()>8:return {}
	var serial:=int(suffix)
	if serial<1 or serial>MAX_COLLECTIONS or receipt_id!=_collection_id(serial):return {}
	var row:Dictionary=collections.get("manual:"+str(serial),{})
	if not row.has("worker_id"):return {}
	return {"day":int(row.day),"entity_id":str(row.worker_id),"building_id":str(row.instance_id),"units":int(row.units),"receipt_id":str(row.receipt_id)}

func _staffed_result(day:int,replayed:bool)->Dictionary:
	var rows:=staffed_assignments(day)
	var units:=0
	for row in rows:units+=int(row.units)
	return {"ok":true,"day":day,"assignments":rows,"collected":units,"replayed":replayed}

func collect_for_workers(day:int,worker_ids:Array,lat:float,lon:float,target_units:int)->Dictionary:
	# Only the session's daily named-work authority may supply admitted free
	# workers. No citizen is hired, moved or assigned by this utility owner.
	# One bounded raw-water shift per person; physical stock and receipts are
	# exactly shared with manual basin collection and felt service.
	if not _boundary(day) or day<1 or not _pos(lat,lon) or target_units<0 or target_units>production.MAX_STOCK or worker_ids.size()>MAX_STAFFED_WORKERS:return _fail("Invalid staffed collection boundary")
	var seen:Dictionary={}
	for id in worker_ids:
		if not _worker_id_ok(id) or seen.has(id):return _fail("Invalid or duplicate water worker")
		seen[id]=true
	if staffed_day==day:
		for row in _staffed_assignments:
			if not seen.has(row.entity_id):return _fail("Conflicting staffed collection replay")
		return _staffed_result(day,true)
	if staffed_day>day:return _fail("Stale water collection shift")
	staffed_day=day;_staffed_assignments.clear()
	var owned:=0
	for id in WATER_IDS:
		if production.catalog.has_resource(id):owned+=production.available(id)
	var needed:=maxi(0,target_units-owned)
	if needed==0 or worker_ids.is_empty():return _staffed_result(day,false)
	# Preselect sites once. Tie breaks use stable construction IDs; no scan
	# of all terrain or creation of a groundwater source. This is a bounded
	# abstract round-trip from the authoritative settlement, not NPC travel.
	var candidates:Array[String]=[]
	var ids:Array=basins.keys();ids.sort()
	for id in ids:
		var q:=basin_quote(str(id),lat,lon,day)
		if q.ok and _local_land_route([lat,lon],_basin_pos(str(id)),day):candidates.append(str(id))
		if candidates.size()>=MAX_STAFFED_WORKERS:break
	var index:=0
	for worker in worker_ids:
		if needed<=0 or collection_serial>=MAX_COLLECTIONS:break
		while index<candidates.size():
			var id:=candidates[index]
			var q:=basin_quote(id,lat,lon,day)
			if not q.ok:index+=1;continue
			var units:=mini(MAX_TRANSFER,mini(needed,int(q.available)))
			var result:=_collect(id,units,lat,lon,day,collection_serial+1,worker)
			if not result.ok:return _staffed_result(day,false)
			_staffed_assignments.append({"entity_id":worker,"building_id":id,"units":units,"receipt_id":result.receipt_id})
			needed-=units
			break
		if index>=candidates.size():break
	return _staffed_result(day,false)

func _incoming(id:String)->int:
	var units:=0
	for key in active_delivery_ids:
		var d:Dictionary=deliveries[key]
		if d.destination==id:units+=int(d.units)
	return units
func _active_deliveries()->int:
	return active_delivery_ids.size()

func haul_quote(source:String,destination:String,lat:float,lon:float,day:int)->Dictionary:
	if not _boundary(day):return _fail("Wait for completed utility calendar")
	if not _pos(lat,lon) or not basins.has(source) or _complete_type(source,BASIN_TYPE).is_empty() or not construction.is_operational(source):return _fail("Complete local basin required")
	var dest:=_complete_type(destination,FELT_TYPE)
	if dest.is_empty() or not construction.is_operational(destination):return _fail("Complete operational felt workshop required")
	var pt:=_basin_pos(source)
	var dest_lat:float=dest.lat;var dest_lon:float=dest.lon
	if stations.has(destination):
		dest_lat=float(_from_hex(stations[destination].lat_bits));dest_lon=float(_from_hex(stations[destination].lon_bits))
	if world.distance_m(lat,lon,pt[0],pt[1])>REACH_M or world.distance_m(lat,lon,dest_lat,dest_lon)>REACH_M or world.distance_m(pt[0],pt[1],dest_lat,dest_lon)>REACH_M:
		return _fail("Both facilities and haul route must be within local reach")
	if not _local_land_route(pt,[dest_lat,dest_lon],day):return _fail("Local dry haul route is inaccessible")
	if bool(_climate(source,day).get("freeze",true)):return _fail("Basin water frozen")
	var remaining:=int(stations.get(destination,{}).get("remaining",0))
	var available:=mini(int(basins[source].remaining),STATION_CAPACITY-remaining-_incoming(destination))
	if available<=0 or _active_deliveries()>=MAX_ACTIVE_DELIVERIES:return _fail("Finite stock, station capacity or active haul limit")
	return {"ok":true,"source":source,"destination":destination,"available":available,"arrival_day":day+1,"potable":false}

func haul(source:String,destination:String,units:int,lat:float,lon:float,day:int,request_serial:int)->Dictionary:
	if request_serial<1 or request_serial>MAX_DELIVERIES:return _fail("Invalid haul serial")
	var id:="HAUL-%08d"%request_serial
	if deliveries.has(id):
		var old:Dictionary=deliveries[id]
		if old.source!=source or old.destination!=destination or int(old.units)!=units:return _fail("Conflicting haul replay")
		var result:=old.duplicate(true);result.ok=true;result.replayed=true;return result
	if request_serial!=delivery_serial+1 or units<1 or units>MAX_TRANSFER:return _fail("Invalid haul quantity or order")
	var q:=haul_quote(source,destination,lat,lon,day)
	if not q.ok or units>int(q.available):return _fail(q.get("reason","Insufficient finite local capacity"))
	var basin:Dictionary=basins[source];basin.remaining-=units;basin.dispatched+=units
	if not stations.has(destination):stations[destination]=_new_station(_complete_type(destination,FELT_TYPE))
	var row={"id":id,"source":source,"destination":destination,"units":units,"requested_day":day,"due_day":day+1,"status":"in_transit","resolved_day":-1}
	deliveries[id]=row;delivery_serial=request_serial;active_delivery_ids.insert(active_delivery_ids.bsearch(id),id)
	var result:=row.duplicate(true);result.ok=true;result.replayed=false;return result

func cancel_haul(id:String,lat:float,lon:float,day:int)->Dictionary:
	if not _boundary(day) or not deliveries.has(id):return _fail("Haul unavailable")
	var d:Dictionary=deliveries[id]
	if d.status not in ["in_transit","waiting"]:return _fail("Haul already resolved")
	var pt:=_basin_pos(d.source)
	if not _pos(lat,lon) or pt.is_empty() or world.distance_m(lat,lon,pt[0],pt[1])>REACH_M or not construction.is_operational(d.source):return _fail("Return requires reachable operational basin")
	var basin:Dictionary=basins[d.source]
	if int(basin.remaining)+int(d.units)>BASIN_CAPACITY:return _fail("Basin full; water remains held in haul")
	basin.remaining+=int(d.units);basin.returned+=int(d.units)
	d.status="cancelled";d.resolved_day=day;active_delivery_ids.erase(id)
	return {"ok":true,"id":id,"returned":int(d.units)}

func exact_felt_type(instance_id:String,recipe_id:String,blockers:Array)->bool:
	return recipe_id==FELT_RECIPE and blockers==[FELT_BLOCKER] and not _complete_type(instance_id,FELT_TYPE).is_empty()

func quote_felt(id:String)->Dictionary:
	if not _boundary(construction.current_day()) or not construction.is_operational(id) or _complete_type(id,FELT_TYPE).is_empty():return _fail("Wait for local felt water service")
	if felt_receipts.size()>=MAX_SERVICE_JOBS or int(stations.get(id,{}).get("remaining",0))<FELT_WATER:return _fail("Requires 2 delivered local raw-water service units; haul finite rainwater first")
	return {"ok":true,"required_water":FELT_WATER,"available_water":int(stations[id].remaining),"water_potable":false}

func begin_felt(job_id:String,id:String)->bool:
	if not quote_felt(id).ok or felt_receipts.has(job_id):return false
	stations[id].remaining-=FELT_WATER
	felt_receipts[job_id]={"job_id":job_id,"station":id,"units":FELT_WATER,"day":clock,"status":"provisional"}
	return true

func finish_felt(job_id:String,accepted:bool)->void:
	# Synchronous within the single authoritative job-admission transaction.
	# If stock/job admission fails, exactly return pre-reserved service water.
	var receipt:Dictionary=felt_receipts[job_id]
	if accepted:
		receipt.status="spent";stations[receipt.station].spent+=int(receipt.units)
	else:
		stations[receipt.station].remaining+=int(receipt.units);felt_receipts.erase(job_id)

func snapshot()->Dictionary:
	return {"schema":SCHEMA,"rules":"finite_local_rawwater_felt_v1","seed":str(world.world_seed),"clock":clock,"pending":pending,"pending_ids":pending_ids.duplicate(),"cursor":cursor,"basins":basins.duplicate(true),"stations":stations.duplicate(true),"collections":collections.duplicate(true),"collection_serial":collection_serial,"staffed_day":staffed_day,"deliveries":deliveries.duplicate(true),"delivery_serial":delivery_serial,"felt_receipts":felt_receipts.duplicate(true)}

func _felt_proof(raw:Dictionary)->Variant:
	# Preflight only against exact restored production jobs. Full local source,
	# transit and spent conservation is checked later with restored buildings.
	var receipts=raw.get("felt_receipts",{})
	if not receipts is Dictionary or receipts.size()>MAX_SERVICE_JOBS:return null
	var proof:Dictionary={}
	for id in receipts:
		var r=receipts[id]
		if not id is String or not id.begins_with("BUILDJOB-") or not r is Dictionary or r.get("job_id")!=id or r.get("status")!="spent" or not r.get("station") is String or not _whole(r.get("units"),FELT_WATER,FELT_WATER) or not _whole(r.get("day"),0,MAX_DAY):return null
		var j:Dictionary=production.validation_job(id)
		if j.is_empty() or j.get("recipe_id")!=FELT_RECIPE or j.get("station_type")!=FELT_TYPE or j.get("station_instance")!=r.station or int(j.started_at)!=int(r.day)*24:return null
		proof[id]=r.station
	# Exact matching job identities only; every restored job was already
	# independently validated by Production.restore(). The owner still
	# rejects every matching job whose service proof is missing.
	for id in production.validation_job_ids_matching("BUILDJOB-",FELT_TYPE,FELT_RECIPE):
		if not proof.has(id):return null
	return proof

func prepare_restore(raw:Dictionary)->bool:
	_restore_proof={}
	if not valid:return false
	if not raw.is_empty() and (raw.get("schema")!=SCHEMA or raw.get("rules")!="finite_local_rawwater_felt_v1" or raw.get("seed")!=str(world.world_seed)):return false
	var proof:Variant=_felt_proof(raw)
	if proof==null:return false
	_restore_proof=proof
	return true

func can_restore_felt(job:Dictionary)->bool:
	return job.get("recipe_id")==FELT_RECIPE and job.get("station_type")==FELT_TYPE and _restore_proof.get(job.get("id"))==job.get("station_instance")

func _validate_coords(r:Dictionary,building:Dictionary)->bool:
	var lat:Variant=_from_hex(r.get("lat_bits"));var lon:Variant=_from_hex(r.get("lon_bits"))
	return _compatible(building.get("lat"),lat) and _compatible(building.get("lon"),lon) and _pos(float(lat),float(lon))

func _manual_sequence(rows:Dictionary,n:Variant,cap:int,format:String)->bool:
	if not _whole(n,0,cap) or rows.size()!=int(n):return false
	for i in range(1,int(n)+1):
		if not rows.has(format%i):return false
	return true

func _event_end(r:Dictionary)->int:
	var ev=r.get("last_event")
	if not ev is Dictionary or ev.get("day")!=r.last_day or not _whole(ev.get("opening"),0,BASIN_CAPACITY) or not _whole(ev.get("condition"),0,10000) or not ev.get("operational") is bool or not _whole(ev.get("evaporation"),0,MAX_EVAP_PER_DAY) or not _whole(ev.get("potential"),0,MAX_CATCH_PER_DAY) or not _whole(ev.get("accepted"),0,MAX_CATCH_PER_DAY):return -1
	if r.registered_day==r.last_day:
		# Commissioned empty, no pre-construction weather credit.
		if ev.opening!=0 or ev.condition!=0 or ev.operational or ev.evaporation!=0 or ev.potential!=0 or ev.accepted!=0:return -1
		return 0
	var c:Dictionary=world.sample(float(_from_hex(r.lat_bits)),float(_from_hex(r.lon_bits)),180+int(ev.day)).get("climate",{})
	if ev.operational and int(ev.condition)<3000:return -1
	var evap:=_weather_evaporation(c,int(ev.opening))
	var potential:=int(_weather_potential(c)*int(ev.condition)/10000) if ev.operational else 0
	var accepted:=mini(potential,BASIN_CAPACITY-int(ev.opening)+evap)
	if int(ev.evaporation)!=evap or int(ev.potential)!=potential or int(ev.accepted)!=accepted or int(r.rain_potential)<potential or int(r.captured)<accepted or int(r.evaporated)<evap or int(r.overflowed)<potential-accepted:return -1
	return int(ev.opening)-evap+accepted

func restore(s:Dictionary)->bool:
	if not valid or s.get("schema")!=SCHEMA or s.get("rules")!="finite_local_rawwater_felt_v1" or s.get("seed")!=str(world.world_seed):return false
	if not _whole(s.get("clock"),0,construction.current_day()) or not s.get("pending") is bool or not s.get("pending_ids") is Array or not _whole(s.get("cursor"),0,s.pending_ids.size()):return false
	for key in ["basins","stations","collections","deliveries","felt_receipts"]:
		if not s.get(key) is Dictionary:return false
	if s.basins.size()>MAX_BASINS or s.stations.size()>MAX_BASINS or not _manual_sequence(s.collections,s.get("collection_serial"),MAX_COLLECTIONS,"manual:%d") or not _manual_sequence(s.deliveries,s.get("delivery_serial"),MAX_DELIVERIES,"HAUL-%08d"):return false
	var proof:Variant=_felt_proof(s)
	if proof==null:return false
	var today:int=int(s.clock);var upper_day:=today+(1 if s.pending else 0)
	if not _whole(s.get("staffed_day",-1),-1,today) or s.get("staffed_day",-1)==0:return false
	var saved_staffed_day:int=int(s.get("staffed_day",-1));var saved_assignments:Array[Dictionary]=[];var staff_seen:Dictionary={};var staff_seen_day:=-1
	if upper_day>construction.current_day():return false
	var basin_collect:Dictionary={};var basin_dispatch:Dictionary={};var basin_return:Dictionary={}
	var station_deliver:Dictionary={};var station_spent:Dictionary={};var station_incoming:Dictionary={};var station_references:Dictionary={}
	var event_end:Dictionary={};var last_collect:Dictionary={};var last_dispatch:Dictionary={};var last_return:Dictionary={}
	var weather_budget:=MAX_WEATHER_REVIEW_TOTAL
	var basin_ids:Array=s.basins.keys();basin_ids.sort()
	for id in basin_ids:
		var r=s.basins[id];var facility:=_complete_type(str(id),BASIN_TYPE)
		if not r is Dictionary or r.get("instance_id")!=id or facility.is_empty() or not _validate_coords(r,facility):return false
		if not _whole(r.get("registered_day"),0,upper_day) or not _whole(r.get("last_day"),int(r.registered_day),upper_day) or not _whole(r.get("remaining"),0,BASIN_CAPACITY):return false
		for key in ["rain_potential","captured","overflowed","evaporated","collected","dispatched","returned"]:
			if not _whole(r.get(key),0,1000000000):return false
		var elapsed:int=int(r.last_day)-int(r.registered_day)
		if int(r.rain_potential)>elapsed*MAX_CATCH_PER_DAY or int(r.evaporated)>elapsed*MAX_EVAP_PER_DAY or int(r.captured)+int(r.overflowed)!=int(r.rain_potential):return false
		if int(r.captured)+int(r.returned)-int(r.evaporated)-int(r.collected)-int(r.dispatched)!=int(r.remaining):return false
		var finish:=_event_end(r)
		if finish<0:return false
		event_end[id]=finish
		# Validate the actual recent deterministic weather envelope, never
		# recompute centuries of history on a low-memory device. Older days
		# retain the explicit conservative per-day bound.
		var reviewed:=mini(elapsed,mini(weather_budget,MAX_WEATHER_REVIEW_PER_BASIN))
		var ceiling:=(elapsed-reviewed)*MAX_CATCH_PER_DAY
		for past in range(int(r.last_day)-reviewed+1,int(r.last_day)+1):
			var c:Dictionary=world.sample(float(_from_hex(r.lat_bits)),float(_from_hex(r.lon_bits)),180+past).get("climate",{})
			ceiling+=_weather_potential(c)
		weather_budget-=reviewed
		if int(r.rain_potential)>ceiling:return false
	for id in s.stations:
		var r=s.stations[id];var facility:=_complete_type(str(id),FELT_TYPE)
		if not r is Dictionary or r.get("instance_id")!=id or facility.is_empty() or not _validate_coords(r,facility):return false
		if not _whole(r.get("remaining"),0,STATION_CAPACITY) or not _whole(r.get("delivered"),0,MAX_DELIVERIES*MAX_TRANSFER) or not _whole(r.get("spent"),0,MAX_SERVICE_JOBS*FELT_WATER) or int(r.delivered)-int(r.spent)!=int(r.remaining):return false
	var seen:Dictionary={};var held_seen:Dictionary={};var previous_day:=-1
	for n in range(1,int(s.collection_serial)+1):
		var id:="manual:"+str(n);var r=s.collections[id]
		if not r is Dictionary or r.get("request_id")!=id or r.get("receipt_id")!=_collection_id(n) or r.get("resource_id")!=RESOURCE or not s.basins.has(r.get("instance_id")) or not _whole(r.get("units"),1,MAX_TRANSFER):return false
		if not _whole(r.get("day"),int(s.basins[r.instance_id].registered_day)+1,today) or int(r.day)<previous_day or r.get("production_hour")!=int(r.day)*24:return false
		previous_day=int(r.day)
		if r.has("worker_id"):
			if not _worker_id_ok(r.worker_id) or int(r.day)>saved_staffed_day:return false
			if staff_seen_day!=int(r.day):staff_seen_day=int(r.day);staff_seen.clear()
			if staff_seen.has(r.worker_id) or staff_seen.size()>=MAX_STAFFED_WORKERS:return false
			staff_seen[r.worker_id]=true
			if int(r.day)==saved_staffed_day:saved_assignments.append({"entity_id":str(r.worker_id),"building_id":str(r.instance_id),"units":int(r.units),"receipt_id":str(r.receipt_id)})
		if r.has("held_receipt"):
			if r.has("worker_id") or not r.held_receipt is String or not r.held_receipt.begins_with("raw-water-tank:") or held_seen.has(r.held_receipt):return false
			var held:Dictionary=production.reservation(r.held_receipt)
			if held.get("status") not in ["reserved","released"] or held.get("requirements")!={RESOURCE:int(r.units)} or int(held.get("hour",-1))!=int(r.production_hour):return false
			held_seen[r.held_receipt]=true
		if not production.validation_external_matches(r.receipt_id,RESOURCE,r.units,r.production_hour):return false
		seen[r.receipt_id]=true;basin_collect[r.instance_id]=int(basin_collect.get(r.instance_id,0))+int(r.units)
		if int(r.day)==int(s.basins[r.instance_id].last_day):last_collect[r.instance_id]=int(last_collect.get(r.instance_id,0))+int(r.units)
	# Include every rain namespace, not just this world's seed. An unrelated
	# or forged rain credit remains an orphan and still rejects the restore.
	for id in production.validation_external_ids_matching("utility:rain:"):
		if not seen.has(id):return false
	var active:=0;previous_day=-1
	for n in range(1,int(s.delivery_serial)+1):
		var id:="HAUL-%08d"%n;var r=s.deliveries[id]
		if not r is Dictionary or r.get("id")!=id or not s.basins.has(r.get("source")) or not s.stations.has(r.get("destination")) or not _whole(r.get("units"),1,MAX_TRANSFER):return false
		if not _whole(r.get("requested_day"),int(s.basins[r.source].registered_day)+1,today) or int(r.requested_day)<previous_day or r.get("due_day")!=int(r.requested_day)+1 or r.status not in ["in_transit","waiting","delivered","cancelled"]:return false
		previous_day=int(r.requested_day)
		var bs:Dictionary=s.basins[r.source];var st:Dictionary=s.stations[r.destination]
		if world.distance_m(float(_from_hex(bs.lat_bits)),float(_from_hex(bs.lon_bits)),float(_from_hex(st.lat_bits)),float(_from_hex(st.lon_bits)))>REACH_M:return false
		basin_dispatch[r.source]=int(basin_dispatch.get(r.source,0))+int(r.units)
		if int(r.requested_day)==int(bs.last_day):last_dispatch[r.source]=int(last_dispatch.get(r.source,0))+int(r.units)
		station_references[r.destination]=true
		if r.status in ["in_transit","waiting"]:
			if r.get("resolved_day")!=-1:return false
			if r.status=="in_transit" and int(r.due_day)<=today:return false
			if r.status=="waiting" and int(r.due_day)>upper_day:return false
			station_incoming[r.destination]=int(station_incoming.get(r.destination,0))+int(r.units);active+=1
		elif r.status=="cancelled":
			if not _whole(r.get("resolved_day"),int(r.requested_day),today):return false
			basin_return[r.source]=int(basin_return.get(r.source,0))+int(r.units)
			if int(r.resolved_day)==int(bs.last_day):last_return[r.source]=int(last_return.get(r.source,0))+int(r.units)
		else:
			if not _whole(r.get("resolved_day"),int(r.due_day),upper_day):return false
			station_deliver[r.destination]=int(station_deliver.get(r.destination,0))+int(r.units)
	if active>MAX_ACTIVE_DELIVERIES:return false
	for id in s.felt_receipts:
		var r:Dictionary=s.felt_receipts[id]
		if not s.stations.has(r.station) or int(r.day)>today:return false
		station_spent[r.station]=int(station_spent.get(r.station,0))+FELT_WATER
	for id in s.basins:
		var r:Dictionary=s.basins[id]
		if int(r.collected)!=int(basin_collect.get(id,0)) or int(r.dispatched)!=int(basin_dispatch.get(id,0)) or int(r.returned)!=int(basin_return.get(id,0)):return false
		if int(event_end[id])-int(last_collect.get(id,0))-int(last_dispatch.get(id,0))+int(last_return.get(id,0))!=int(r.remaining):return false
	for id in s.stations:
		var r:Dictionary=s.stations[id]
		if not station_references.has(id) or int(r.delivered)!=int(station_deliver.get(id,0)) or int(r.spent)!=int(station_spent.get(id,0)) or int(r.remaining)+int(station_incoming.get(id,0))>STATION_CAPACITY:return false
	if s.pending:
		var expected:=_tasks(upper_day,true,s.deliveries)
		if s.pending_ids!=expected or int(s.cursor)>=expected.size():return false
		var processed:Dictionary={}
		for i in range(int(s.cursor)):processed[expected[i]]=true
		for id in _basin_ids():
			var processed_basin:bool=processed.has("basin:"+id)
			if not s.basins.has(id):
				if processed_basin:return false
			elif int(s.basins[id].last_day)!=today+(1 if processed_basin else 0):return false
		for id in s.deliveries:
			var r:Dictionary=s.deliveries[id]
			if r.status=="delivered" and int(r.resolved_day)==upper_day and not processed.has("haul:"+id):return false
			if processed.has("haul:"+id) and r.status=="in_transit":return false
	else:
		if not s.pending_ids.is_empty() or int(s.cursor)!=0:return false
		for id in s.basins:
			if int(s.basins[id].last_day)!=today:return false
		if today==construction.current_day() and not construction.pending_work():
			for id in _basin_ids():
				if not s.basins.has(id):return false
	# Atomic validated owner replacement.
	basins=s.basins.duplicate(true);stations=s.stations.duplicate(true);collections=s.collections.duplicate(true);deliveries=s.deliveries.duplicate(true);felt_receipts=s.felt_receipts.duplicate(true)
	for r in basins.values():
		for k in ["registered_day","last_day","remaining","rain_potential","captured","overflowed","evaporated","collected","dispatched","returned"]:r[k]=int(r[k])
		for k in ["day","opening","condition","evaporation","potential","accepted"]:r.last_event[k]=int(r.last_event[k])
	for r in stations.values():
		for k in ["remaining","delivered","spent"]:r[k]=int(r[k])
	for r in collections.values():
		for k in ["units","day","production_hour"]:r[k]=int(r[k])
	for r in deliveries.values():
		for k in ["units","requested_day","due_day","resolved_day"]:r[k]=int(r[k])
	for r in felt_receipts.values():
		for k in ["units","day"]:r[k]=int(r[k])
	active_delivery_ids.clear()
	for id in deliveries:
		if deliveries[id].status in ["in_transit","waiting"]:active_delivery_ids.append(id)
	active_delivery_ids.sort()
	staffed_day=saved_staffed_day;_staffed_assignments=saved_assignments
	collection_serial=int(s.collection_serial);delivery_serial=int(s.delivery_serial);clock=today;pending=bool(s.pending);cursor=int(s.cursor);pending_ids.assign(s.pending_ids);_restore_proof={}
	return true

func summary()->Dictionary:
	var captured:=0;var basin_stock:=0;var station_stock:=0;var carried:=0;var spent:=0;var collected:=0;var evaporated:=0
	for b in basins.values():
		captured+=int(b.captured);basin_stock+=int(b.remaining);collected+=int(b.collected);evaporated+=int(b.evaporated)
	for r in stations.values():station_stock+=int(r.remaining);spent+=int(r.spent)
	for d in deliveries.values():
		if d.status in ["in_transit","waiting"]:carried+=int(d.units)
	return {"raw_water_only":true,"basins":basins.size(),"stations":stations.size(),"captured":captured,"basin_stock":basin_stock,"station_stock":station_stock,"in_transit":carried,"collected":collected,"spent":spent,"evaporated":evaporated,"conserved":captured==basin_stock+station_stock+carried+collected+spent+evaporated,"clock":clock}


func view(instance_id:String,lat:float,lon:float,day:int)->Dictionary:
	var building:Dictionary=construction.get_instance(instance_id)
	if building.get("definition_id")==BASIN_TYPE:
		var q:=manual_collection_quote(instance_id,lat,lon,day)
		var b:Dictionary=basins.get(instance_id,{})
		return {"kind":"rain_basin","remaining":int(b.get("remaining",0)),"capacity":BASIN_CAPACITY,"collected":int(b.get("collected",0)),"captured":int(b.get("captured",0)),"available":int(q.get("available",0)),"collect_units":int(q.get("collect_units",0)),"ready":bool(q.ok),"reason":q.get("reason",""),"reach_m":REACH_M,"potable":false}
	if building.get("definition_id")==FELT_TYPE:
		var b:Dictionary=stations.get(instance_id,{})
		return {"kind":"felt_station","remaining":int(b.get("remaining",0)),"capacity":STATION_CAPACITY,"in_transit":_incoming(instance_id),"spent":int(b.get("spent",0)),"required_per_felt":FELT_WATER,"potable":false}
	return {}
