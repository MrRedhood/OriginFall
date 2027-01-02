extends RefCounted
## Finite, player-commanded local raw-water transfers. A transfer has one
## original collected basin receipt and one exclusive held stock reservation;
## waiting/delivered state never changes physical ownership or invents water.
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Tanks=preload("res://game/scripts/city_raw_water_catalog.gd")
const WaterService=preload("res://game/scripts/local_water_service.gd")
const SCHEMA:=1
const MAX_TRANSFERS:=4096
const MAX_ACTIVE:=64
const MAX_UNITS:=10
const REACH_M:=160.0
const MAX_DAY:=40000000
const RESOURCE:="rainwater"
const UI_SOURCE_LIMIT:=16
const UI_LOT_LIMIT:=24
const UI_CACHE_LIMIT:=8
var _world
var _stock
var _owner
var _water
var last_day:=0
var start_day:=0
var serial:=0
var _rows:Dictionary={}
var _active:Array[String]=[]
var _tank_units:Dictionary={}
var _tank_pending:Dictionary={}
var _tank_lot_ids:Dictionary={}
var _source_cache:Dictionary={}
var _source_mru:Array[String]=[]

## One exact manual-access range for placement and menu previews. Other
## water-looking exteriors have no supported manual collection/withdrawal.
static func manual_reach(definition_id:String)->float:
	if definition_id==WaterService.BASIN_TYPE:return WaterService.REACH_M
	return REACH_M if definition_id in Tanks.active_ids() else 0.0

func _init(world,production,construction,water)->void:
	_world=world;_stock=production;_owner=construction;_water=water
func synchronized(day:int)->bool:return last_day==day
func _error(msg:String)->Dictionary:return {"ok":false,"reason":msg}
func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and v>=lo and v<=hi
func _id(n:int)->String:return "TANK-%06d"%n
func _receipt(n:int)->String:return "raw-water-tank:%s:%d"%[str(_world.world_seed),n]
func _point(row:Dictionary)->Array:return [float(row.lat),float(row.lon)]
func _boundary(day:int)->bool:return _water!=null and _water._boundary(day) and day==last_day
func _near(a:Array,b:Array)->bool:
	var dist:float=_world.distance_m(a[0],a[1],b[0],b[1])
	return is_finite(dist) and dist<=REACH_M
func _at(point:Array)->bool:
	return point.size()==2 and (point[0] is float or point[0] is int) and (point[1] is float or point[1] is int) and _water._pos(float(point[0]),float(point[1]))
func _tank(id:String)->Dictionary:
	var row:Dictionary=_owner.get_instance(id)
	if row.is_empty():return {}
	var definition_id:=str(row.definition_id)
	if not Tanks.has(definition_id) and not Tanks.timber_admitted(_owner,row) and not Segmented.admitted(_owner,row) and not Tanks.ManualReceivers.admitted(_owner,row):return {}
	return row
func _cap(row:Dictionary)->int:return Tanks.storage_capacity(str(row.get("definition_id","")))
func _usable(id:String,row:Dictionary)->bool:return not row.is_empty() and _owner.is_operational(id)
func _liquid(row:Dictionary,day:int)->bool:
	var c:Dictionary=_world.sample(float(row.lat),float(row.lon),180+day).get("climate",{})
	return not bool(c.get("freeze",true))
func _held(r:Dictionary)->bool:return str(r.status) in ["in_transit","waiting","stored"]
func belongs_to_tank(transfer_id:String,destination:String)->bool:return _rows.has(transfer_id) and str(_rows[transfer_id].destination)==destination
func has_held_stock(id:String)->bool:return int(_tank_units.get(id,0))>0
func expected_reservation_ids()->Array:return _rows.values().map(func(r):return str(r.receipt_id))
## Only physically stored, ledger-backed raw-water custody counts as
## town stock. Waiting and travelling reservations remain separate cargo.
func stored_stock_snapshot()->Dictionary:
	var total:=0
	for site in _tank_units:
		total+=maxi(0,int(_tank_units[site])-int(_tank_pending.get(site,0)))
	return {RESOURCE:total} if total>0 else {}

func view(id:String)->Dictionary:
	var row:=_tank(id)
	if row.is_empty():return {}
	var pending:=int(_tank_pending.get(id,0));var held:=int(_tank_units.get(id,0))
	return {"kind":"raw_water_tank","capacity":_cap(row),"stored":held-pending,"in_transit":pending,"free":_cap(row)-held,"potable":false,"operational":_owner.is_operational(id)}

