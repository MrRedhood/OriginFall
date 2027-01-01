extends RefCounted
## Abstract, deterministic nonfatal occupational injuries from genuinely
## completed named surface-extraction receipts only. No invented underground
## mine, diagnosis, mortality, injury procedure, stock, or second labor ledger.
const MAX_DURATION:=5
const MAX_SHIFTS:=32
static func _whole(v:Variant,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi
static func injury(proof:Dictionary,world,owner,cache:Variant=null)->Dictionary:
	if proof.size()!=8:return {}
	for key in ["entity_id","station","source_id","resource_id","request_id","receipt_id"]:
		if not proof.get(key) is String or str(proof[key]).is_empty():return {}
	if not _whole(proof.get("day"),1,40000000) or not _whole(proof.get("units"),1,4):return {}
	var sample_key:=str(proof.station)+":"+str(int(proof.day))
	var weather:Dictionary={}
	if cache is Dictionary and cache.has(sample_key):weather=cache[sample_key]
	else:
		var station:Dictionary=owner.get_instance(proof.station)
		if station.is_empty() or int(station.created_day)>=int(proof.day):return {}
		weather=world.sample(float(station.lat),float(station.lon),180+int(proof.day)).get("climate",{})
		if cache is Dictionary:cache[sample_key]=weather
	var rate:=20 if proof.resource_id in ["obsidian","flint","chert"] else 8 if proof.resource_id in ["alluvial_clay","river_sand","river_gravel"] else 12
	if weather.get("freeze",false)==true:rate+=8
	var rain:Variant=weather.get("precipitation_mm_day",0.0)
	if (rain is float or rain is int) and is_finite(float(rain)) and float(rain)>6.0:rate+=6
	var key:="%s:%s:%s:%s:%s:surface-injury"%[str(world.world_seed),proof.entity_id,str(int(proof.day)),proof.station,proof.resource_id]
	var hash:String=key.sha256_text()
	if hash.left(8).hex_to_int()%1000>=rate:return {}
	var result:=proof.duplicate(true);result.day=int(proof.day);result.units=int(proof.units)
	result["until"]=int(proof.day)+2+hash.substr(8,8).hex_to_int()%4
	result["severity"]=1+hash.substr(16,8).hex_to_int()%3
	return result
static func checked(raw:Variant,id:String,day:int,world,owner,production:Dictionary)->Dictionary:
	if not raw is Dictionary or raw.size()!=10 or raw.get("entity_id")!=id or not _whole(raw.get("day"),maxi(1,day-MAX_DURATION+1),day) or not _whole(raw.get("until"),day+1,mini(day+MAX_DURATION,40000005)) or not _whole(raw.get("severity"),1,3):return {}
	var proof:Dictionary=raw.duplicate(true);proof.erase("until");proof.erase("severity")
	var result:=injury(proof,world,owner)
	if result.is_empty() or int(result.until)!=int(raw.until) or int(result.severity)!=int(raw.severity):return {}
	if not production.get("external") is Dictionary:return {}
	var receipt:Variant=production.external.get(result.receipt_id,{})
	if not receipt is Dictionary or receipt.get("resource")!=result.resource_id or not _whole(receipt.get("quantity"),result.units,result.units) or not _whole(receipt.get("hour"),result.day*24,result.day*24):return {}
	return result
static func next(active:Dictionary,day:int,shifts:Array,world,owner)->Dictionary:
	var rows:Dictionary={}
	for id in active:
		if int(active[id].until)>day:rows[id]=active[id]
	var onset:Array=[];var sample_cache:Dictionary={}
	if shifts.size()>MAX_SHIFTS:return {"active":rows,"onset":onset}
	for proof in shifts:
		if not proof is Dictionary or int(proof.get("day",-1))!=day:continue
		var id:String=str(proof.get("entity_id",""))
		if rows.has(id):continue
		var row:=injury(proof,world,owner,sample_cache)
		if not row.is_empty():rows[id]=row;onset.append(id)
	onset.sort()
	return {"active":rows,"onset":onset}
