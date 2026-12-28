class_name OriginFallWildlifeShedStock
extends RefCounted
## Finite passive noninvasive game material from existing wild birds.
## No hunting, animal damage, feeding or biological kilogram claim.
const SCHEMA:=1
const RESOURCE:="wild_bird_feather"
const MODELS:=["FAU-000058","FAU-000059","FAU-000060","FAU-000061","FAU-000063","FAU-000066"]
const FIRST_DAY:=3
const YEAR_DAYS:=365
const WINDOW_DAYS:=14
const REACH_M:=30.0
const MAX_ACTIVE:=128
const MAX_CLAIMS:=50000
const MAX_COUNT:=9007199254740991
var active:Dictionary={}
var claims:Dictionary={}
var totals:Dictionary={"emitted":0,"expired":0,"claimed":0}

func _bird(ecology,a:Dictionary)->bool:
	return not a.is_empty() and a.get("species_id") in MODELS and ecology.profiles.get(a.species_id,{}).get("management")=="wild" and a.get("owner")=="" and (str(a.get("id","")).begins_with("W:") or str(a.get("id","")).begins_with("B:")) and int(a.get("represented_count",0))==1

func _season(ecology,lat:float,lon:float,day:int)->bool:
	var f:Dictionary=ecology.world.sample(lat,lon,180+day)
	var c:Dictionary=f.get("climate",{})
	# Provisional game window: mild local summer/autumn/wet season;
	# not a species-specific biological moulting prediction.
	return f.water=="none" and not bool(f.get("fictional_terrain",false)) and c.get("season_slot",-1) in [1,2,4] and float(c.get("temperature_c",-100.0))>=5 and not bool(c.get("freeze",true)) and not bool(c.get("storm",true))

func _source_id(actor_id:String,day:int)->String:
	return "SHED:"+actor_id+":"+str(day/YEAR_DAYS)

func emit_after_lifecycle(ecology,a:Dictionary,day:int,previous_day:int)->void:
	# Only actual newly elapsed authoritative lifecycle days; never a
	# spawn/focus callback, source query, or player collection request.
	if ecology.test_mode or day<=previous_day or day<FIRST_DAY or not _bird(ecology,a) or not a.alive or a.life_stage not in ["adult","elder"] or active.size()>=MAX_ACTIVE or totals.emitted>=MAX_COUNT:return
	if a.has("shed_feather_last_day") and int(a.shed_feather_last_day)/YEAR_DAYS>=day/YEAR_DAYS:return
	if not _season(ecology,a.lat,a.lon,day) or not _route(ecology,a.lat,a.lon,a.lat,a.lon,day):return
	var id:=_source_id(a.id,day)
	if active.has(id):return
	active[id]={"source_id":id,"actor_id":a.id,"model_id":a.species_id,"day":day,"lat":ecology._float_hex(a.lat),"lon":ecology._float_hex(a.lon)}
	a.shed_feather_last_day=day;a.shed_feather_count=int(a.get("shed_feather_count",0))+1
	totals.emitted+=1

func expire(day:int)->void:
	# Invoked only when game-day advancement has completely committed.
	for id in active.keys():
		if day>=int(active[id].day)+WINDOW_DAYS:
			active.erase(id);totals.expired+=1