## Shared preflight with the ordinary release command. A remote, frozen or
## unavailable site cannot release a single whole lot, regardless of stock.
func _release_site_error(site:Dictionary,point:Array,day:int)->String:
	if site.is_empty() or not _owner.is_operational(str(site.id)):return "Complete operational local raw-water site required"
	if not _near(point,_point(site)):return "Move within local water access reach"
	if not _liquid(site,day):return "Water frozen; no liquid access"
	return ""

func _release_receipt_error(row:Dictionary)->String:
	var units:=int(row.units)
	var receipt:Dictionary=_stock.reservation(str(row.receipt_id))
	if receipt.get("status")!="reserved" or receipt.get("requirements")!={RESOURCE:units}:return "Held raw-water receipt unavailable"
	if _stock.available(RESOURCE)>_stock.MAX_STOCK-units:return "Communal stock cannot accept held quantity"
	return ""

func _release_quote(id:String,lat:float,lon:float,day:int,withdraw:bool)->Dictionary:
	if not _boundary(day) or not _rows.has(id) or not _at([lat,lon]):return _error("No valid local transfer")
	var r:Dictionary=_rows[id]
	if (str(r.status)!="stored" if withdraw else str(r.status) not in ["in_transit","waiting"]):return _error("Transfer already resolved or not ready")
	var site:Dictionary=_tank(r.destination) if withdraw else _owner.get_instance(r.source)
	var reason:=_release_site_error(site,[lat,lon],day)
	if reason.is_empty():reason=_release_receipt_error(r)
	if not reason.is_empty():return _error(reason)
	return {"ok":true,"id":id,"units":int(r.units),"potable":false}

func withdrawal_quote(id:String,lat:float,lon:float,day:int)->Dictionary:
	return _release_quote(id,lat,lon,day,true)

## Local water access projection uses one site/climate check and only this
## tank's held lots (at most its actual capacity, each lot >= 1 unit). The
## largest eligible whole lot is one action; competing lots share communal
## room and must be rechecked after each release.
func access_view(id:String,lat:float,lon:float,day:int)->Dictionary:
	var row:=_tank(id)
	if row.is_empty():return {}
	var out:=view(id)
	out["reach_m"]=REACH_M;out["ready"]=false;out["withdrawable_lots"]=0;out["largest_withdrawal_units"]=0
	if not _boundary(day) or not _at([lat,lon]):out["reason"]="Wait for completed local water boundary";return out
	var reason:=_release_site_error(row,[lat,lon],day)
	if not reason.is_empty():out["reason"]=reason;return out
	var ids:Array=_tank_lot_ids.get(id,[])
	if ids.size()>_cap(row):out["reason"]="Invalid local held-lot capacity";return out
	var blocked_reason:=""
	for transfer_id in ids:
		var lot:Dictionary=_rows.get(transfer_id,{})
		if lot.get("status")!="stored" or lot.get("destination")!=id:continue
		var issue:=_release_receipt_error(lot)
		if not issue.is_empty():
			if blocked_reason.is_empty():blocked_reason=issue
			continue
		out.withdrawable_lots+=1
		out.largest_withdrawal_units=maxi(int(out.largest_withdrawal_units),int(lot.units))
	out.ready=int(out.withdrawable_lots)>0
	out["reason"]="" if out.ready else blocked_reason if not blocked_reason.is_empty() else "Incoming raw water has not arrived" if int(out.in_transit)>0 else "No stored raw-water lot"
	return out

# Modal-only source candidate cache, invalidated on catchment count changes.
# The authoritative quote still rechecks exact user coordinates and terrain.
func _sources_near(id:String,row:Dictionary)->Array:
	var count:int=_water.basins.size()
	if _source_cache.has(id) and int(_source_cache[id].count)==count:
		_source_mru.erase(id);_source_mru.append(id)
		return _source_cache[id].ids
	var points:Array=[]
	for source in _water.basins:
		var pt:Array=_water._basin_pos(source)
		if pt.size()!=2:continue
		var distance:float=_world.distance_m(pt[0],pt[1],float(row.lat),float(row.lon))
		if is_finite(distance) and distance<=REACH_M:points.append({"id":source,"dist":distance})
	points.sort_custom(func(a,b):return a.dist<b.dist if a.dist!=b.dist else str(a.id)<str(b.id))
	var ids:Array=points.slice(0,UI_SOURCE_LIMIT).map(func(p):return str(p.id))
	_source_cache[id]={"count":count,"ids":ids,"day":-1,"routes":{}}
	_source_mru.erase(id);_source_mru.append(id)
	while _source_mru.size()>UI_CACHE_LIMIT:_source_cache.erase(_source_mru.pop_front())
	return ids

