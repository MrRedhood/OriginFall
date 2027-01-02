extends RefCounted
## Actual local cargo ownership. No free stock: assembly reserves materials;
## dispatch atomically rekeys an existing cache lot into transit escrow;
## arrival rekeys that same escrow into a destination lot. Source return space
## remains reserved until completion, so cancellation never teleports cargo.
## This service consumes only willing named workers offered by the daily owner.
const Assets=preload("res://game/scripts/city_haul_catalog.gd")
const Cache=preload("res://game/scripts/local_basket_storage.gd")
const Regional=preload("res://game/scripts/city_regional_route.gd")
const SCHEMA:=1
const REGIONAL_SCHEMA:=2
const REPLENISH_SCHEMA:=3
const REGIONAL_REPLENISH_SCHEMA:=4
const MAX_REPLENISH_RULES:=16
const MAX_DAY:=40000000
const MAX_VEHICLES:=64
const MAX_JOBS:=2048
const MAX_ACTIVE:=24
const MAX_WORKERS:=32
const MAX_HISTORY:=32768
const REACH:=160.0
const ASSEMBLY_PREFIX:="haul:assembly:"
const CARGO_PREFIX:="haul:cargo:"
const LOSS_PREFIX:="haul:loss:"
const MAX_ENDPOINT_VIEWS:=64
const MAX_LOCAL_ENDPOINT_VIEWS:=24
const MAX_RETAIN_UNITS:=320
var world
var stock
var owner
var storage
var valid:=false
var last_day:=0
var vehicle_serial:=0
var job_serial:=0
var vehicles:Dictionary={}
var jobs:Dictionary={}
var worker_history:Array=[]
var _history_by_worker:Dictionary={}
# Derived bounded lists; ordinary work does not scan completed job history.
var _assembling:Array[String]=[]
var _active_jobs:Array[String]=[]
var _regional_completed_by_day:Dictionary={}
# Derived immutable-corridor cache and endpoint index. No world stock or
# authoritative route state is duplicated here.
var _regional_corridors:Dictionary={}
var _corridor_cache:Dictionary={}
var _corridor_order:Array[String]=[]
var _endpoint_count:=-1
var _endpoint_ids:Array[String]=[]
var _replenishment:Dictionary={}

func _init(w,p,c,cache)->void:
	world=w;stock=p;owner=c;storage=cache
	valid=w!=null and p!=null and c!=null and cache!=null
	if valid:last_day=int(c.current_day())

func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _whole(value:Variant,lo:int,hi:int)->bool:return (value is int or value is float) and is_finite(float(value)) and floorf(float(value))==float(value) and int(value)>=lo and int(value)<=hi
func _id_ok(v:Variant)->bool:
	if not v is String or v.is_empty() or v.length()>128:return false
	for char in v:
		if char not in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:_-":return false
	return true
func _pos(lat:float,lon:float)->bool:return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI and (not world.has_method("valid_location") or world.valid_location(lat,lon))
func _boundary(day:int)->bool:
	return valid and day==last_day and owner.current_day()==day and not owner.pending_work() and not stock.is_tick_pending() and int(stock.clock)==day*24
func _vehicle_id(serial:int)->String:return "CARRIER-%08d"%serial
func _job_id(serial:int)->String:return "HAUL-%08d"%serial
func _assembly_receipt(serial:int)->String:return ASSEMBLY_PREFIX+"%08d"%serial
func _cargo_receipt(serial:int)->String:return CARGO_PREFIX+"%08d"%serial
func _loss_receipt(serial:int)->String:return LOSS_PREFIX+"%08d"%serial
func _active_status(status:String)->bool:return status in ["queued","outbound","returning"]
func needs_workers()->bool:
	return worker_history.size()<MAX_HISTORY and (not _assembling.is_empty() or not _active_jobs.is_empty())
func _active_count()->int:return _active_jobs.size()
func _site(id:String,working:bool=true)->Dictionary:
	var b:Dictionary=owner.get_instance(id)
	if b.is_empty() or not Cache.haul_endpoint_supported(str(b.get("definition_id",""))) or b.status not in ["complete","repairing"]:return {}
	if Cache.Stores.aux_guarded(str(b.definition_id)) and (not owner.has_method("guarded_haul_endpoint_admitted") or not owner.guarded_haul_endpoint_admitted(id)):return {}
	if working and not owner.is_operational(id):return {}
	return b
func _distance(a:Dictionary,b:Dictionary)->float:
	return float(world.distance_m(float(a.lat),float(a.lon),float(b.lat),float(b.lon)))
func _near(a:Dictionary,lat:float,lon:float)->bool:
	return not a.is_empty() and _pos(lat,lon) and float(world.distance_m(float(a.lat),float(a.lon),lat,lon))<=REACH
func _dry_route(a:Dictionary,b:Dictionary,day:int)->bool:
	var distance:=_distance(a,b)
	if not is_finite(distance) or distance<=0 or distance>REACH:return false
	# A bounded measured local walking segment. Sample the actual terrain at
	# <=10m spacing; no cross-water movement, known steep cells or unknown costs.
	var steps:=maxi(1,ceili(distance/10.0))
	var delta_lon:=fposmod(float(b.lon)-float(a.lon)+PI,TAU)-PI
	var bearing:=atan2(sin(delta_lon)*cos(float(b.lat)),cos(float(a.lat))*sin(float(b.lat))-sin(float(a.lat))*cos(float(b.lat))*cos(delta_lon))
	for i in range(steps+1):
		var t:=float(i)/steps
		var p:Array=[]
		if world.has_method("virtual_contract"):p=[lerpf(float(a.lat),float(b.lat),t),lerpf(float(a.lon),float(b.lon),t)]
		elif world.has_method("geodesic"):p=world.geodesic(a.lat,a.lon,distance*t*sin(bearing),distance*t*cos(bearing))
		else:p=[lerpf(float(a.lat),float(b.lat),t),fposmod(float(a.lon)+delta_lon*t+PI,TAU)-PI]
		if p.size()!=2 or not _pos(p[0],p[1]):return false
		var sample:Dictionary=world.sample(p[0],p[1],180+day)
		var cost:float=float(sample.get("travel_cost",INF))
		if str(sample.get("water","unknown"))!="none" or not is_finite(cost) or cost>4.0 or "steep terrain" in sample.get("hazards",[]):return false
	return true

func assembly_quote(depot:String,type:String,lat:float,lon:float,day:int,techs:Array,era:String)->Dictionary:
	if not _boundary(day):return _fail("Wait for completed logistics calendar")
	var place:=_site(depot)
	var spec:=Assets.vehicle(type)
	if not _near(place,lat,lon) or not Assets.can_assemble(str(place.get("definition_id",""))) or spec.is_empty():return _fail("Operational nearby loading depot and supported carrier required")
	if not stock.catalog.era_allows(era,spec.era):return _fail("Requires "+str(spec.era))
	for tech in spec.techs:
		if tech not in techs:return _fail("Requires "+str(tech))
	if vehicle_serial>=MAX_VEHICLES:return _fail("Carrier history limit reached")
	for id in spec.materials:
		if stock.available(id)<int(spec.materials[id]):return _fail("Missing owned "+str(stock.catalog.resource_name(id)))
	return {"ok":true,"depot":depot,"vehicle":spec,"next_serial":vehicle_serial+1}

func assemble(depot:String,type:String,lat:float,lon:float,day:int,serial:int,techs:Array,era:String)->Dictionary:
	var id:=_vehicle_id(serial)
	if vehicles.has(id):
		var old:Dictionary=vehicles[id]
		return {"ok":true,"vehicle":old.duplicate(true),"replayed":true} if old.type==type and old.depot==depot else _fail("Conflicting carrier request")
	if serial!=vehicle_serial+1:return _fail("Invalid carrier serial")
	var q:=assembly_quote(depot,type,lat,lon,day,techs,era)
	if not q.ok:return q
	var receipt:=_assembly_receipt(serial)
	if not stock.reserve_inputs(q.vehicle.materials,receipt):return _fail(stock.last_error)
	var row:Dictionary={"id":id,"serial":serial,"type":type,"depot":depot,"location":depot,"created_day":day,"built_day":-1,"cancelled_day":-1,"status":"assembling","assembly_steps":0,"active_job":"","last_work_day":-1,"last_workers":[]}
	vehicles[id]=row;vehicle_serial=serial;_assembling.append(id)
	return {"ok":true,"vehicle":row.duplicate(true),"replayed":false}

