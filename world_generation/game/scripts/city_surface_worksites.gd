extends RefCounted
## One owned loose-source authority, one shared receipt sequence, no simulated
## quarry reserves. The worksite adds voluntary local labor, not a new stock pool.
const Catalog=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const Forage=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const MAX_DAY:=40000000
const MAX_SITES:=128
const MAX_WORKERS:=32
const MAX_WORKERS_PER_SITE:=2
const MAX_UNITS:=2
const MAX_HISTORY:=16384
const REACH:=96.0
const ACTOR_REACH:=160.0
var last_day:=0
var _world=null
var _stock=null
var _build=null
var _loose=null
var _bindings:Dictionary={}
var _history:Array=[]
var _by_worker_day:Dictionary={}
var _by_day:Dictionary={}
var _worker_history:Dictionary={}
func configure(world,stock,construction,loose,completed_day:int=0)->bool:
	if world==null or stock==null or construction==null or loose==null or loose.production!=stock or loose.world!=world or completed_day<0 or completed_day>MAX_DAY:return false
	_world=world;_stock=stock;_build=construction;_loose=loose;last_day=completed_day
	_bindings.clear();_history.clear();_by_worker_day.clear();_by_day.clear();_worker_history.clear();return true
func synchronized(day:int)->bool:return last_day==day
func _fail(reason:String,serial:int=-1)->Dictionary:return {"ok":false,"reason":reason,"serial":serial}
func _whole(v:Variant,lo:int,hi:int)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and float(v)>=lo and float(v)<=hi
func _boundary(day:int)->bool:return _build!=null and _stock!=null and _loose!=null and _build.current_day()==day and not _build.pending_work() and _stock.clock==day*24 and not _stock.is_tick_pending() and _loose.clock==day and _loose._boundary()
func _record(id:String)->Dictionary:
	if _build==null:return {}
	var r:Dictionary=_build.get_instance(id)
	if r.is_empty() or not (Catalog.has(str(r.get("definition_id"))) or Forage.admitted(_build,r)) or r.get("status") not in ["complete","repairing"]:return {}
	return r
func _local(r:Dictionary,lat:float,lon:float)->bool:
	if r.is_empty() or not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI:return false
	var distance:float=_world.distance_m(lat,lon,float(r.lat),float(r.lon))
	return is_finite(distance) and distance<=ACTOR_REACH
func _camp_route(r:Dictionary,day:int)->bool:
	if not _build.camp_center is Array or _build.camp_center.size()!=2:return false
	return Loose.dry_pebble_route(_world,float(_build.camp_center[0]),float(_build.camp_center[1]),r,day)
func _source(id:String)->Dictionary:
	if not (id.begins_with("SITE:") or id.begins_with("SEED:") or id.begins_with("herbs:SEED:") or id.begins_with("crops:SEED:")) or id.length()>120:return {}
	var d:Dictionary=_loose._definition(id,{})
	if d.is_empty():return {}
	if not (d.get("kind") in ["wild_seed","area_forage"] or (d.get("kind") in ["stone","surface_geology"] and int(d.get("interval",-1))==0 and int(d.get("rate",-1))==0)):return {}
	if _world.has_method("valid_location") and not _world.valid_location(float(d.lat),float(d.lon)):return {}
	return d
func _source_route(row:Dictionary,source:Dictionary,day:int)->bool:
	if row.is_empty() or source.is_empty():return false
	return Loose.dry_pebble_route(_world,float(row.lat),float(row.lon),source,day)
func _foreign_binding(source_id:String,station:String)->bool:
	for id in _bindings:
		if id!=station and _bindings[id].source_id==source_id:return true
	return false
func _matches_source(row:Dictionary,source:Dictionary)->bool:
	if row.is_empty() or source.is_empty():return false
	var id:=str(row.definition_id)
	if Forage.has(id):return Forage.supports(id,source,_world)
	return source.get("kind") in ["stone","surface_geology"] and Catalog.supports(id,str(source.get("resource_id","")))
func _source_units(row:Dictionary,source:Dictionary)->int:
	return 4 if Forage.has(str(row.get("definition_id",""))) and source.get("kind")=="wild_seed" else MAX_UNITS
