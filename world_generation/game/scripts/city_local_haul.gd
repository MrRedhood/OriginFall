extends RefCounted
## Actual local cargo ownership. No free stock: assembly reserves materials;
## dispatch atomically rekeys an existing cache lot into transit escrow;
## arrival rekeys that same escrow into a destination lot. Source return space
## remains reserved until completion, so cancellation never teleports cargo.
## This service consumes only willing named workers offered by the daily owner.
const Assets=preload("res://game/scripts/city_haul_catalog.gd")
const SCHEMA:=1
const MAX_DAY:=40000000
const MAX_VEHICLES:=64
const MAX_JOBS:=2048
const MAX_ACTIVE:=24
const MAX_WORKERS:=32
const MAX_HISTORY:=32768
const REACH:=160.0
const ASSEMBLY_PREFIX:="haul:assembly:"
const CARGO_PREFIX:="haul:cargo:"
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
func _active_status(status:String)->bool:return status in ["queued","outbound","returning"]
func needs_workers()->bool:
	if worker_history.size()>=MAX_HISTORY:return false
	for v in vehicles.values():
		if v.status=="assembling":return true
	for row in jobs.values():
		if _active_status(str(row.status)):return true
	return false
func _active_count()->int:return _active_jobs.size()
func _site(id:String,working:bool=true)->Dictionary:
	var b:Dictionary=owner.get_instance(id)
	if b.is_empty() or not Assets.has(str(b.get("definition_id",""))) or b.status not in ["complete","repairing"]:return {}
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

func haul_quote(source:String,destination:String,lot_id:String,vehicle_id:String,lat:float,lon:float,day:int)->Dictionary:
	if not _boundary(day):return _fail("Wait for completed logistics calendar")
	if source==destination or not vehicles.has(vehicle_id):return _fail("Select distinct endpoints and built carrier")
	var a:=_site(source);var b:=_site(destination)
	var v:Dictionary=vehicles[vehicle_id];var spec:=Assets.vehicle(v.type)
	if not _near(a,lat,lon) or not _near(b,lat,lon) or v.status!="ready" or str(v.location)!=source or not str(v.active_job).is_empty():return _fail("Operational nearby stores and idle carrier at source required")
	if not _dry_route(a,b,day):return _fail("Local dry cargo route is inaccessible")
	if job_serial>=MAX_JOBS or _active_count()>=MAX_ACTIVE:return _fail("Local cargo queue limit reached")
	var lot:Dictionary=storage.haul_lot(source,lot_id)
	if lot.is_empty() or int(lot.units)>int(spec.load):return _fail("Choose a whole available lot within carrier capacity")
	if not storage.haul_destination_available(stock,destination,str(b.definition_id),str(lot.resource),int(lot.units)):return _fail("Destination cannot hold this owned cargo lot")
	var travel:=maxi(1,ceili(_distance(a,b)))
	return {"ok":true,"source":source,"destination":destination,"lot_id":lot_id,"resource":lot.resource,"units":int(lot.units),"carrier":v.type,"distance_m":travel,"required_shifts":ceili(float(travel)/float(spec.travel_m)),"workers":spec.crew,"next_serial":job_serial+1}