func cancel_assembly(id:String,lat:float,lon:float,day:int)->Dictionary:
	if not _boundary(day) or not vehicles.has(id):return _fail("Unknown carrier or busy calendar")
	var row:Dictionary=vehicles[id]
	if row.status=="cancelled":return {"ok":true,"replayed":true}
	if row.status!="assembling" or not _near(_site(row.depot,false),lat,lon):return _fail("Only nearby unfinished carrier assembly can be cancelled")
	if not stock.release_reservation(_assembly_receipt(row.serial)):return _fail(stock.last_error)
	row.status="cancelled";row.cancelled_day=day;_assembling.erase(id)
	return {"ok":true,"replayed":false}

func _regional_geometry(a:Dictionary,b:Dictionary)->Dictionary:
	if not Assets.has(str(a.get("definition_id",""))) or not Assets.has(str(b.get("definition_id",""))):return {}
	var geometry:=Regional.endpoints(world,a,b)
	if geometry.is_empty():return {}
	var first:Dictionary=a if str(a.id)<str(b.id) else b
	var second:Dictionary=b if first==a else a
	var key:String=str(geometry.corridor)+":"+JSON.stringify([first.lat,first.lon,second.lat,second.lon],"",true,true)
	if not _corridor_cache.has(key):
		var surveyed:=Regional.corridor(world,a,b)
		_corridor_cache[key]=int(surveyed.get("roughness_permille",-1))
		_corridor_order.append(key)
		if _corridor_order.size()>Regional.MAX_CORRIDORS:
			_corridor_cache.erase(_corridor_order.pop_front())
	var roughness:int=_corridor_cache[key]
	if roughness<0:return {}
	geometry["roughness_permille"]=roughness
	return geometry

func _regional_pair_load(pair:String)->int:
	var count:=0
	for id in _active_jobs:
		if jobs[id].get("regional",{}).get("pair","")==pair:count+=1
	return count

func _speed(row:Dictionary,spec:Dictionary)->int:
	return int(row.get("regional",{}).get("speed_m",spec.travel_m))

func _route_open(row:Dictionary,a:Dictionary,b:Dictionary,spec:Dictionary,day:int)->bool:
	if not row.has("regional"):return _dry_route(a,b,day)
	var geometry:=_regional_geometry(a,b)
	if geometry.is_empty() or geometry.corridor!=row.regional.corridor or int(geometry.distance_m)!=int(row.distance_m) or int(geometry.roughness_permille)!=int(row.regional.roughness_permille):return false
	var speed:=_speed(row,spec)
	var next:=maxi(0,int(row.progress_m)-speed) if row.status=="returning" else mini(int(row.distance_m),int(row.progress_m)+speed)
	return Regional.weather_open(world,a,b,int(row.progress_m),next,int(row.distance_m),day)

# Existing capacity is shared with local haul. Remote rows are scalar
# destinations; only nearby sources expose their actual reservable lots.
func endpoint_views(lat:float,lon:float,day:int)->Array:
	if not _boundary(day) or not _pos(lat,lon):return []
	var count:int=owner.instance_count(true)
	if count!=_endpoint_count:
		_endpoint_ids=[]
		for b in owner.list_instances(true):
			if Assets.has(str(b.definition_id)):_endpoint_ids.append(str(b.id))
		_endpoint_ids.sort();_endpoint_count=count
	var nearest_depots:Array=[];var nearest_local:Array=[]
	var radius:float=Regional.MAX_DISTANCE_M+REACH if Regional.enabled(world) else REACH*2.0
	var nearer:=func(a,b):return float(a.distance)<float(b.distance) if a.distance!=b.distance else str(a.id)<str(b.id)
	for id in _endpoint_ids:
		var b:=_site(id,false)
		if b.is_empty():continue
		var distance:float=world.distance_m(lat,lon,float(b.lat),float(b.lon))
		if not is_finite(distance) or distance>radius:continue
		var candidate:Dictionary={"distance":distance,"id":id,"building":b}
		nearest_depots.insert(nearest_depots.bsearch_custom(candidate,nearer),candidate)
		if nearest_depots.size()>MAX_ENDPOINT_VIEWS:nearest_depots.pop_back()
	# Reuse the existing occupation broad phase for local stores. The
	# nearest render projection is already bounded; no full-world cache
	# lot or record copying for thousands of off-window stockyards.
	if owner.tile_placement_enabled():
		for b in owner.haul_building_view_nearest(lat,lon,REACH*2.0,48):
			if b.status not in ["complete","repairing"] or _site(str(b.id),false).is_empty():continue
			nearest_local.append({"distance":float(b.distance_m),"id":str(b.id),"building":b})
			if nearest_local.size()>=MAX_LOCAL_ENDPOINT_VIEWS:break
	# Existing regional depots remain discoverable even amid dense starter
	# yards. Without local stores the original 64-depot limit is unchanged.
	var nearest:Array=nearest_depots.slice(0,MAX_ENDPOINT_VIEWS-nearest_local.size())+nearest_local
	nearest.sort_custom(nearer)
	var rows:Array=[]
	for candidate in nearest:
		var b:Dictionary=candidate.building
		if float(candidate.distance)<=REACH*2.0:
			var row:Dictionary=owner.local_cache_view(str(b.id),lat,lon,day)
			if not row.is_empty():rows.append(row)
		else:
			var summary:Dictionary=storage.summary(str(b.id),str(b.definition_id),b)
			summary.merge({"id":str(b.id),"definition_id":str(b.definition_id),"storage_name":Assets.definition(str(b.definition_id)).name,"distance_m":float(candidate.distance),"ready":false,"lots":[],"choices":[]},true)
			rows.append(summary)
	return rows

func freight_activation_serial()->int:
	var serial:=0
	for row in jobs.values():
		if row.has("regional"):serial=maxi(serial,int(row.serial))
	return serial

func freight_contract_rows()->Array:
	var rows:Array=[]
	for row in jobs.values():
		if row.has("regional"):rows.append({"id":str(row.id),"serial":int(row.serial),"day":int(row.requested_day),"amount":int(row.regional.fee_amount),"required":Regional.freight_fee(int(row.distance_m))})
	return rows