func _source_quote(station:String,row:Dictionary,source:Dictionary,day:int,era:String)->Dictionary:
	if not _matches_source(row,source):return {"ready":false,"reason":"Source material does not fit this worksite"}
	if _foreign_binding(source.id,station):return {"ready":false,"reason":"Source already linked to another local worksite"}
	if not _source_route(row,source,day):return {"ready":false,"reason":"No safe dry route within 96 m"}
	if not _build.vegetation_occupation(float(source.lat),float(source.lon),0.0).is_empty():return {"ready":false,"reason":"Source is covered by construction"}
	if not _camp_route(row,day):return {"ready":false,"reason":"No safe local worker route from camp within 96 m"}
	if Forage.has(str(row.definition_id)) and not Forage.is_surface(str(row.definition_id)):
		return _loose.quote(source.id,float(source.lat),float(source.lon),era,true,true)
	return _loose.quote(source.id,float(row.lat),float(row.lon),era,true)
func _choices(station:String,row:Dictionary,day:int,era:String)->Array:
	var out:Array=[];var seen:Dictionary={}
	if Forage.has(str(row.definition_id)) and not Forage.is_surface(str(row.definition_id)):
		# At most 49 deterministic 32m cells. Paid local camp and worker
		# route still required; no full-map seed search or new source stock.
		var mode:=Forage.mode(str(row.definition_id))
		for z in range(-3,4):
			for x in range(-3,4):
				var point:Array=_world.geodesic(float(row.lat),float(row.lon),x*Forage.SeedSites.CELL_M,z*Forage.SeedSites.CELL_M)
				var seed:=Forage.SeedSites.cell_id(_world,point[0],point[1])
				if seed.is_empty():continue
				var id:=seed if mode=="seed" else mode+":"+seed
				var d:=_source(id)
				if d.is_empty() or seen.has(id) or not _matches_source(row,d):continue
				seen[id]=true
				var distance:float=_world.distance_m(float(row.lat),float(row.lon),float(d.lat),float(d.lon))
				if not is_finite(distance) or distance>REACH:continue
				var q:=_source_quote(station,row,d,day,era)
				var stock:int=int(_loose.sites.get(id,{}).get("remaining",d.capacity))
				out.append({"id":id,"resource_id":d.resource_id,"resource":str(_stock.resource(d.resource_id).get("name",d.resource_id)),"stock":stock,"available":int(q.get("available",0)),"distance_m":distance,"reason":str(q.get("reason","")),"bind_ready":bool(q.get("ready",false))})
		out.sort_custom(func(a,b):return a.distance_m<b.distance_m if a.distance_m!=b.distance_m else a.id<b.id)
		return out
	for z in range(-2,3):
		for x in range(-2,3):
			var point:Array=_world.geodesic(float(row.lat),float(row.lon),x*Loose.CELL_M,z*Loose.CELL_M)
			if _world.has_method("valid_location") and not _world.valid_location(point[0],point[1]):continue
			var ij:=Loose.source_indices(_world,point[0],point[1])
			var d:=Loose.geographic_source(_world,ij[0],ij[1])
			if d.is_empty() or seen.has(d.id) or not _matches_source(row,d):continue
			seen[d.id]=true
			var distance:float=_world.distance_m(float(row.lat),float(row.lon),float(d.lat),float(d.lon))
			if not is_finite(distance) or distance>REACH:continue
			var q:=_source_quote(station,row,d,day,era)
			var stock:int=int(_loose.sites.get(d.id,{}).get("remaining",d.capacity))
			out.append({"id":d.id,"resource_id":d.resource_id,"resource":str(_stock.resource(d.resource_id).get("name",d.resource_id)),"stock":stock,"available":int(q.get("available",0)),"distance_m":distance,"reason":str(q.get("reason","")),"bind_ready":bool(q.get("ready",false))})
	out.sort_custom(func(a,b):return a.distance_m<b.distance_m if a.distance_m!=b.distance_m else a.id<b.id)
	return out