func request(source:String,destination:String,lot_id:String,vehicle_id:String,lat:float,lon:float,day:int,serial:int)->Dictionary:
	var id:=_job_id(serial)
	if jobs.has(id):
		var old:Dictionary=jobs[id]
		return {"ok":true,"job":old.duplicate(true),"replayed":true} if old.source==source and old.destination==destination and old.source_lot==lot_id and old.vehicle_id==vehicle_id else _fail("Conflicting haul request")
	if serial!=job_serial+1:return _fail("Invalid cargo serial")
	var q:=haul_quote(source,destination,lot_id,vehicle_id,lat,lon,day)
	if not q.ok:return q
	if not storage.prepare_haul(stock,source,lot_id,destination,str(_site(destination).definition_id),id):return _fail("Cargo lot or receiving slot changed")
	var row:Dictionary={"id":id,"serial":serial,"source":source,"destination":destination,"source_lot":lot_id,"vehicle_id":vehicle_id,"resource":q.resource,"units":q.units,"distance_m":q.distance_m,"progress_m":0,"outbound_steps":0,"return_steps":0,"requested_day":day,"dispatch_day":-1,"cancel_day":-1,"resolved_day":-1,"status":"queued","delivery_receipt":"","last_work_day":-1,"last_workers":[]}
	jobs[id]=row;job_serial=serial;vehicles[vehicle_id].active_job=id;_active_jobs.append(id)
	return {"ok":true,"job":row.duplicate(true),"replayed":false}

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
	var receipt:String=storage.finish_haul(stock,_cargo_receipt(row.serial),destination,str(b.definition_id),row.id,str(row.resource),int(row.units),str(row.source),str(row.destination))
	if receipt.is_empty():return false
	row.delivery_receipt=receipt;row.resolved_day=day;row.status="cancelled" if returning else "delivered"
	var v:Dictionary=vehicles[row.vehicle_id];v.location=destination;v.active_job="";_active_jobs.erase(str(row.id))
	return true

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
		if a.is_empty() or b.is_empty() or pool.size()<int(spec.crew) or worker_history.size()+actual.size()+int(spec.crew)>MAX_HISTORY or not _dry_route(a,b,day):continue
		if row.status=="queued":
			if not storage.dispatch_haul(stock,str(row.source),str(a.definition_id),str(row.source_lot),row.id,_cargo_receipt(n)):continue
			row.status="outbound";row.dispatch_day=day
		var returning:bool=row.status=="returning"
		row.last_workers=_take(pool,int(spec.crew));row.last_work_day=day
		for worker in row.last_workers:actual.append({"entity_id":worker,"station":row.id,"action":"return cargo" if returning else "haul cargo","day":day})
		if returning:
			row.return_steps+=1;row.progress_m=maxi(0,int(row.progress_m)-int(spec.travel_m))
			if int(row.progress_m)==0:_finish(row,day,true)
		else:
			row.outbound_steps+=1;row.progress_m=mini(int(row.distance_m),int(row.progress_m)+int(spec.travel_m))
			if int(row.progress_m)==int(row.distance_m):_finish(row,day,false)
	last_day=day;_record_history(actual)
	return {"ok":true,"day":day,"assignments":daily_assignments(day),"replayed":false}

func view(day:int)->Dictionary:
	var rows:Array=[]
	for id in _active_jobs:rows.append(jobs[id].duplicate(true))
	for n in range(job_serial,maxi(0,job_serial-32),-1):
		var id:=_job_id(n)
		if not id in _active_jobs:rows.append(jobs[id].duplicate(true))
	return {"day":last_day,"ready":day==last_day,"vehicles":vehicles.values().duplicate(true),"jobs":rows,"job_count":jobs.size(),"next_vehicle_serial":vehicle_serial+1,"next_job_serial":job_serial+1,"active_jobs":_active_count(),"history_full":worker_history.size()>=MAX_HISTORY}
func reservation_ids()->Array:
	var ids:Array=[]
	for row in vehicles.values():ids.append(_assembly_receipt(row.serial))
	for row in jobs.values():
		if int(row.dispatch_day)>=0:ids.append(_cargo_receipt(row.serial))
	return ids