func haul_quote(source:String,destination:String,lot_id:String,vehicle_id:String,lat:float,lon:float,day:int,money=null,retain_units:Variant=0)->Dictionary:
	if not _whole(retain_units,0,MAX_RETAIN_UNITS):return _fail("Invalid retained stock floor")
	if not _boundary(day):return _fail("Wait for completed logistics calendar")
	if source==destination or not vehicles.has(vehicle_id):return _fail("Select distinct endpoints and built carrier")
	var a:=_site(source);var b:=_site(destination)
	var v:Dictionary=vehicles[vehicle_id];var spec:=Assets.vehicle(v.type)
	if not _near(a,lat,lon) or b.is_empty() or v.status!="ready" or str(v.location)!=source or not str(v.active_job).is_empty():return _fail("Operational owned depots and idle carrier near source required")
	if job_serial>=MAX_JOBS or _active_count()>=MAX_ACTIVE:return _fail("Cargo queue limit reached")
	var lot:Dictionary=storage.haul_lot(source,lot_id)
	if lot.is_empty() or int(lot.units)>int(spec.load):return _fail("Choose a whole available lot within carrier capacity")
	if not storage.haul_accepts_resource(stock,str(a.definition_id),str(lot.resource),true):return _fail("This source lot is protected for market distribution or not supported for cargo")
	var source_remaining:int=storage.haul_unlocked_units(source,str(lot.resource))-int(lot.units)
	if source_remaining<int(retain_units):return _fail("Source reserve: this shipment leaves %d unlocked units; retain at least %d."%[source_remaining,int(retain_units)])
	if not storage.filter_allows_incoming(destination,str(lot.resource)):return _fail("Destination incoming filter excludes this lot")
	if not storage.haul_destination_available(stock,destination,str(b.definition_id),str(lot.resource),int(lot.units),b):return _fail("Destination cannot hold this owned cargo lot")
	var travel:=maxi(1,ceili(_distance(a,b)))
	var result:Dictionary={"ok":true,"source":source,"destination":destination,"lot_id":lot_id,"resource":lot.resource,"units":int(lot.units),"carrier":v.type,"distance_m":travel,"required_shifts":ceili(float(travel)/float(spec.travel_m)),"workers":spec.crew,"next_serial":job_serial+1,"retained_after":source_remaining,"retain_units":int(retain_units)}
	if _distance(a,b)<=REACH:
		if not _near(b,lat,lon) or not _dry_route(a,b,day):return _fail("Local dry cargo route is inaccessible")
		return result
	if not Assets.has(str(a.definition_id)) or not Assets.has(str(b.definition_id)):return _fail("Yards, markets and warehouses use local cargo only (160 m); regional freight requires the original depots")
	var geometry:=_regional_geometry(a,b)
	if geometry.is_empty():return _fail("Regional freight needs a surveyed dry corridor between distinct 10 km regions, at most 30 km; waterways and steep routes require future crossings")
	if not _regional_corridors.has(geometry.corridor) and _regional_corridors.size()>=Regional.MAX_CORRIDORS:return _fail("Regional corridor history limit reached")
	if _regional_pair_load(geometry.pair)>=Regional.MAX_CONVOYS_PER_PAIR:return _fail("Regional route at capacity; wait for an existing caravan")
	var speed:=Regional.speed(geometry,str(v.type));var rate:=Regional.spoilage_rate(stock.catalog,str(lot.resource))
	var fee:int=0
	if speed<=0 or rate<0:return _fail("Unsupported regional carrier or cargo")
	if money!=null and not money.can_freight_fee(fee,day):return _fail("Insufficient public OriginCoin freight budget. Required %d."%fee)
	if stock.receipt_capacity_remaining()<3:return _fail("Production receipt limit reached; retain existing cargo history")
	result.required_shifts=ceili(float(travel)/speed)
	result["regional"]={"source_region":int(geometry.source_region),"destination_region":int(geometry.destination_region),"corridor":str(geometry.corridor),"pair":str(geometry.pair),"roughness_permille":int(geometry.roughness_permille),"speed_m":speed,"spoilage_rate":rate,"loss_units":0,"fee_amount":fee}
	result["estimated_loss"]=Regional.loss(int(lot.units),rate,day+1,day+int(result.required_shifts))
	return result

func request(source:String,destination:String,lot_id:String,vehicle_id:String,lat:float,lon:float,day:int,serial:int,money=null,retain_units:Variant=0)->Dictionary:
	if not _whole(retain_units,0,MAX_RETAIN_UNITS):return _fail("Invalid retained stock floor")
	var id:=_job_id(serial)
	if jobs.has(id):
		var old:Dictionary=jobs[id]
		return {"ok":true,"job":old.duplicate(true),"replayed":true} if old.source==source and old.destination==destination and old.source_lot==lot_id and old.vehicle_id==vehicle_id else _fail("Conflicting haul request")
	if serial!=job_serial+1:return _fail("Invalid cargo serial")
	var q:=haul_quote(source,destination,lot_id,vehicle_id,lat,lon,day,money,retain_units)
	if not q.ok:return q
	var dest:=_site(destination)
	if not storage.prepare_haul(stock,source,lot_id,destination,str(dest.definition_id),id,dest):return _fail("Cargo lot or receiving slot changed")
	if q.has("regional") and int(q.regional.fee_amount)>0:
		if money==null or not money.charge_freight_fee(id,int(q.regional.fee_amount),day):
			storage.cancel_queued_haul(lot_id,destination,id)
			return _fail("Regional freight fee could not be reconciled; cargo unchanged")
	var row:Dictionary={"id":id,"serial":serial,"source":source,"destination":destination,"source_lot":lot_id,"vehicle_id":vehicle_id,"resource":q.resource,"units":q.units,"distance_m":q.distance_m,"progress_m":0,"outbound_steps":0,"return_steps":0,"requested_day":day,"dispatch_day":-1,"cancel_day":-1,"resolved_day":-1,"status":"queued","delivery_receipt":"","last_work_day":-1,"last_workers":[]}
	if q.has("regional"):
		row["regional"]=q.regional.duplicate(true);_regional_corridors[q.regional.corridor]=true
	jobs[id]=row;job_serial=serial;vehicles[vehicle_id].active_job=id;_active_jobs.append(id)
	return {"ok":true,"job":row.duplicate(true),"replayed":false}

# Standing, opt-in local replenishment. No new resource or vehicle owner.
# Regional rules use explicit per-shipment fee authorization and run only after money settles.
func _rule_key(source:String,destination:String,resource:String)->String:
	return source+"|"+destination+"|"+resource

func _rule_valid(source:String,destination:String,resource:String,target:Variant,retain:Variant,regional:bool=false)->bool:
	var a:=_site(source,false);var b:=_site(destination,false)
	return source!=destination and not a.is_empty() and not b.is_empty() and _distance(a,b)>0 and (_distance(a,b)>REACH and not _regional_geometry(a,b).is_empty() if regional else _distance(a,b)<=REACH) and Cache.haul_automatic_source_allowed(str(a.definition_id)) and _id_ok(resource) and storage.haul_accepts_resource(stock,str(a.definition_id),resource,true) and storage.haul_accepts_resource(stock,str(b.definition_id),resource) and _whole(target,1,Cache.capacity_for(str(b.definition_id),b)) and _whole(retain,0,mini(MAX_RETAIN_UNITS,Cache.capacity_for(str(a.definition_id),a)))

func set_replenishment(source:String,destination:String,resource:String,target:Variant,retain:Variant,lat:float,lon:float,day:int)->Dictionary:
	if not _boundary(day) or not _rule_valid(source,destination,resource,target,retain):return _fail("Choose real local storage endpoints within 160 m, supported resource and valid stock limits; market is receiving-only for automatic routes")
	var a:=_site(source);var b:=_site(destination)
	if not _near(a,lat,lon) or not _near(b,lat,lon) or not _dry_route(a,b,day):return _fail("Move near both operational storage endpoints; a dry local route is required")
	var key:=_rule_key(source,destination,resource)
	if not _replenishment.has(key) and _replenishment.size()>=MAX_REPLENISH_RULES:return _fail("Replenishment rule limit reached")
	_replenishment[key]={"source":source,"destination":destination,"resource":resource,"target":int(target),"retain":int(retain),"created_day":day}
	return {"ok":true,"reason":"Local replenishment enabled. Checks start after the next completed haul day."}

func set_regional_replenishment(source:String,destination:String,resource:String,target:Variant,retain:Variant,fee_cap:Variant,lat:float,lon:float,day:int,money)->Dictionary:
	if money==null or not money.synchronized(day) or not _boundary(day) or not _whole(fee_cap,0,3) or not _rule_valid(source,destination,resource,target,retain,true):return _fail("Choose real distinct regional depots, supported cargo, and a fee ceiling of 0–3 OriginCoin per shipment")
	var a:=_site(source);var b:=_site(destination)
	if not _near(a,lat,lon) or b.is_empty():return _fail("Move near the actual operational source depot")
	var key:=_rule_key(source,destination,resource)
	if not _replenishment.has(key) and _replenishment.size()>=MAX_REPLENISH_RULES:return _fail("Replenishment rule limit reached")
	_replenishment[key]={"source":source,"destination":destination,"resource":resource,"target":int(target),"retain":int(retain),"created_day":day,"fee_cap":int(fee_cap),"last_checked_day":day}
	return {"ok":true,"reason":"Regional replenishment authorized within the per-shipment fee ceiling. No automatic empty return."}

func remove_replenishment(key:String,day:int)->Dictionary:
	if not _boundary(day) or not _replenishment.has(key):return _fail("Unknown replenishment rule or busy calendar")
	_replenishment.erase(key)
	return {"ok":true,"reason":"Future automatic requests stopped. Existing cargo remains owned and can be cancelled separately."}