func view(instance:String,lat:float,lon:float,day:int,era:String)->Dictionary:
	var row:=_record(instance)
	if row.is_empty():return {}
	var local:=_local(row,lat,lon);var ready:bool=local and _build.is_operational(instance) and synchronized(day) and _boundary(day)
	var reason:="Move within 160 m." if not local else ("Complete or repair this worksite." if not _build.is_operational(instance) else "Wait for a completed local simulation day.")
	if ready:reason=""
	var binding:Dictionary=_bindings.get(instance,{}).duplicate(true)
	var candidates:=_choices(instance,row,day,era) if ready else []
	var selected:Dictionary={}
	if not binding.is_empty():
		var d:=_source(str(binding.source_id))
		if not d.is_empty():
			var q:=_source_quote(instance,row,d,day,era) if ready else {}
			selected={"id":d.id,"resource_id":d.resource_id,"resource":str(_stock.resource(d.resource_id).get("name",d.resource_id)),"stock":int(_loose.sites.get(d.id,{}).get("remaining",d.capacity)),"available":int(q.get("available",0)),"reason":str(q.get("reason",reason)),"bind_ready":bool(q.get("ready",false))}
	return {"kind":"wilderness_collection" if Forage.has(str(row.definition_id)) and not Forage.is_surface(str(row.definition_id)) else "surface_collection","id":instance,"definition_id":row.definition_id,"ready":ready,"reason":reason,"binding":binding,"selected":selected,"candidates":candidates,"worker_limit":MAX_WORKERS_PER_SITE,"units_per_worker":4 if Forage.mode(str(row.definition_id))=="seed" else MAX_UNITS}
func bind_source(instance:String,source_id:String,lat:float,lon:float,day:int,era:String)->Dictionary:
	var row:=_record(instance)
	if not _local(row,lat,lon) or not _build.is_operational(instance) or not synchronized(day) or not _boundary(day):return _fail("Complete accessible worksite and completed day required")
	if not _bindings.has(instance) and _bindings.size()>=MAX_SITES:return _fail("Worksite binding limit reached")
	var d:=_source(source_id);var q:=_source_quote(instance,row,d,day,era)
	if not q.get("ready",false):return _fail(str(q.get("reason","Invalid source")))
	_bindings[instance]={"source_id":source_id,"bound_day":day}
	return {"ok":true,"binding":_bindings[instance].duplicate(true)}
func clear_source(instance:String,lat:float,lon:float,day:int,era:String="Stone Age")->Dictionary:
	if not _local(_record(instance),lat,lon) or not synchronized(day) or not _boundary(day):return _fail("Accessible worksite and completed day required")
	_bindings.erase(instance);return {"ok":true}
func needs_workers(era:String)->bool:
	if _build==null or _loose==null or _history.size()>=MAX_HISTORY:return false
	var day:int=_build.current_day()
	if day!=last_day+1 or not _boundary(day):return false
	for id in _bindings:
		var row:=_record(id)
		if _build.is_operational(id) and _source_quote(id,row,_source(str(_bindings[id].source_id)),day,era).get("ready",false):return true
	return false
func _history_add(row:Dictionary)->void:
	var i:=_history.size();_history.append(row)
	var worker:String=row.entity_id;var day:int=row.day
	_by_worker_day[worker+":"+str(day)]=i
	if not _by_day.has(day):_by_day[day]=[]
	_by_day[day].append(i)
	var summary:Dictionary=_worker_history.get(worker,{"days":0,"first_day":day,"last_day":day})
	summary.days+=1;summary.last_day=day;_worker_history[worker]=summary