func _finite_point(lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI

func _route(ecology,lat:float,lon:float,slat:float,slon:float,day:int)->bool:
	if not _finite_point(lat,lon) or not _finite_point(slat,slon):return false
	var distance:float=ecology.world.distance_m(lat,lon,slat,slon)
	if distance>REACH_M:return false
	var b:float=ecology._bearing({"lat":lat,"lon":lon},slat,slon)
	for i in range(1 if distance<.001 else 5):
		var d:=distance*float(i)/4
		var point:Array=[lat,lon] if i==0 or distance<.001 else (ecology.world.geodesic(lat,lon,d*sin(b),d*cos(b)) if i<4 else [slat,slon])
		var sample:Dictionary=ecology.world.sample(point[0],point[1],180+day)
		if sample.water!="none" or float(ecology.world.assess_site(point[0],point[1],2.0,180+day).slope_degrees)>30:return false
	return true

func _boundary(ecology,stock)->bool:
	return not ecology.test_mode and ecology.pending.is_empty() and ecology.fast_day==0 and ecology.plant_weather_ids.is_empty() and (ecology.plants==null or not ecology.plants.pending) and stock!=null and not stock.is_tick_pending() and int(stock.clock)==int(ecology.tick)/ecology.DAY_TICKS*24

func quote(ecology,id:String,lat:float,lon:float,stock,era:String,permitted:bool=false)->Dictionary:
	if not permitted or not _boundary(ecology,stock) or not _finite_point(lat,lon) or not active.has(id):return {"ready":false,"reason":"No local existing shed feather stock at completed boundary"}
	var row:Dictionary=active[id];var day:int=int(ecology.tick)/ecology.DAY_TICKS
	var slat:float=ecology._float_from_hex(row.lat);var slon:float=ecology._float_from_hex(row.lon)
	if int(row.day)>day or day>=int(row.day)+WINDOW_DAYS:return {"ready":false,"reason":"Shed feather no longer accessible"}
	if not _route(ecology,lat,lon,slat,slon,day):return {"ready":false,"reason":"Shed feather needs dry accessible ground within 30 m"}
	var meta:Dictionary=stock.resource(RESOURCE)
	if meta.is_empty() or not stock.catalog.era_allows(era,meta.era) or stock.available(RESOURCE)>=stock.MAX_STOCK or claims.size()>=MAX_CLAIMS:return {"ready":false,"reason":"Stock destination or receipt capacity unavailable"}
	var name:String=ecology.profiles[row.model_id].name
	return {"ready":true,"id":id,"pool_id":id,"resource_id":RESOURCE,"resource_name":meta.name,"available":1,"stock":1,"capacity":1,"interval":0,"kind":"shed_feather","distance_m":ecology.world.distance_m(lat,lon,slat,slon),"lat":slat,"lon":slon,"evidence":"Naturally shed on game day %d by %s; collection does not touch the animal. One finite game unit expires after %d game days."%[int(row.day),name,WINDOW_DAYS]}

func discover(ecology,lat:float,lon:float,stock,era:String,permitted:bool=false)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if not permitted or not _boundary(ecology,stock) or not _finite_point(lat,lon):return result
	for id in active:
		var row:Dictionary=active[id]
		var slat:float=ecology._float_from_hex(row.lat);var slon:float=ecology._float_from_hex(row.lon)
		if ecology.world.distance_m(lat,lon,slat,slon)>REACH_M:continue
		var q:=quote(ecology,id,lat,lon,stock,era,true)
		if q.ready:result.append(q)
	result.sort_custom(func(a,b):return a.distance_m<b.distance_m if a.distance_m!=b.distance_m else a.id<b.id)
	return result

func collect(ecology,id:String,lat:float,lon:float,stock,era:String,permitted:bool=false)->Dictionary:
	var q:=quote(ecology,id,lat,lon,stock,era,permitted)
	if not q.ready:return {"ok":false,"error":q.reason}
	var receipt:="feather:%s:%d"%[ecology.world.world_seed,claims.size()+1]
	if not stock.can_credit_external(RESOURCE,1,receipt) or not stock.credit_external(RESOURCE,1,receipt):return {"ok":false,"error":"Destination stock receipt unavailable"}
	var row:Dictionary=active[id].duplicate(true)
	row.merge({"receipt_id":receipt,"resource_id":RESOURCE,"units":1,"collected_day":int(ecology.tick)/ecology.DAY_TICKS,"production_hour":int(stock.clock),"collector_lat":ecology._float_hex(lat),"collector_lon":ecology._float_hex(lon)})
	claims[receipt]=row;active.erase(id);totals.claimed+=1
	var out:=row.duplicate(true);out.ok=true;return out

func snapshot()->Dictionary:
	return {} if totals.emitted==0 else {"schema":SCHEMA,"active":active.duplicate(true),"claims":claims.duplicate(true),"totals":totals.duplicate(true)}

func _whole(x:Variant,lo:int,hi:int)->bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(x)) and int(x)==x and x>=lo and x<=hi

func _actor_marker(ecology,a:Dictionary,max_day:int)->bool:
	if not a.has("shed_feather_count") and not a.has("shed_feather_last_day"):return true
	if not _bird(ecology,a) or not _whole(a.get("shed_feather_last_day"),FIRST_DAY,max_day):return false
	var start:=maxi(FIRST_DAY,int(a.get("birth_day",0))+int(a.get("lifecycle",{}).get("maturity_days",0)))
	return int(a.shed_feather_last_day)>=start and _whole(a.get("shed_feather_count"),1,int(a.shed_feather_last_day)/YEAR_DAYS-start/YEAR_DAYS+1)