func ui_view(instance_id:String,lat:float,lon:float,day:int)->Dictionary:
	var town:=_tank(instance_id)
	if town.is_empty():return {}
	var base:=view(instance_id);var sources:Array=[];var lots:Array=[]
	var at:Array=[lat,lon];var ready:=_boundary(day) and _at(at)
	var candidate_ids:=_sources_near(instance_id,town)
	var cached:Dictionary=_source_cache[instance_id]
	if int(cached.day)!=day:cached.day=day;cached.routes={}
	var prior_error:String=_water.last_error
	for source in candidate_ids:
		var row:Dictionary=_owner.get_instance(source)
		if ready and not cached.routes.has(source):cached.routes[source]=not row.is_empty() and _water._local_land_route(_point(row),_point(town),day)
		var q:Dictionary=_quote(source,instance_id,lat,lon,day,cached.routes.get(source,false)) if ready else _error("Wait for completed local day")
		sources.append({"source":source,"name":str(_owner.definition(str(row.get("definition_id",""))).get("name","Rain catchment"))+" · "+source,"available":int(q.get("available",0)),"ready":bool(q.ok),"reason":str(q.get("reason","")),"arrival_day":int(q.get("arrival_day",day+1))})
	_water.last_error=prior_error
	var ids:Array=_tank_lot_ids.get(instance_id,[])
	for id in ids.slice(0,UI_LOT_LIMIT):
		var r:Dictionary=_rows[id]
		var can_withdraw:bool=ready and r.status=="stored" and bool(_release_quote(id,lat,lon,day,true).ok)
		var can_cancel:bool=ready and r.status in ["in_transit","waiting"] and bool(_release_quote(id,lat,lon,day,false).ok)
		lots.append({"id":id,"source":r.source,"units":int(r.units),"status":str(r.status),"due_day":int(r.due_day),"can_withdraw":can_withdraw,"can_cancel":can_cancel})
	return {"instance_id":instance_id,"day":day,"summary":base,"sources":sources,"lots":lots,"next_serial":serial+1,"ready":ready,"more_lots":maxi(0,ids.size()-lots.size()),"scope":"Raw rainwater only; player-confirmed local transfer, no treatment or staffed hauling."}

func quote(source:String,destination:String,lat:float,lon:float,day:int)->Dictionary:return _quote(source,destination,lat,lon,day)
func _quote(source:String,destination:String,lat:float,lon:float,day:int,cached_route:Variant=null)->Dictionary:
	if not _boundary(day):return _error("Wait for completed water/calendar boundary")
	var dest:=_tank(destination);var from:Dictionary=_owner.get_instance(source);var player:Array=[lat,lon]
	if not _at(player) or not _usable(destination,dest) or from.is_empty():return _error("Complete operational local raw water tank required")
	if not _near(player,_point(from)) or not _near(player,_point(dest)) or not (bool(cached_route) if cached_route!=null else _water._local_land_route(_point(from),_point(dest),day)):return _error("Local dry haul route unavailable")
	if not _liquid(dest,day):return _error("Destination water frozen")
	var q:Dictionary=_water.basin_quote(source,lat,lon,day)
	if not q.ok:return q
	var available:=mini(int(q.available),_cap(dest)-int(_tank_units.get(destination,0)))
	if available<=0 or _active.size()>=MAX_ACTIVE or serial>=MAX_TRANSFERS:return _error("Finite tank or transfer capacity exhausted")
	return {"ok":true,"available":mini(MAX_UNITS,available),"arrival_day":day+1,"potable":false,"destination":destination,"source":source}