func _incoming_resource(destination:String,resource:String)->int:
	var units:=0
	for id in _active_jobs:
		var row:Dictionary=jobs[id]
		if row.destination==destination and row.resource==resource and row.status in ["queued","outbound"]:
			units+=int(row.units)
	return units

func _replenishment_views()->Array:
	var result:Array=[]
	var keys:Array=_replenishment.keys();keys.sort()
	for key in keys:
		var row:Dictionary=_replenishment[key].duplicate(true)
		row["id"]=key
		row["source_available"]=storage.haul_unlocked_units(row.source,row.resource)
		row["destination_available"]=storage.haul_unlocked_units(row.destination,row.resource)
		row["incoming"]=_incoming_resource(row.destination,row.resource)
		row["filter_blocked"]=not storage.filter_allows_incoming(row.destination,row.resource)
		result.append(row)
	return result

func regional_policy_money_valid(money)->bool:
	for rule in _replenishment.values():
		if rule.has("fee_cap") and (money==null or int(rule.last_checked_day)>int(money.last_day)):return false
	return true

func schedule_regional_replenishment(day:int,money)->void:
	# Must run after actual public funds have settled. A persisted per-policy
	# marker makes repeated same-day owner calls and partial-save resumes safe.
	if _replenishment.is_empty() or money==null or not money.synchronized(day) or not _boundary(day):return
	if not _replenishment.values().any(func(row):return row.has("fee_cap")):return
	_schedule_replenishment(day,money)

func _schedule_replenishment(day:int,money=null)->void:
	var keys:Array=_replenishment.keys();keys.sort()
	var carriers:Array=vehicles.keys();carriers.sort()
	for key in keys:
		var rule:Dictionary=_replenishment[key]
		var regional:bool=rule.has("fee_cap")
		if regional!=(money!=null):continue
		if regional:
			if int(rule.last_checked_day)>=day:continue
			rule.last_checked_day=day
		if day<=int(rule.created_day) or job_serial>=MAX_JOBS or _active_count()>=MAX_ACTIVE or worker_history.size()>=MAX_HISTORY or stock.receipt_capacity_remaining()<2:continue
		var deficit:int=int(rule.target)-storage.haul_unlocked_units(rule.destination,rule.resource)-_incoming_resource(rule.destination,rule.resource)
		var surplus:int=storage.haul_unlocked_units(rule.source,rule.resource)-int(rule.retain)
		if deficit<=0 or surplus<=0:continue
		var a:=_site(rule.source);var b:=_site(rule.destination)
		if a.is_empty() or b.is_empty():continue
		if regional:
			if _regional_geometry(a,b).is_empty():continue
			var fee:int=0
			if fee>int(rule.fee_cap) or not money.can_freight_fee(fee,day):continue
		elif not _dry_route(a,b,day):continue
		# A local standing rule authorizes its *stock target*, not only
		# one shipment per day. Distinct already-paid idle carriers may
		# queue in parallel. Each request locks real lots/capacity through
		# the ordinary owner, so recompute the remainder before the next.
		# Regional rules retain their prior one-attempt-per-day behavior.
		for carrier in carriers:
			var v:Dictionary=vehicles[carrier]
			if v.status!="ready" or v.location!=rule.source or not str(v.active_job).is_empty():continue
			if job_serial>=MAX_JOBS or _active_count()>=MAX_ACTIVE or stock.receipt_capacity_remaining()<2:break
			deficit=int(rule.target)-storage.haul_unlocked_units(rule.destination,rule.resource)-_incoming_resource(rule.destination,rule.resource)
			surplus=storage.haul_unlocked_units(rule.source,rule.resource)-int(rule.retain)
			if deficit<=0 or surplus<=0:break
			var spec:=Assets.vehicle(str(v.type))
			var max_units:=mini(int(spec.load),mini(deficit,surplus))
			var attempted:=false
			for lot in storage.haul_available_lots(rule.source,rule.resource):
				if int(lot.units)>max_units or not storage.haul_destination_available(stock,rule.destination,str(b.definition_id),rule.resource,int(lot.units),b):continue
				# Same ordinary validated whole-lot request, exact capacity,
				# escrow, terrain and paid/assembled existing carrier.
				var result:=request(rule.source,rule.destination,lot.id,carrier,a.lat,a.lon,day,job_serial+1,money,rule.retain)
				attempted=true
				if regional or result.ok:break
			if regional and attempted:break

func cancel(id:String,lat:float,lon:float,day:int)->Dictionary:
	if not _boundary(day) or not jobs.has(id):return _fail("Unknown haul or busy calendar")
	var row:Dictionary=jobs[id]
	if row.status in ["cancelled","returning"]:return {"ok":true,"replayed":true}
	if row.status=="delivered" or not _near(_site(row.source,false),lat,lon):return _fail("Move near source; delivered cargo cannot be reversed")
	if row.status=="queued":
		if not storage.cancel_queued_haul(row.source_lot,str(row.destination),id):return _fail("Queued cargo ownership changed")
		row.status="cancelled";row.resolved_day=day;vehicles[row.vehicle_id].active_job="";_active_jobs.erase(id)
	else:row.status="returning"
	row.cancel_day=day
	if row.status=="cancelled":_index_regional_completion(row)
	return {"ok":true,"replayed":false,"return_required":row.status=="returning"}

func lifetime_assignments()->Array:return worker_history.duplicate(true)
func history_summary(worker:String)->Dictionary:return _history_by_worker.get(worker,{"days":0,"last_day":-1}).duplicate(true)
func daily_assignments(day:int)->Array:
	if day!=last_day:return []
	var result:Array=[]
	for i in range(worker_history.size()-1,-1,-1):
		var row:Dictionary=worker_history[i]
		if int(row.day)<day:break
		if int(row.day)==day:result.push_front(row.duplicate(true))
	return result
func _record_history(rows:Array)->void:
	rows.sort_custom(func(a,b):return str(a.entity_id)<str(b.entity_id))
	for row in rows:
		worker_history.append(row)
		var summary:Dictionary=_history_by_worker.get(row.entity_id,{"days":0,"last_day":-1})
		summary.days+=1;summary.last_day=row.day;_history_by_worker[row.entity_id]=summary
func proof(worker:String,day:int)->Dictionary:
	for row in daily_assignments(day):
		if row.entity_id==worker:return row
	return {}
func _take(pool:Array,count:int)->Array:
	if pool.size()<count:return []
	var result:Array=[]
	for i in count:result.append(pool.pop_front())
	return result
func _finish(row:Dictionary,day:int,returning:bool)->bool:
	var destination:String=row.source if returning else row.destination
	var b:=_site(destination)
	if b.is_empty():return false
	var receipt:=""
	if row.has("regional"):
		var lost:=Regional.loss(int(row.units),int(row.regional.spoilage_rate),int(row.dispatch_day),day)
		var result:Dictionary=storage.finish_regional_haul(stock,_cargo_receipt(row.serial),destination,str(b.definition_id),row.id,str(row.resource),int(row.units),str(row.source),str(row.destination),lost,_loss_receipt(row.serial) if lost>0 else "",b)
		if not result.get("ok",false):return false
		receipt=str(result.receipt);row.regional.loss_units=lost
	else:
		receipt=storage.finish_haul(stock,_cargo_receipt(row.serial),destination,str(b.definition_id),row.id,str(row.resource),int(row.units),str(row.source),str(row.destination),b)
		if receipt.is_empty():return false
	row.delivery_receipt=receipt;row.resolved_day=day;row.status="cancelled" if returning else "delivered"
	_index_regional_completion(row)
	var v:Dictionary=vehicles[row.vehicle_id];v.location=destination;v.active_job="";_active_jobs.erase(str(row.id))
	return true