func advance_day(day:int,worker_ids:Array,era:String,serial:int)->Dictionary:
	if day!=last_day+1 or day>MAX_DAY or not _boundary(day) or worker_ids.size()>MAX_WORKERS or serial<0 or serial>Loose.MAX_RECEIPTS:return _fail("Surface collection needs a completed shared day",serial)
	if _loose.receipts.size()!=serial:return _fail("Shared source receipt sequence mismatch",serial)
	var used:Dictionary={}
	for id in worker_ids:
		if not id is String or id.is_empty() or id.length()>120 or used.has(id):return _fail("Invalid or duplicate named workers",serial)
		used[id]=true
	# Confirm sequence before first mutation. Existing manual receipts remain
	# the sole shared allocator; no autonomous credit bypass.
	for n in range(serial+1,mini(Loose.MAX_RECEIPTS,serial+worker_ids.size())+1):
		if _loose.receipts.has("manual:"+str(n)):return _fail("Shared source receipt collision",serial)
	var stations:=_bindings.keys();stations.sort();var worker_index:=0;var credited:=0
	for station in stations:
		if worker_index>=worker_ids.size() or _history.size()>=MAX_HISTORY or serial>=Loose.MAX_RECEIPTS:break
		if not _build.is_operational(station):continue
		var row:=_record(station);var d:=_source(str(_bindings[station].source_id))
		for i in MAX_WORKERS_PER_SITE:
			if worker_index>=worker_ids.size() or _history.size()>=MAX_HISTORY or serial>=Loose.MAX_RECEIPTS:break
			var q:=_source_quote(station,row,d,day,era)
			if not q.get("ready",false):break
			var units:=mini(_source_units(row,d),int(q.available));var requested:="manual:"+str(serial+1)
			if units<=0:break
			var forage:=Forage.has(str(row.definition_id)) and not Forage.is_surface(str(row.definition_id))
			var result:Dictionary=_loose.gather({"api":1,"action":"gather_loose","request_id":requested,"source_id":d.id,"quantity":units},float(d.lat) if forage else float(row.lat),float(d.lon) if forage else float(row.lon),era,true,forage)
			if not result.ok:break
			if result.get("replayed",false):return _fail("Unexpected repeated surface work receipt",serial)
			serial+=1
			var proof_row:={"entity_id":str(worker_ids[worker_index]),"station":station,"source_id":d.id,"resource_id":d.resource_id,"units":units,"day":day,"request_id":requested,"receipt_id":str(result.receipt_id)}
			_history_add(proof_row);worker_index+=1;credited+=units
	last_day=day
	return {"ok":true,"serial":serial,"workers":worker_index,"units":credited,"day":day}
func daily_assignments(day:int)->Array:
	var out:Array=[]
	for i in _by_day.get(day,[]):out.append(_history[i].duplicate(true))
	return out
func proof(worker:String,day:int)->Dictionary:
	var i:int=int(_by_worker_day.get(worker+":"+str(day),-1))
	return _history[i].duplicate(true) if i>=0 else {}