func transfer(source:String,destination:String,units:int,lat:float,lon:float,day:int,request_serial:int)->Dictionary:
	if request_serial<1 or request_serial>MAX_TRANSFERS:return _error("Invalid water transfer serial")
	var id:=_id(request_serial)
	if _rows.has(id):
		var prior:Dictionary=_rows[id]
		if prior.source!=source or prior.destination!=destination or int(prior.units)!=units:return _error("Conflicting replay")
		var replay:=prior.duplicate(true);replay.ok=true;replay.replayed=true;return replay
	if request_serial!=serial+1 or units<1 or units>MAX_UNITS:return _error("Invalid quantity or order")
	var q:=quote(source,destination,lat,lon,day)
	if not q.ok or units>int(q.get("available",0)):return _error(str(q.get("reason","Insufficient available finite raw water")))
	var receipt:=_receipt(request_serial)
	# This single validated source call atomically creates both stock ledger
	# entries, then debits the existing basin. Failed preflight changes neither.
	var collected:Dictionary=_water.collect_to_reservation(source,units,lat,lon,day,_water.collection_serial+1,receipt)
	if not collected.ok:return collected
	var row:Dictionary={"id":id,"source":source,"destination":destination,"definition_id":str(_tank(destination).definition_id),"units":units,"requested_day":day,"due_day":day+1,"delivered_day":-1,"resolved_day":-1,"source_request":str(collected.request_id),"source_receipt":str(collected.receipt_id),"receipt_id":receipt,"status":"in_transit"}
	_rows[id]=row;serial=request_serial;_active.append(id)
	if not _tank_lot_ids.has(destination):_tank_lot_ids[destination]=[]
	_tank_lot_ids[destination].append(id)
	_tank_units[destination]=int(_tank_units.get(destination,0))+units
	_tank_pending[destination]=int(_tank_pending.get(destination,0))+units
	var result:=row.duplicate(true);result.ok=true;result.replayed=false;return result

func advance_day(day:int)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"arrivals":0}
	if day!=last_day+1 or day>MAX_DAY or not _water._boundary(day):return _error("Raw-water tanks wait for completed water calendar")
	var arrivals:=0
	for id in _active.duplicate():
		var r:Dictionary=_rows[id]
		var dest:=_tank(r.destination);var source:Dictionary=_owner.get_instance(r.source)
		if int(r.due_day)>day:continue
		if not _usable(r.destination,dest) or source.is_empty() or not _water._local_land_route(_point(source),_point(dest),day) or not _liquid(dest,day):
			r.status="waiting";continue
		r.status="stored";r.delivered_day=day;_active.erase(id);arrivals+=1
		_tank_pending[r.destination]=int(_tank_pending[r.destination])-int(r.units)
	last_day=day
	return {"ok":true,"day":day,"arrivals":arrivals}

func _release(id:String,lat:float,lon:float,day:int,withdraw:bool)->Dictionary:
	var q:=_release_quote(id,lat,lon,day,withdraw)
	if not q.ok:return q
	var r:Dictionary=_rows[id]
	if not _stock.release_reservation(r.receipt_id):return _error("Communal stock cannot accept held quantity")
	if not withdraw:
		_active.erase(id);_tank_pending[r.destination]=int(_tank_pending[r.destination])-int(r.units)
	_tank_units[r.destination]=int(_tank_units[r.destination])-int(r.units)
	_tank_lot_ids[r.destination].erase(id)
	r.status="withdrawn" if withdraw else "cancelled";r.resolved_day=day
	return {"ok":true,"id":id,"units":int(r.units),"potable":false}
func withdraw(id:String,lat:float,lon:float,day:int)->Dictionary:return _release(id,lat,lon,day,true)
func cancel(id:String,lat:float,lon:float,day:int)->Dictionary:return _release(id,lat,lon,day,false)
func snapshot()->Dictionary:return {"schema":SCHEMA,"last_day":last_day,"start_day":start_day,"serial":serial,"rows":_rows.duplicate(true)}