func _regional_receipt_preflight(pool:Array)->bool:
	# When any regional job operates, reserve enough remaining receipt slots
	# for all possible dispatches/final deliveries in this bounded work lay
	# before changing workers or cargo. Avoid technical-limit spoilage.
	if pool.is_empty() or not _active_jobs.any(func(id):return jobs[id].has("regional")):return true
	var needed:=0
	for id in _active_jobs:
		var row:Dictionary=jobs[id]
		if row.status=="queued":needed+=1
		var spec:=Assets.vehicle(str(vehicles[row.vehicle_id].type));var speed:=_speed(row,spec)
		if (row.status=="returning" and int(row.progress_m)<=speed) or (row.status!="returning" and int(row.distance_m)-int(row.progress_m)<=speed):
			needed+=2 if row.has("regional") else 1
	return needed<=stock.receipt_capacity_remaining()

func advance_day(day:int,worker_ids:Array)->Dictionary:
	# Caller is the trusted named-work allocator, never a player command.
	if not valid or day<last_day or day>last_day+1 or worker_ids.size()>MAX_WORKERS:return _fail("Invalid local logistics day")
	var seen:Dictionary={};var pool:Array=[]
	for id in worker_ids:
		if not _id_ok(id) or seen.has(id):return _fail("Invalid or duplicate named hauler")
		seen[id]=true;pool.append(id)
	if day==last_day:
		for row in daily_assignments(day):
			if not seen.has(row.entity_id):return _fail("Conflicting repeated named haul shift")
		return {"ok":true,"day":day,"assignments":daily_assignments(day),"replayed":true}
	if owner.current_day()!=day or owner.pending_work() or stock.is_tick_pending() or int(stock.clock)!=day*24:return _fail("Finish construction and production day first")
	if not _regional_receipt_preflight(pool):return _fail("Production receipt limit reached; regional cargo day retained without new work or spoilage")
	# Stable creation order. One allocation per offered identity; no
	# concurrent state changes, no hidden unnamed work. Stop before the
	# bounded historical proof ledger fills rather than discard evidence.
	var actual:Array=[]
	for vehicle_id in _assembling.duplicate():
		var v:Dictionary=vehicles[vehicle_id]
		var n:int=v.serial
		if v.status!="assembling" or _site(v.depot).is_empty() or pool.is_empty() or worker_history.size()+actual.size()>=MAX_HISTORY:continue
		var spec:=Assets.vehicle(v.type)
		var completing:=int(v.assembly_steps)+1>=int(spec.assembly_days)
		if completing and not stock.consume_reservation(_assembly_receipt(n)):continue
		v.last_workers=_take(pool,1);v.last_work_day=day;v.assembly_steps+=1
		for worker in v.last_workers:actual.append({"entity_id":worker,"station":v.id,"action":"assemble","day":day})
		if completing:v.status="ready";v.built_day=day;_assembling.erase(str(v.id))
	for job_id in _active_jobs.duplicate():
		var row:Dictionary=jobs[job_id]
		var n:int=row.serial
		if not _active_status(str(row.status)):continue
		var a:=_site(row.source,row.status!="outbound");var b:=_site(row.destination,row.status!="returning")
		var spec:=Assets.vehicle(vehicles[row.vehicle_id].type)
		if a.is_empty() or b.is_empty() or pool.size()<int(spec.crew) or worker_history.size()+actual.size()+int(spec.crew)>MAX_HISTORY or not _route_open(row,a,b,spec,day):continue
		if row.status=="queued":
			if not storage.dispatch_haul(stock,str(row.source),str(a.definition_id),str(row.source_lot),row.id,_cargo_receipt(n)):continue
			row.status="outbound";row.dispatch_day=day
		var returning:bool=row.status=="returning"
		row.last_workers=_take(pool,int(spec.crew));row.last_work_day=day
		for worker in row.last_workers:actual.append({"entity_id":worker,"station":row.id,"action":"return cargo" if returning else "haul cargo","day":day})
		if returning:
			row.return_steps+=1;row.progress_m=maxi(0,int(row.progress_m)-_speed(row,spec))
			if int(row.progress_m)==0:_finish(row,day,true)
		else:
			row.outbound_steps+=1;row.progress_m=mini(int(row.distance_m),int(row.progress_m)+_speed(row,spec))
			if int(row.progress_m)==int(row.distance_m):_finish(row,day,false)
	last_day=day;_record_history(actual)
	if not _replenishment.is_empty():_schedule_replenishment(day)
	return {"ok":true,"day":day,"assignments":daily_assignments(day),"replayed":false}

func _index_regional_completion(row:Dictionary)->void:
	if not row.has("regional") or int(row.resolved_day)<0:return
	var day:=int(row.resolved_day)
	var ids:Array=_regional_completed_by_day.get(day,[])
	ids.append(str(row.id));ids.sort();_regional_completed_by_day[day]=ids

# Journal catch-up must not walk every elapsed day or silently stop at
# day 366. The completed-day index is derived from validated owner jobs.
# Normal one-day polling remains a single indexed lookup; larger gaps
# enumerate only the bounded retained regional job dates.
func regional_report_days(prior_day:int,through:int)->Array[int]:
	var days:Array[int]=[]
	if through<=prior_day:return days
	if through-prior_day<=32:
		for day in range(maxi(0,prior_day+1),through+1):
			if _regional_completed_by_day.has(day):days.append(day)
	else:
		for day in _regional_completed_by_day:
			if int(day)>prior_day and int(day)<=through:days.append(int(day))
		days.sort()
	return days

func regional_report(day:int)->Array:
	# Derived from persisted authoritative job history, no global job scan.
	# Use the resolved day once at the journal boundary.
	var rows:Array=[]
	for id in _regional_completed_by_day.get(day,[]):
		var row:Dictionary=jobs[id]
		var loss:=int(row.regional.loss_units)
		rows.append({"id":id,"day":day,"resource":row.resource,"units":int(row.units)-loss,"lost":loss,"status":row.status,"dispatched":int(row.dispatch_day)>=0,"source":row.source,"destination":row.destination,"fee":int(row.regional.fee_amount)})
	return rows

## Bounded active cargo projection, separate from local storage and
## globally available stock. A queued lot remains at source; a dispatched
## lot is owned by its cargo receipt until delivery or return.
func storage_cargo_overview(day:int)->Dictionary:
	if day!=last_day:return {}
	var queued:Array[Dictionary]=[];var transit:Array[Dictionary]=[]
	var queued_units:=0;var transit_units:=0
	for id in _active_jobs:
		var row:Dictionary=jobs[id]
		var item:Dictionary={"id":str(id),"source":str(row.source),"destination":str(row.destination),"resource":str(row.resource),"name":str(stock.resource(str(row.resource)).get("name",row.resource)),"units":int(row.units),"status":str(row.status)}
		if row.status=="queued":
			queued_units+=int(row.units);queued.append(item)
		elif row.status in ["outbound","returning"]:
			transit_units+=int(row.units);transit.append(item)
	return {"queued_units":queued_units,"transit_units":transit_units,"queued":queued,"transit":transit}

func view(day:int)->Dictionary:
	var rows:Array=[]
	for id in _active_jobs:rows.append(jobs[id].duplicate(true))
	for n in range(job_serial,maxi(0,job_serial-32),-1):
		var id:=_job_id(n)
		if not id in _active_jobs:rows.append(jobs[id].duplicate(true))
	return {"day":last_day,"ready":day==last_day,"vehicles":vehicles.values().duplicate(true),"jobs":rows,"job_count":jobs.size(),"next_vehicle_serial":vehicle_serial+1,"next_job_serial":job_serial+1,"active_jobs":_active_count(),"history_full":worker_history.size()>=MAX_HISTORY,"regional_enabled":Regional.enabled(world),"regional_corridors":_regional_corridors.size(),"regional_corridor_limit":Regional.MAX_CORRIDORS,"replenishment":_replenishment_views()}
func reservation_ids()->Array:
	var ids:Array=[]
	for row in vehicles.values():ids.append(_assembly_receipt(row.serial))
	for row in jobs.values():
		if int(row.dispatch_day)>=0:
			ids.append(_cargo_receipt(row.serial))
			if int(row.get("regional",{}).get("loss_units",0))>0:ids.append(_loss_receipt(row.serial))
	return ids