func lifetime_assignments()->Array:return _history.duplicate(true)
func history_summary(worker:String)->Dictionary:return _worker_history.get(worker,{"days":0,"first_day":0,"last_day":0}).duplicate(true)
func snapshot()->Dictionary:return {"schema":1,"last_day":last_day,"bindings":_bindings.duplicate(true),"history":_history.duplicate(true)}
func restore(raw:Variant,completed_day:int,loose_serial:int)->bool:
	if _build==null or _loose==null or completed_day<0 or completed_day>MAX_DAY or _build.current_day()<completed_day or loose_serial<0 or loose_serial>Loose.MAX_RECEIPTS or _loose.receipts.size()!=loose_serial:return false
	if raw==null:
		for r in _build.list_instances(true):
			if Catalog.has(str(r.definition_id)):return false
		last_day=completed_day;_bindings.clear();_history.clear();_by_worker_day.clear();_by_day.clear();_worker_history.clear();return true
	if not raw is Dictionary or raw.size()!=4 or raw.get("schema")!=1 or not _whole(raw.get("last_day"),completed_day,completed_day) or not raw.get("bindings") is Dictionary or raw.bindings.size()>MAX_SITES or not raw.get("history") is Array or raw.history.size()>MAX_HISTORY:return false
	var bindings:Dictionary={};var bound:Dictionary={}
	for id in raw.bindings:
		var b:Variant=raw.bindings[id];var r:=_record(str(id))
		if not id is String or r.is_empty() or not b is Dictionary or b.size()!=2 or not b.get("source_id") is String or bound.has(b.source_id) or not _whole(b.get("bound_day"),int(r.created_day)+1,completed_day):return false
		var d:=_source(b.source_id)
		# Historical binding survives later weather or occupation. There must
		# still be a genuine immutable source identity within local reach.
		if d.is_empty() or not _matches_source(r,d) or _world.distance_m(r.lat,r.lon,d.lat,d.lon)>REACH:return false
		bindings[id]={"source_id":b.source_id,"bound_day":int(b.bound_day)};bound[b.source_id]=true
	var history:Array=[];var seen:Dictionary={};var receipts:Dictionary={};var prior_day:=0;var prior_station:="";var prior_serial:=0;var daily:=0;var site_workers:=0
	for proof_row in raw.history:
		if not proof_row is Dictionary or proof_row.size()!=8 or not proof_row.get("entity_id") is String or proof_row.entity_id.is_empty() or proof_row.entity_id.length()>120 or not proof_row.get("station") is String or not proof_row.get("source_id") is String or not proof_row.get("resource_id") is String or not proof_row.get("request_id") is String or not proof_row.get("receipt_id") is String or not _whole(proof_row.get("day"),1,completed_day) or not _whole(proof_row.get("units"),1,4):return false
		var r:=_record(proof_row.station);var day:=int(proof_row.day);var worker:String=proof_row.entity_id
		var req:String=proof_row.request_id;var parts:=req.split(":")
		if r.is_empty() or day<=int(r.created_day) or parts.size()!=2 or parts[0]!="manual" or not parts[1].is_valid_int():return false
		var serial:=int(parts[1])
		if req!="manual:"+str(serial) or serial<=prior_serial or serial>loose_serial or receipts.has(req) or seen.has(worker+":"+str(day)) or day<prior_day:return false
		if day!=prior_day:daily=0;site_workers=0;prior_station=""
		if proof_row.station!=prior_station:
			if str(proof_row.station)<=prior_station:return false
			site_workers=0
		daily+=1;site_workers+=1
		if daily>MAX_WORKERS or site_workers>MAX_WORKERS_PER_SITE:return false
		var d:=_source(proof_row.source_id)
		if d.is_empty() or d.resource_id!=proof_row.resource_id or not _matches_source(r,d) or int(proof_row.units)>_source_units(r,d) or not _source_route(r,d,day) or not _camp_route(r,day):return false
		var rec:Dictionary=_loose.receipts.get(req,{})
		if rec.get("request_id")!=req or rec.get("receipt_id")!=proof_row.receipt_id or rec.get("source_id")!=proof_row.source_id or rec.get("resource_id")!=proof_row.resource_id or int(rec.get("units",-1))!=int(proof_row.units) or int(rec.get("day",-1))!=day or int(rec.get("production_hour",-1))!=day*24:return false
		var stage:int=1
		if Forage.has(str(r.definition_id)):stage=_build.definition(str(r.definition_id)).stages.size()-1
		var built:Dictionary=_stock.reservation("build:"+proof_row.station+":stage:"+str(stage))
		if built.get("status")!="consumed" or int(built.get("hour",-1))<0 or int(built.hour)>day*24:return false
		var copy:Dictionary=proof_row.duplicate(true);copy.day=day;copy.units=int(copy.units);history.append(copy)
		seen[worker+":"+str(day)]=true;receipts[req]=true;prior_day=day;prior_station=proof_row.station;prior_serial=serial
	# No authoritative mutation before the entire linked history validates.
	_bindings=bindings;_history.clear();_by_worker_day.clear();_by_day.clear();_worker_history.clear();last_day=completed_day
	for row in history:_history_add(row)
	return true


func validate_forage_research(purchased:Dictionary)->bool:
	var ids:Dictionary={}
	for id in _bindings:ids[id]=true
	for row in _history:ids[row.station]=true
	for id in ids:
		var r:=_record(str(id));var type:=str(r.get("definition_id",""))
		if not Forage.has(type):continue
		if not Forage.admitted(_build,r):return false
		var gate:=Forage.gate(type)
		if _build.research_family(type)!=gate or not gate.is_empty() and (not purchased.has(gate) or int(purchased[gate])>int(r.created_day)):return false
	return true