func _valid_site(ecology,r:Variant,actors:Dictionary,max_day:int)->bool:
	if not r is Dictionary or not r.get("source_id") is String or not r.get("actor_id") is String or not r.get("model_id") is String or not _whole(r.get("day"),FIRST_DAY,max_day):return false
	var a:Dictionary=actors.get(r.actor_id,{})
	if a.is_empty() or not _bird(ecology,a) or r.model_id!=a.species_id or not a.has("shed_feather_last_day") or int(r.day)>int(a.shed_feather_last_day) or int(r.day)<int(a.get("birth_day",0))+int(a.get("lifecycle",{}).get("maturity_days",0)) or r.source_id!=_source_id(r.actor_id,int(r.day)):return false
	if int(r.day)/YEAR_DAYS==int(a.shed_feather_last_day)/YEAR_DAYS and int(r.day)!=int(a.shed_feather_last_day):return false
	var lat:Variant=ecology._float_from_hex(r.get("lat"));var lon:Variant=ecology._float_from_hex(r.get("lon"))
	return lat!=null and lon!=null and _finite_point(lat,lon) and _season(ecology,lat,lon,int(r.day)) and _route(ecology,lat,lon,lat,lon,int(r.day))

func restore(raw:Dictionary,ecology,live:Dictionary,archived:Dictionary,completed_day:int,max_day:int)->bool:
	var actors:Dictionary={};var sum:=0
	for table in [live,archived]:
		for id in table:
			var a:Dictionary=table[id]
			if not _actor_marker(ecology,a,max_day):return false
			if a.has("shed_feather_count"):
				var count:int=int(a.shed_feather_count)
				if sum>MAX_COUNT-count:return false
				sum+=count;actors[id]=a
	if raw.is_empty():
		if sum!=0:return false
		active.clear();claims.clear();totals={"emitted":0,"expired":0,"claimed":0};return true
	if ecology.test_mode or raw.size()!=4 or raw.get("schema")!=SCHEMA or not raw.get("active") is Dictionary or raw.active.size()>MAX_ACTIVE or not raw.get("claims") is Dictionary or raw.claims.size()>MAX_CLAIMS or not raw.get("totals") is Dictionary or raw.totals.size()!=3:return false
	if not _whole(raw.totals.get("emitted"),1,MAX_COUNT) or not _whole(raw.totals.get("expired"),0,MAX_COUNT) or not _whole(raw.totals.get("claimed"),0,MAX_CLAIMS) or int(raw.totals.emitted)!=sum or int(raw.totals.claimed)!=raw.claims.size() or int(raw.totals.emitted)-int(raw.totals.claimed)-raw.active.size()!=int(raw.totals.expired):return false
	var seen:Dictionary={};var by_actor:Dictionary={};var last_day:=-1
	for id in raw.active:
		var r:Variant=raw.active[id]
		if not r is Dictionary or r.size()!=6 or not _valid_site(ecology,r,actors,max_day) or r.source_id!=id or int(r.day)+WINDOW_DAYS<=completed_day:return false
		seen[id]=true;by_actor[r.actor_id]=int(by_actor.get(r.actor_id,0))+1
	for i in range(1,raw.claims.size()+1):
		var receipt:="feather:%s:%d"%[ecology.world.world_seed,i];var r:Variant=raw.claims.get(receipt)
		if not r is Dictionary or r.size()!=13 or not _valid_site(ecology,r,actors,max_day) or seen.has(r.source_id) or r.get("receipt_id")!=receipt or r.get("resource_id")!=RESOURCE or r.get("units")!=1 or not _whole(r.get("collected_day"),int(r.day),completed_day) or int(r.collected_day)>=int(r.day)+WINDOW_DAYS or int(r.collected_day)<last_day or not _whole(r.get("production_hour"),0,completed_day*24) or int(r.production_hour)!=int(r.collected_day)*24:return false
		var lat:Variant=ecology._float_from_hex(r.get("collector_lat"));var lon:Variant=ecology._float_from_hex(r.get("collector_lon"))
		if lat==null or lon==null or not _route(ecology,lat,lon,ecology._float_from_hex(r.lat),ecology._float_from_hex(r.lon),int(r.collected_day)):return false
		seen[r.source_id]=true;last_day=int(r.collected_day);by_actor[r.actor_id]=int(by_actor.get(r.actor_id,0))+1
	for id in actors:
		var a:Dictionary=actors[id]
		if int(by_actor.get(id,0))>int(a.shed_feather_count):return false
		if int(a.shed_feather_last_day)+WINDOW_DAYS>completed_day and not seen.has(_source_id(id,int(a.shed_feather_last_day))):return false
	active=raw.active.duplicate(true);claims=raw.claims.duplicate(true)
	for r in active.values():r.day=int(r.day)
	for r in claims.values():
		for field in ["day","collected_day","production_hour","units"]:r[field]=int(r[field])
	for field in totals:totals[field]=int(raw.totals[field])
	return true