func snapshot()->Dictionary:
	return {"schema":SCHEMA,"day":last_day,"vehicle_serial":vehicle_serial,"job_serial":job_serial,"vehicles":vehicles.duplicate(true),"jobs":jobs.duplicate(true),"worker_history":worker_history.duplicate(true)}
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
	var counts:Dictionary={};var groups:Dictionary={};var latest:Dictionary={};var decoded:Array=[];var summaries:Dictionary={}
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
		if not groups.has(key):groups[key]={"station":station,"action":action,"day":at,"workers":[],"required":required}
		var group:Dictionary=groups[key]
		if group.action!=action or group.workers.size()>=required:return {}
		group.workers.append(worker)
		if not latest.has(station) or at>=int(latest[station].day):latest[station]=group
		var normalized:Dictionary=source.duplicate(true);normalized.day=at;decoded.append(normalized)
		var summary:Dictionary=summaries.get(worker,{"days":0,"last_day":-1});summary.days+=1;summary.last_day=at;summaries[worker]=summary
	for group in groups.values():
		if group.workers.size()!=int(group.required):return {}
		var key:String=group.station+"|"+group.action
		counts[key]=int(counts.get(key,0))+1
	for id in vs:
		var v:Dictionary=vs[id]
		if int(counts.get(id+"|assemble",0))!=int(v.assembly_steps):return {}
	for id in js:
		var j:Dictionary=js[id]
		if int(counts.get(id+"|haul cargo",0))!=int(j.outbound_steps) or int(counts.get(id+"|return cargo",0))!=int(j.return_steps):return {}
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
			if str(id).begins_with(ASSEMBLY_PREFIX) or str(id).begins_with(CARGO_PREFIX):return false
		last_day=day;return true
	if not raw is Dictionary or raw.size()!=7 or raw.get("schema")!=SCHEMA or not _whole(raw.get("day"),day,day) or not _whole(raw.get("vehicle_serial"),0,MAX_VEHICLES) or not _whole(raw.get("job_serial"),0,MAX_JOBS) or not raw.get("vehicles") is Dictionary or raw.vehicles.size()!=int(raw.vehicle_serial) or not raw.get("jobs") is Dictionary or raw.jobs.size()!=int(raw.job_serial) or not raw.get("worker_history") is Array or raw.worker_history.size()>MAX_HISTORY:return false
	var restored_vehicles:Dictionary={};var restored_jobs:Dictionary={};var expected:Dictionary={};var locations:Dictionary={};var vehicle_end_day:Dictionary={};var active_vehicle:Dictionary={};var claims:Array=[];var last_workers_seen:Dictionary={};var used_source:Dictionary={};var arrival_receipts:Dictionary={}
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
		if a.is_empty() or b.is_empty() or v.status!="ready" or locations[row.vehicle_id]!=row.source or active_vehicle.has(row.vehicle_id) or not _whole(row.get("units"),1,int(spec.load)) or not _whole(row.get("distance_m"),1,int(REACH)) or int(row.distance_m)!=ceili(_distance(a,b)) or not _whole(row.get("requested_day"),int(vehicle_end_day[row.vehicle_id]),day) or not _whole(row.get("dispatch_day"),-1,day) or not _whole(row.get("cancel_day"),-1,day) or not _whole(row.get("resolved_day"),-1,day) or not _whole(row.get("progress_m"),0,int(row.distance_m)) or not _whole(row.get("outbound_steps"),0,day) or not _whole(row.get("return_steps"),0,day) or not _workers(row,day,int(spec.crew)):return false
		var req:Dictionary={row.resource:int(row.units)};var cargo:=_cargo_receipt(n)
		var original:Dictionary=stock.reservation(row.source_lot)
		if not str(row.source_lot).begins_with("cache:"+str(row.source)+":") or original.get("requirements")!=req or int(original.get("hour",-1))>int(row.requested_day)*24:return false
		var steps:int=int(row.outbound_steps)+int(row.return_steps)
		var computed:=maxi(0,mini(int(row.distance_m),int(row.outbound_steps)*int(spec.travel_m))-int(row.return_steps)*int(spec.travel_m))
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
					var delivered:Dictionary=stock.reservation(row.delivery_receipt)
					if arrival_receipts.has(row.delivery_receipt) or int(row.last_work_day)!=int(row.resolved_day) or not row.delivery_receipt.begins_with("cache:"+endpoint+":") or delivered.get("status") not in ["reserved","released"] or delivered.get("requirements")!=req or int(delivered.get("hour",-1))!=int(row.resolved_day)*24:return false
					arrival_receipts[row.delivery_receipt]=true
				elif not returned or not row.delivery_receipt.is_empty() or int(row.cancel_day)!=int(row.resolved_day):return false
				locations[row.vehicle_id]=row.source if returned else row.destination
				vehicle_end_day[row.vehicle_id]=row.resolved_day
		if _active_status(row.status):
			active_vehicle[row.vehicle_id]=id
			claims.append({"token":id,"source":row.source,"source_type":str(a.definition_id),"destination":row.destination,"destination_type":str(b.definition_id),"lot":row.source_lot,"resource":row.resource,"units":int(row.units),"dispatched":dispatched})
		if int(row.last_work_day)==day:
			for worker in row.last_workers:
				if last_workers_seen.has(worker):return false
				last_workers_seen[worker]=true
		var normalized:Dictionary=row.duplicate(true)
		for key in ["serial","units","distance_m","progress_m","outbound_steps","return_steps","requested_day","dispatch_day","cancel_day","resolved_day","last_work_day"]:normalized[key]=int(normalized[key])
		restored_jobs[id]=normalized
	if claims.size()>MAX_ACTIVE:return false
	for id in restored_vehicles:
		var v:Dictionary=restored_vehicles[id]
		if v.location!=locations[id] or v.active_job!=active_vehicle.get(id,""):return false
	for id in stock.validation_reservation_ids():
		if (str(id).begins_with(ASSEMBLY_PREFIX) or str(id).begins_with(CARGO_PREFIX)) and not expected.has(id):return false
	var history:=_decode_history(raw.worker_history,restored_vehicles,restored_jobs,day)
	if history.is_empty() or not storage.restore_haul_claims(stock,claims):return false
	worker_history=history.rows;_history_by_worker=history.summaries
	vehicles=restored_vehicles;jobs=restored_jobs;vehicle_serial=int(raw.vehicle_serial);job_serial=int(raw.job_serial);last_day=day
	_assembling.clear();_active_jobs.clear()
	for id in vehicles:
		if vehicles[id].status=="assembling":_assembling.append(id)
	for id in jobs:
		if _active_status(str(jobs[id].status)):_active_jobs.append(id)
	return true