func snapshot()->Dictionary:
	var result:Dictionary={"schema":REGIONAL_SCHEMA if not _regional_corridors.is_empty() else SCHEMA,"day":last_day,"vehicle_serial":vehicle_serial,"job_serial":job_serial,"vehicles":vehicles.duplicate(true),"jobs":jobs.duplicate(true),"worker_history":worker_history.duplicate(true)}
	if not _replenishment.is_empty():
		result["schema"]=REGIONAL_REPLENISH_SCHEMA if _replenishment.values().any(func(row):return row.has("fee_cap")) else REPLENISH_SCHEMA;result["replenishment"]=_replenishment.duplicate(true)
	return result
func _receipt(id:String,requirements:Dictionary,status:String,hour:int=-1)->bool:
	var r:Dictionary=stock.reservation(id)
	return r.get("status")==status and r.get("requirements")==requirements and (hour<0 or int(r.get("hour",-1))==hour)
func _workers(row:Dictionary,day:int,count:int)->bool:
	if not _whole(row.get("last_work_day"),-1,day) or not row.get("last_workers") is Array:return false
	if int(row.last_work_day)<0:return row.last_workers.is_empty()
	if row.last_workers.size()!=count:return false
	var seen:Dictionary={}
	for id in row.last_workers:
		if not _id_ok(id) or seen.has(id):return false
		seen[id]=true
	return true
func _decode_history(raw:Array,vs:Dictionary,js:Dictionary,day:int)->Dictionary:
	var counts:Dictionary={};var groups:Dictionary={};var ordered_groups:Array=[];var latest:Dictionary={};var decoded:Array=[];var summaries:Dictionary={}
	var prev_day:=-1;var prev_worker:=""
	for source in raw:
		if not source is Dictionary or source.size()!=4 or not _id_ok(source.get("entity_id")) or not source.get("station") is String or source.get("action") not in ["assemble","haul cargo","return cargo"] or not _whole(source.get("day"),1,day):return {}
		var worker:String=source.entity_id;var at:int=source.day;var station:String=source.station;var action:String=source.action
		if at<prev_day or (at==prev_day and worker<=prev_worker):return {}
		prev_day=at;prev_worker=worker
		var required:=1
		if action=="assemble":
			if not vs.has(station):return {}
			var v:Dictionary=vs[station]
			if at<=int(v.created_day) or (int(v.built_day)>=0 and at>int(v.built_day)) or (int(v.cancelled_day)>=0 and at>int(v.cancelled_day)):return {}
		else:
			if not js.has(station):return {}
			var j:Dictionary=js[station];required=int(Assets.vehicle(vs[j.vehicle_id].type).crew)
			if int(j.dispatch_day)<0 or at<int(j.dispatch_day) or (int(j.resolved_day)>=0 and at>int(j.resolved_day)):return {}
			if action=="return cargo":
				if int(j.cancel_day)<0 or at<=int(j.cancel_day):return {}
			elif int(j.cancel_day)>=0 and at>int(j.cancel_day):return {}
		var key:=station+":"+str(at)
		if not groups.has(key):
			groups[key]={"station":station,"action":action,"day":at,"workers":[],"required":required}
			ordered_groups.append(groups[key])
		var group:Dictionary=groups[key]
		if group.action!=action or group.workers.size()>=required:return {}
		group.workers.append(worker)
		if not latest.has(station) or at>=int(latest[station].day):latest[station]=group
		var normalized:Dictionary=source.duplicate(true);normalized.day=at;decoded.append(normalized)
		var summary:Dictionary=summaries.get(worker,{"days":0,"last_day":-1});summary.days+=1;summary.last_day=at;summaries[worker]=summary
	# History is already sorted by day and stable worker identity. Replay
	# each complete regional crew group in that chronological order against
	# the same validated geometry, speed and climate used by live movement.
	# Keep local/legacy haul decoding unchanged.
	var regional_progress:Dictionary={}
	var regional_sites:Dictionary={}
	var local_sites:Dictionary={}
	for group in ordered_groups:
		if group.workers.size()!=int(group.required):return {}
		var key:String=group.station+"|"+group.action
		counts[key]=int(counts.get(key,0))+1
		if group.action=="assemble":continue
		var j:Dictionary=js[group.station]
		if not j.has("regional"):
			# Cache only immutable scalar positions once per job. Existing
			# local depot history retains its established decoder.
			var jid:String=group.station
			if not local_sites.has(jid):
				var local_a:=_site(j.source,false);var local_b:=_site(j.destination,false)
				if not Assets.has(str(local_a.get("definition_id",""))) or not Assets.has(str(local_b.get("definition_id",""))):
					local_sites[jid]=[{"lat":local_a.lat,"lon":local_a.lon},{"lat":local_b.lat,"lon":local_b.lon}]
				else:local_sites[jid]=[]
			var local_endpoints:Array=local_sites[jid]
			# New local storage routes replay the same terrain proof used
			# by live named shifts, including physical return shifts.
			if not local_endpoints.is_empty() and not _dry_route(local_endpoints[0],local_endpoints[1],int(group.day)):return {}
			continue
		var at:int=group.day
		var returning:bool=group.action=="return cargo"
		var prior:int=regional_progress.get(group.station,0)
		var distance:int=j.distance_m
		var speed:int=j.regional.speed_m
		if not regional_progress.has(group.station):
			if returning or at!=int(j.dispatch_day):return {}
			regional_sites[group.station]=[_site(j.source,false),_site(j.destination,false)]
		if returning:
			if prior<=0 or prior>=distance or int(j.cancel_day)<0 or at<=int(j.cancel_day):return {}
		elif prior>=distance or int(j.cancel_day)>=0 and at>int(j.cancel_day):return {}
		var next:int=maxi(0,prior-speed) if returning else mini(distance,prior+speed)
		var endpoints:Array=regional_sites[group.station]
		if endpoints[0].is_empty() or endpoints[1].is_empty() or not Regional.weather_open(world,endpoints[0],endpoints[1],prior,next,distance,at):return {}
		# A physical endpoint completes exactly one directional trip. It
		# cannot be passed earlier, worked twice, or reversed after arrival.
		if (returning and next==0) or (not returning and next==distance):
			if int(j.resolved_day)!=at or j.status!=("cancelled" if returning else "delivered"):return {}
		regional_progress[group.station]=next
	for id in vs:
		var v:Dictionary=vs[id]
		if int(counts.get(id+"|assemble",0))!=int(v.assembly_steps):return {}
	for id in js:
		var j:Dictionary=js[id]
		if int(counts.get(id+"|haul cargo",0))!=int(j.outbound_steps) or int(counts.get(id+"|return cargo",0))!=int(j.return_steps):return {}
		if j.has("regional"):
			if int(regional_progress.get(id,0))!=int(j.progress_m) or regional_progress.has(id)!=(int(j.dispatch_day)>=0):return {}
	for station in vs.keys()+js.keys():
		var state:Dictionary=vs[station] if vs.has(station) else js[station]
		if not latest.has(station):
			if int(state.last_work_day)!=-1 or not state.last_workers.is_empty():return {}
		else:
			var claimed:Array=state.last_workers.duplicate();claimed.sort()
			if int(latest[station].day)!=int(state.last_work_day) or latest[station].workers!=claimed:return {}
	return {"rows":decoded,"summaries":summaries}