func restore(raw:Variant,completed_day:int)->bool:
	if raw==null or (raw is Dictionary and raw.is_empty()):
		for r in _water.collections.values():
			if r.has("held_receipt"):return false
		last_day=int(_water.clock);start_day=last_day;serial=0;_rows={};_active=[];_tank_units={};_tank_pending={};_tank_lot_ids={};_source_cache={};_source_mru=[];return last_day>=maxi(0,completed_day-1) and last_day<=completed_day
	if not raw is Dictionary or raw.get("schema")!=SCHEMA or not _whole(raw.get("last_day"),maxi(0,completed_day-1),completed_day) or int(raw.last_day)>int(_water.clock) or not _whole(raw.get("start_day"),0,int(raw.last_day)) or not _whole(raw.get("serial"),0,MAX_TRANSFERS) or not raw.get("rows") is Dictionary or raw.rows.size()!=int(raw.serial):return false
	var today:=int(raw.last_day);var rows:Dictionary={};var seen:Dictionary={};var active:Array[String]=[];var units:Dictionary={};var pending:Dictionary={};var lot_ids:Dictionary={};var previous_day:=int(raw.start_day)
	for n in range(1,int(raw.serial)+1):
		var id:=_id(n);var r=raw.rows.get(id)
		if not r is Dictionary or r.get("id")!=id or not r.get("source") is String or not r.get("destination") is String or not r.get("definition_id") is String or not r.get("source_request") is String or not r.get("source_receipt") is String or r.get("receipt_id")!=_receipt(n) or not _whole(r.get("units"),1,MAX_UNITS):return false
		if not _whole(r.get("requested_day"),previous_day,today) or r.get("due_day")!=int(r.requested_day)+1 or r.get("status") not in ["in_transit","waiting","stored","withdrawn","cancelled"]:return false
		previous_day=int(r.requested_day)
		var dest:=_tank(r.destination);var source:Dictionary=_owner.get_instance(r.source)
		if dest.is_empty() or source.is_empty() or str(dest.definition_id)!=r.definition_id or int(dest.created_day)>=int(r.requested_day) or int(dest.stage_index)!=_owner.definition(r.definition_id).stages.size():return false
		if not _near(_point(source),_point(dest)) or not _water._local_land_route(_point(source),_point(dest),int(r.requested_day)) or not _liquid(dest,int(r.requested_day)):return false
		var c:Dictionary=_water.collections.get(r.source_request,{})
		if c.is_empty() or seen.has(r.source_request) or c.get("instance_id")!=r.source or c.get("receipt_id")!=r.source_receipt or c.get("held_receipt")!=r.receipt_id or int(c.get("units",0))!=int(r.units) or int(c.get("day",-1))!=int(r.requested_day):return false
		seen[r.source_request]=true
		var hold:Dictionary=_stock.reservation(r.receipt_id)
		if hold.get("status")!=("reserved" if _held(r) else "released") or hold.get("requirements")!={RESOURCE:int(r.units)} or int(hold.get("hour",-1))!=int(r.requested_day)*24:return false
		var status:=str(r.status);var qty:=int(r.units)
		if status in ["in_transit","waiting","cancelled"]:
			if r.get("delivered_day")!=-1:return false
			if status=="cancelled":
				if not _whole(r.get("resolved_day"),int(r.requested_day),today):return false
			elif r.get("resolved_day")!=-1 or (status=="in_transit" and int(r.due_day)<=today) or (status=="waiting" and int(r.due_day)>today):return false
		else:
			if not _whole(r.get("delivered_day"),int(r.due_day),today) or not _water._local_land_route(_point(source),_point(dest),int(r.delivered_day)) or not _liquid(dest,int(r.delivered_day)):return false
			if status=="withdrawn":
				if not _whole(r.get("resolved_day"),int(r.delivered_day),today):return false
			elif r.get("resolved_day")!=-1:return false
		if _held(r):
			if not str(dest.status) in ["complete","repairing"]:return false
			if not lot_ids.has(r.destination):lot_ids[r.destination]=[]
			lot_ids[r.destination].append(id)
			units[r.destination]=int(units.get(r.destination,0))+qty
			if int(units[r.destination])>_cap(dest):return false
		if status in ["in_transit","waiting"]:
			active.append(id);pending[r.destination]=int(pending.get(r.destination,0))+qty
		var copy:Dictionary=r.duplicate(true)
		for k in ["units","requested_day","due_day","delivered_day","resolved_day"]:copy[k]=int(copy[k])
		rows[id]=copy
	if active.size()>MAX_ACTIVE:return false
	for key in _water.collections:
		if _water.collections[key].has("held_receipt") and not seen.has(key):return false
	last_day=today;start_day=int(raw.start_day);serial=int(raw.serial);_rows=rows;_active=active;_tank_units=units;_tank_pending=pending;_tank_lot_ids=lot_ids;_source_cache={};_source_mru=[];return true
