class_name OriginFallWildlifeObservations
extends RefCounted
## Independent player's explicit local observation history. No resource,
## ecology, knowledge, ownership, spawning or technology authority.
const SCHEMA:=1
const MAX_SPECIES:=156
const REACH_M:=450.0
const VISIBLE_LIMIT:=24
const DAY_TICKS:=21600
var records:Dictionary={}

func _eligible(ecology,a:Dictionary)->bool:
	return not ecology.test_mode and not a.is_empty() and a.get("alive",false) and a.get("owner") == "" and (str(a.get("id","")).begins_with("W:") or str(a.get("id","")).begins_with("B:")) and ecology.profiles.get(a.get("species_id"),{}).get("management")=="wild"

func _finite_point(lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI

func record(ecology,id:String,lat:float,lon:float)->Dictionary:
	if ecology==null or not ecology.pending.is_empty() or ecology.fast_day!=0 or (ecology.plants!=null and ecology.plants.pending) or not _finite_point(lat,lon):return {"ok":false,"error":"Wait for the completed local wildlife observation window"}
	var a:Dictionary=ecology.entities.get(id,{})
	if not _eligible(ecology,a):return {"ok":false,"error":"Only existing living wild animals can be recorded"}
	if ecology.world.distance_m(lat,lon,a.lat,a.lon)>REACH_M:return {"ok":false,"error":"Animal is outside the local observation area"}
	var visible:bool=ecology.visible_snapshots(lat,lon,REACH_M,VISIBLE_LIMIT,true).any(func(row):return row.id==id)
	if not visible:return {"ok":false,"error":"Animal is no longer in the current bounded wildlife view"}
	var key:String=a.species_key;var day:int=ecology.tick/DAY_TICKS
	if records.has(key) and int(records[key].last.tick)/DAY_TICKS>=day:return {"ok":false,"error":"This species was already recorded today"}
	if not records.has(key) and records.size()>=MAX_SPECIES:return {"ok":false,"error":"Observation catalog capacity reached"}
	var terrain:Dictionary=ecology.world.sample(a.lat,a.lon,180+day)
	var sight:={"landform":str(terrain.get("landform","terrain")),"water":str(terrain.get("water","none")),"actor_id":id,"model_id":a.species_id,"tick":int(ecology.tick),"lat":ecology._float_hex(a.lat),"lon":ecology._float_hex(a.lon),"focus_lat":ecology._float_hex(lat),"focus_lon":ecology._float_hex(lon)}
	if records.has(key):records[key].last=sight
	else:records[key]={"first":sight.duplicate(true),"last":sight}
	return {"ok":true,"species_key":key,"observed_day":day}

func profile_details(_ecology,key:String)->Dictionary:
	if not records.has(key):return {"Wildlife journal":"Not recorded locally yet"}
	var row:Dictionary=records[key]
	var first_day:int=int(row.first.tick)/DAY_TICKS;var recent_day:int=int(row.last.tick)/DAY_TICKS
	return {"Wildlife journal":"Recorded by this player","First sighting (game day)":first_day,"Latest sighting (game day)":recent_day,"Last observed terrain":row.last.landform,"Last observed water":row.last.water}

func list_reference(ecology)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for key in records:
		var row:Dictionary=records[key]
		var model:String=row.last.model_id
		var label:String=ecology.profiles.get(model,{}).get("name",key)
		result.append({"id":key,"name":label,"asset":model,"search":(label+" "+key+" "+model).to_lower(),"observed":profile_details(ecology,key)})
	result.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)
	return result

func snapshot()->Dictionary:
	return {} if records.is_empty() else {"schema":SCHEMA,"records":records.duplicate(true)}

func _valid_tick(value:Variant,max_tick:int)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and value>=0 and value<=max_tick and int(value)==value

func _valid_sighting(ecology,key:String,sight:Variant)->bool:
	if not sight is Dictionary or sight.size()!=9 or not sight.get("actor_id") is String or not sight.get("model_id") is String or not _valid_tick(sight.get("tick"),int(ecology.tick)):return false
	var a:Dictionary=ecology.entity_record(sight.actor_id)
	if a.is_empty() or a.get("owner")!="" or a.get("species_key")!=key or not (sight.actor_id.begins_with("W:") or sight.actor_id.begins_with("B:")) or ecology.profiles.get(sight.model_id,{}).get("species_key")!=key or ecology.profiles.get(sight.model_id,{}).get("management")!="wild":return false
	if int(sight.tick)/DAY_TICKS<int(a.get("birth_day",0)):return false
	var lat:Variant=ecology._float_from_hex(sight.get("lat"));var lon:Variant=ecology._float_from_hex(sight.get("lon"))
	var flat:Variant=ecology._float_from_hex(sight.get("focus_lat"));var flon:Variant=ecology._float_from_hex(sight.get("focus_lon"))
	# Historical movement is not reconstructed. An identity must still exist
	# (resident or archive), and its recorded local witness must be valid.
	if lat==null or lon==null or flat==null or flon==null or not _finite_point(lat,lon) or not _finite_point(flat,flon):return false
	if ecology.world.distance_m(lat,lon,flat,flon)>REACH_M:return false
	var terrain:Dictionary=ecology.world.sample(lat,lon,180+int(sight.tick)/DAY_TICKS)
	return sight.get("landform")==str(terrain.get("landform","terrain")) and sight.get("water")==str(terrain.get("water","none"))

func restore(data:Dictionary,ecology)->bool:
	if data.is_empty():records.clear();return true
	if data.size()!=2 or data.get("schema")!=SCHEMA or not data.get("records") is Dictionary or data.records.is_empty() or data.records.size()>MAX_SPECIES or ecology.test_mode:return false
	var next:Dictionary={}
	for key in data.records:
		var row:Variant=data.records[key]
		if not key is String or not row is Dictionary or row.size()!=2 or not _valid_sighting(ecology,key,row.get("first")) or not _valid_sighting(ecology,key,row.get("last")) or int(row.first.tick)>int(row.last.tick):return false
		if int(row.first.tick)/DAY_TICKS==int(row.last.tick)/DAY_TICKS and row.first!=row.last:return false
		next[key]=row.duplicate(true);next[key].first.tick=int(row.first.tick);next[key].last.tick=int(row.last.tick)
	records=next
	return true