func restore(raw:Variant,day:int)->bool:
	if not valid or day<0 or day>MAX_DAY:return false
	if raw==null:
		for id in stock.validation_reservation_ids():
			if str(id).begins_with(ASSEMBLY_PREFIX) or str(id).begins_with(CARGO_PREFIX) or str(id).begins_with(LOSS_PREFIX):return false
		last_day=day;_replenishment.clear();return true
	if not raw is Dictionary or not _whole(raw.get("schema"),SCHEMA,REGIONAL_REPLENISH_SCHEMA) or raw.size()!=(8 if int(raw.schema)>=REPLENISH_SCHEMA else 7) or not _whole(raw.get("day"),day,day) or not _whole(raw.get("vehicle_serial"),0,MAX_VEHICLES) or not _whole(raw.get("job_serial"),0,MAX_JOBS) or not raw.get("vehicles") is Dictionary or raw.vehicles.size()!=int(raw.vehicle_serial) or not raw.get("jobs") is Dictionary or raw.jobs.size()!=int(raw.job_serial) or not raw.get("worker_history") is Array or raw.worker_history.size()>MAX_HISTORY:return false
	var policies:Dictionary={}
	if int(raw.schema)>=REPLENISH_SCHEMA:
		if not raw.get("replenishment") is Dictionary or raw.replenishment.is_empty() or raw.replenishment.size()>MAX_REPLENISH_RULES:return false
		for key in raw.replenishment:
			var policy:Variant=raw.replenishment[key]
			if not policy is Dictionary:return false
			var regional:bool=policy.has("fee_cap")
			if regional and (not _whole(policy.get("created_day"),0,day) or int(raw.schema)!=REGIONAL_REPLENISH_SCHEMA or not _whole(policy.get("fee_cap"),0,3) or not _whole(policy.get("last_checked_day"),int(policy.get("created_day",-1)),day)):return false
			if policy.size()!=(8 if regional else 6) or not _id_ok(policy.get("source")) or not _id_ok(policy.get("destination")) or not _id_ok(policy.get("resource")) or key!=_rule_key(policy.source,policy.destination,policy.resource) or not _whole(policy.get("created_day"),0,day) or not _rule_valid(policy.source,policy.destination,policy.resource,policy.get("target"),policy.get("retain"),regional):return false
			for endpoint in [policy.source,policy.destination]:
				var site:=_site(endpoint,false)
				var final_receipt:Dictionary=stock.reservation("build:"+endpoint+":stage:"+str(int(site.stage_index)-1))
				if int(policy.created_day)<=int(site.created_day) or final_receipt.get("status")!="consumed" or int(final_receipt.get("hour",-1))>int(policy.created_day)*24:return false
			policies[key]={"source":policy.source,"destination":policy.destination,"resource":policy.resource,"target":int(policy.target),"retain":int(policy.retain),"created_day":int(policy.created_day)}
			if regional:
				policies[key]["fee_cap"]=int(policy.fee_cap);policies[key]["last_checked_day"]=int(policy.last_checked_day)
		if int(raw.schema)==REGIONAL_REPLENISH_SCHEMA and not policies.values().any(func(row):return row.has("fee_cap")):return false
	var restored_vehicles:Dictionary={};var restored_jobs:Dictionary={};var expected:Dictionary={};var locations:Dictionary={};var vehicle_end_day:Dictionary={};var active_vehicle:Dictionary={};var claims:Array=[];var last_workers_seen:Dictionary={};var used_source:Dictionary={};var arrival_receipts:Dictionary={}
	var restored_corridors:Dictionary={};var pair_history:Dictionary={};var claim_records:Dictionary={}
	for n in range(1,int(raw.vehicle_serial)+1):
		var id:=_vehicle_id(n);var v:Variant=raw.vehicles.get(id)
		if not v is Dictionary or v.get("id")!=id or not _whole(v.get("serial"),n,n) or not v.get("type") is String or not v.get("depot") is String or not v.get("location") is String or not v.get("active_job") is String or v.get("status") not in ["assembling","ready","cancelled"] or not _whole(v.get("created_day"),0,day) or not _whole(v.get("built_day"),-1,day) or not _whole(v.get("cancelled_day"),-1,day):return false
		var spec:=Assets.vehicle(v.type);var depot:=_site(v.depot,false)
		if spec.is_empty() or not Assets.can_assemble(str(depot.get("definition_id",""))) or not _whole(v.get("assembly_steps"),0,int(spec.assembly_days)) or not _workers(v,day,1):return false
		var status:="reserved"
		if v.status=="ready":
			status="consumed"
			if int(v.assembly_steps)!=int(spec.assembly_days) or int(v.built_day)<=int(v.created_day) or int(v.cancelled_day)!=-1 or int(v.last_work_day)!=int(v.built_day):return false
		elif v.status=="cancelled":
			status="released"
			if int(v.cancelled_day)<int(v.created_day) or int(v.built_day)!=-1 or int(v.assembly_steps)>=int(spec.assembly_days) or not str(v.active_job).is_empty():return false
		elif int(v.built_day)!=-1 or int(v.cancelled_day)!=-1 or int(v.assembly_steps)>=int(spec.assembly_days) or not str(v.active_job).is_empty():return false
		if int(v.assembly_steps)>day-int(v.created_day) or (int(v.assembly_steps)==0)!=(int(v.last_work_day)<0) or (int(v.last_work_day)>=0 and (int(v.last_work_day)<=int(v.created_day) or (v.status=="cancelled" and int(v.last_work_day)>int(v.cancelled_day)))):return false
		var receipt:=_assembly_receipt(n)
		if not _receipt(receipt,spec.materials,status,int(v.created_day)*24):return false
		expected[receipt]=true
		var normalized:Dictionary=v.duplicate(true)
		for key in ["serial","created_day","built_day","cancelled_day","assembly_steps","last_work_day"]:normalized[key]=int(normalized[key])
		restored_vehicles[id]=normalized;locations[id]=v.depot;vehicle_end_day[id]=int(v.built_day)
		if int(v.last_work_day)==day:
			for worker in v.last_workers:
				if last_workers_seen.has(worker):return false
				last_workers_seen[worker]=true
	for n in range(1,int(raw.job_serial)+1):
		var id:=_job_id(n);var row:Variant=raw.jobs.get(id)
		if not row is Dictionary or row.get("id")!=id or not _whole(row.get("serial"),n,n) or not row.get("source") is String or not row.get("destination") is String or row.source==row.destination or not row.get("source_lot") is String or not row.get("vehicle_id") is String or not restored_vehicles.has(row.vehicle_id) or not row.get("resource") is String or not row.get("delivery_receipt") is String or row.get("status") not in ["queued","outbound","returning","delivered","cancelled"]:return false
		var v:Dictionary=restored_vehicles[row.vehicle_id];var spec:=Assets.vehicle(v.type)
		var a:=_site(row.source,false);var b:=_site(row.destination,false)
		if a.is_empty() or b.is_empty() or v.status!="ready" or locations[row.vehicle_id]!=row.source or active_vehicle.has(row.vehicle_id) or not _whole(row.get("units"),1,int(spec.load)) or not _whole(row.get("distance_m"),1,Regional.MAX_DISTANCE_M if row.has("regional") else int(REACH)) or int(row.distance_m)!=ceili(_distance(a,b)) or not _whole(row.get("requested_day"),int(vehicle_end_day[row.vehicle_id]),day) or not _whole(row.get("dispatch_day"),-1,day) or not _whole(row.get("cancel_day"),-1,day) or not _whole(row.get("resolved_day"),-1,day) or not _whole(row.get("progress_m"),0,int(row.distance_m)) or not _whole(row.get("outbound_steps"),0,day) or not _whole(row.get("return_steps"),0,day) or not _workers(row,day,int(spec.crew)):return false
		# For the three newly supported endpoint identities, require
		# existing completed paid site and a permitted exact whole lot at
		# the historical request boundary. Preserve old depot decoder.
		if not Assets.has(str(a.definition_id)) or not Assets.has(str(b.definition_id)):
			if row.has("regional") or not storage.haul_accepts_resource(stock,str(a.definition_id),str(row.resource),true) or not storage.haul_accepts_resource(stock,str(b.definition_id),str(row.resource)) or int(row.units)>Cache.lot_limit_for(str(a.definition_id),a) or int(row.units)>Cache.lot_limit_for(str(b.definition_id),b) or not _dry_route(a,b,int(row.requested_day)):return false
			for site in [a,b]:
				var paid:Dictionary=stock.reservation("build:"+str(site.id)+":stage:"+str(int(site.stage_index)-1))
				if paid.get("status")!="consumed" or int(paid.get("hour",-1))>int(row.requested_day)*24 or int(site.created_day)>=int(row.requested_day):return false
		var regional:Dictionary={}
		if row.has("regional"):
			if int(raw.schema)==SCHEMA or not row.regional is Dictionary or row.regional.size()!=9:return false
			var geometry:=_regional_geometry(a,b)
			if geometry.is_empty():return false
			var speed:=Regional.speed(geometry,str(v.type))
			var rate:=Regional.spoilage_rate(stock.catalog,str(row.resource))
			var required_fee:=Regional.freight_fee(int(row.distance_m))
			var r:Dictionary=row.regional
			if r.get("source_region")!=geometry.source_region or r.get("destination_region")!=geometry.destination_region or r.get("corridor")!=geometry.corridor or r.get("pair")!=geometry.pair or r.get("roughness_permille")!=geometry.roughness_permille or speed<=0 or r.get("speed_m")!=speed or rate<0 or r.get("spoilage_rate")!=rate or not _whole(r.get("loss_units"),0,int(row.units)) or not _whole(r.get("fee_amount"),0,required_fee) or int(r.fee_amount) not in [0,required_fee]:return false
			regional={"source_region":int(r.source_region),"destination_region":int(r.destination_region),"corridor":str(r.corridor),"pair":str(r.pair),"roughness_permille":int(r.roughness_permille),"speed_m":speed,"spoilage_rate":rate,"loss_units":int(r.loss_units),"fee_amount":int(r.fee_amount)}
			restored_corridors[regional.corridor]=true
			if restored_corridors.size()>Regional.MAX_CORRIDORS:return false
			# Stable request order, remove completed or cancelled earlier
			# trips before admitting this historical pair reservation.
			var prior:Array=pair_history.get(regional.pair,[])
			prior=prior.filter(func(done):return int(done)<0 or int(done)>int(row.requested_day))
			if prior.size()>=Regional.MAX_CONVOYS_PER_PAIR:return false
			prior.append(int(row.resolved_day));pair_history[regional.pair]=prior
		var req:Dictionary={row.resource:int(row.units)};var cargo:=_cargo_receipt(n)
		var original:Dictionary=stock.reservation(row.source_lot)
		if not str(row.source_lot).begins_with("cache:"+str(row.source)+":") or original.get("requirements")!=req or int(original.get("hour",-1))>int(row.requested_day)*24:return false
		var steps:int=int(row.outbound_steps)+int(row.return_steps)
		var speed:=int(regional.speed_m) if not regional.is_empty() else int(spec.travel_m)
		var computed:=maxi(0,mini(int(row.distance_m),int(row.outbound_steps)*speed)-int(row.return_steps)*speed)
		if computed!=int(row.progress_m) or steps>day-int(row.requested_day) or (steps==0)!=(int(row.last_work_day)<0):return false
		var dispatched:=int(row.dispatch_day)>=0
		if dispatched:
			if used_source.has(row.source_lot):return false
			used_source[row.source_lot]=true
			if int(row.dispatch_day)<=int(row.requested_day) or int(row.outbound_steps)<1 or original.status!="released" or steps>day-int(row.dispatch_day)+1:return false
			var active:=_active_status(row.status)
			if not _receipt(cargo,req,"reserved" if active else "released",int(row.dispatch_day)*24):return false
			expected[cargo]=true
		elif not stock.reservation(cargo).is_empty() or steps!=0:return false
		var lost:=0
		if not regional.is_empty():
			if dispatched and row.status in ["delivered","cancelled"]:
				lost=Regional.loss(int(row.units),int(regional.spoilage_rate),int(row.dispatch_day),int(row.resolved_day))
			if int(regional.loss_units)!=lost:return false
			if lost>0:
				var lost_id:=_loss_receipt(n)
				if not _receipt(lost_id,{str(row.resource):lost},"consumed",int(row.resolved_day)*24):return false
				expected[lost_id]=true
			elif not stock.reservation(_loss_receipt(n)).is_empty():return false
		match str(row.status):
			"queued":
				if dispatched or int(row.cancel_day)!=-1 or int(row.resolved_day)!=-1 or not row.delivery_receipt.is_empty() or original.status!="reserved":return false
			"outbound":
				if not dispatched or int(row.cancel_day)!=-1 or int(row.resolved_day)!=-1 or int(row.return_steps)!=0 or not row.delivery_receipt.is_empty():return false
			"returning":
				if not dispatched or int(row.cancel_day)<int(row.dispatch_day) or int(row.resolved_day)!=-1 or not row.delivery_receipt.is_empty():return false
			"delivered","cancelled":
				var returned:bool=row.status=="cancelled"
				if not _whole(row.resolved_day,int(row.requested_day),day):return false
				if returned:
					if not _whole(row.cancel_day,int(row.requested_day),int(row.resolved_day)) or int(row.progress_m)!=0:return false
				elif not dispatched or int(row.cancel_day)!=-1 or int(row.return_steps)!=0 or int(row.progress_m)!=int(row.distance_m):return false
				if dispatched:
					var endpoint:String=row.source if returned else row.destination
					if int(row.last_work_day)!=int(row.resolved_day):return false
					var delivered_units:int=int(row.units)-lost
					if delivered_units>0:
						var delivered:Dictionary=stock.reservation(row.delivery_receipt)
						if arrival_receipts.has(row.delivery_receipt) or not row.delivery_receipt.begins_with("cache:"+endpoint+":") or delivered.get("status") not in ["reserved","released"] or delivered.get("requirements")!={str(row.resource):delivered_units} or int(delivered.get("hour",-1))!=int(row.resolved_day)*24:return false
						arrival_receipts[row.delivery_receipt]=true
					elif not row.delivery_receipt.is_empty():return false
				elif not returned or not row.delivery_receipt.is_empty() or int(row.cancel_day)!=int(row.resolved_day):return false
				locations[row.vehicle_id]=row.source if returned else row.destination
				vehicle_end_day[row.vehicle_id]=row.resolved_day
		if _active_status(row.status):
			active_vehicle[row.vehicle_id]=id
			claims.append({"token":id,"source":row.source,"source_type":str(a.definition_id),"destination":row.destination,"destination_type":str(b.definition_id),"lot":row.source_lot,"resource":row.resource,"units":int(row.units),"dispatched":dispatched})
			claim_records[row.source]=a;claim_records[row.destination]=b
		if int(row.last_work_day)==day:
			for worker in row.last_workers:
				if last_workers_seen.has(worker):return false
				last_workers_seen[worker]=true
		var normalized:Dictionary=row.duplicate(true)
		for key in ["serial","units","distance_m","progress_m","outbound_steps","return_steps","requested_day","dispatch_day","cancel_day","resolved_day","last_work_day"]:normalized[key]=int(normalized[key])
		if not regional.is_empty():normalized["regional"]=regional
		restored_jobs[id]=normalized
	if claims.size()>MAX_ACTIVE or (int(raw.schema)<REPLENISH_SCHEMA and (raw.schema==REGIONAL_SCHEMA)!=(not restored_corridors.is_empty())):return false
	for id in restored_vehicles:
		var v:Dictionary=restored_vehicles[id]
		if v.location!=locations[id] or v.active_job!=active_vehicle.get(id,""):return false
	for id in stock.validation_reservation_ids():
		if (str(id).begins_with(ASSEMBLY_PREFIX) or str(id).begins_with(CARGO_PREFIX) or str(id).begins_with(LOSS_PREFIX)) and not expected.has(id):return false
	var history:=_decode_history(raw.worker_history,restored_vehicles,restored_jobs,day)
	if history.is_empty() or not storage.restore_haul_claims(stock,claims,claim_records):return false
	worker_history=history.rows;_history_by_worker=history.summaries;_replenishment=policies
	vehicles=restored_vehicles;jobs=restored_jobs;vehicle_serial=int(raw.vehicle_serial);job_serial=int(raw.job_serial);last_day=day
	_regional_corridors=restored_corridors;_endpoint_count=-1;_endpoint_ids.clear()
	_assembling.clear();_active_jobs.clear();_regional_completed_by_day.clear()
	for id in vehicles:
		if vehicles[id].status=="assembling":_assembling.append(id)
	for id in jobs:
		if _active_status(str(jobs[id].status)):_active_jobs.append(id)
		else:_index_regional_completion(jobs[id])
	return true
