extends RefCounted
## Derived cache index over the SINGLE production reservation ledger.
## No independent stock counters serialized. Receipt release returns exact
## owned units, never grants a new external receipt. Each deposit is a lot.
const TYPE_ID:="BLD-000021"
const PREFIX:="cache:"
const CAPACITY:=25
const REACH_M:=160.0
const MAX_LOT:=10
const MAX_SERIAL:=100000
const MAX_CHOICES:=30
const EXPLICIT_COMPACT=["oak_branch","willow_branch","willow_twig","river_pebble","common_reed_fiber","common_reed_culm","oak_leaf","flint","river_flint_nodule","dry_firewood","camp_dried_wild_forage","reed_cordage"]
var serial:=0
var active:Dictionary={}
func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _whole(v:Variant,minimum:int,maximum:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floorf(float(v))==float(v) and v>=minimum and v<=maximum
func _eligible(stock,id:String)->bool:
	var resource:Dictionary=stock.resource(id)
	return resource.get("era")=="Stone Age" and (resource.get("category")=="Nuts and seeds" or id in EXPLICIT_COMPACT)
func _key(id:String,n:int)->String:return PREFIX+id+":"+str(n)
func _units(rows:Dictionary)->int:
	var total:=0
	for lot in rows.values():total+=int(lot.units)
	return total
func summary(id:String)->Dictionary:
	var rows:Dictionary=active.get(id,{})
	return {"used":_units(rows),"capacity":CAPACITY,"lots":rows.size()}
func _reach(world,record:Dictionary,lat:float,lon:float)->float:
	if not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI:return INF
	return float(world.distance_m(lat,lon,float(record.lat),float(record.lon)))
func view(world,stock,record:Dictionary,operational:bool,boundary:bool,lat:float,lon:float)->Dictionary:
	if record.get("definition_id")!=TYPE_ID or record.get("status")=="cancelled":return {}
	var rows:Dictionary=active.get(record.id,{})
	var used:=_units(rows)
	var distance:=_reach(world,record,lat,lon)
	var reason:="Move within 160 m of this cache." if distance>REACH_M else ""
	if not operational:reason="Complete or repair this cache before accessing it."
	elif not boundary:reason="Wait for the current workshop day to finish."
	var lots:Array[Dictionary]=[]
	var ids:=rows.keys();ids.sort()
	for id in ids:
		var lot:Dictionary=rows[id]
		lots.append({"id":id,"resource":lot.resource,"units":lot.units,"name":stock.resource(lot.resource).get("name",lot.resource),"can_retrieve":reason.is_empty() and stock.available(lot.resource)<=stock.MAX_STOCK-int(lot.units)})
	var choices:Array[Dictionary]=[]
	if reason.is_empty() and used<CAPACITY and serial<MAX_SERIAL:
		# Bounded current compact resource types; no historical receipt scan.
		var owned:Dictionary=stock.inventory_snapshot()
		var keys:=owned.keys();keys.sort()
		for id in keys:
			if not _eligible(stock,str(id)):continue
			choices.append({"id":id,"name":stock.resource(id).get("name",id),"available":int(owned[id]),"max_units":mini(MAX_LOT,mini(CAPACITY-used,int(owned[id])))})
			if choices.size()>=MAX_CHOICES:break
	return {"kind":"basket_cache","id":record.id,"used":used,"capacity":CAPACITY,"distance_m":distance,"ready":reason.is_empty(),"reason":reason,"next_serial":serial+1,"choices":choices,"lots":lots}
func transfer(world,stock,record:Dictionary,operational:bool,boundary:bool,raw:Dictionary,lat:float,lon:float)->Dictionary:
	if record.get("definition_id")!=TYPE_ID or not operational or not boundary or _reach(world,record,lat,lon)>REACH_M:return _fail("Complete, operational local cache and settled calendar required.")
	var id:String=record.id
	var rows:Dictionary=active.get(id,{})
	if raw.get("action")=="cache_deposit":
		if not raw.get("resource_id") is String or not _eligible(stock,raw.resource_id) or not _whole(raw.get("units"),1,MAX_LOT) or not _whole(raw.get("serial"),1,MAX_SERIAL) or int(raw.serial)!=serial+1:return _fail("Invalid, stale or unsupported deposit; refresh the cache.")
		var units:=int(raw.units)
		if used_free(rows)<units:return _fail("Cache capacity exceeded.")
		var key:=_key(id,serial+1)
		var req:Dictionary={raw.resource_id:units}
		if not stock.reserve_inputs(req,key):return _fail(stock.last_error)
		# Exactly one ledger mutation; only derived projection changes afterward.
		rows[key]={"resource":raw.resource_id,"units":units}
		active[id]=rows;serial+=1
		return {"ok":true,"reason":"Stored %d units locally."%units,"units":units,"receipt":key}
	if raw.get("action")=="cache_retrieve":
		if not raw.get("lot_id") is String or not rows.has(raw.lot_id):return _fail("Storage lot is absent or already retrieved.")
		var lot:Dictionary=rows[raw.lot_id]
		# Release exact original lot. No partial transfer, no second receipt.
		if not stock.release_reservation(raw.lot_id):return _fail(stock.last_error)
		rows.erase(raw.lot_id)
		if rows.is_empty():active.erase(id)
		else:active[id]=rows
		return {"ok":true,"reason":"Retrieved %d units into available stock."%int(lot.units),"units":lot.units}
	return _fail("Unknown storage action.")
func used_free(rows:Dictionary)->int:return CAPACITY-_units(rows)
func restore(stock,records:Dictionary,day:int,offset:int)->bool:
	# Restore only from validated production receipts. Reject orphan, malformed,
	# consumed, duplicate serial, unknown type, impossible time and overfull lots.
	var candidate:Dictionary={};var sequence:Dictionary={}
	var ids:Array=stock.validation_reservation_ids() if stock.has_method("validation_reservation_ids") else []
	for key in ids:
		if not str(key).begins_with(PREFIX):continue
		var parts:=str(key).split(":")
		if parts.size()!=3 or not parts[2].is_valid_int():return false
		var n:=int(parts[2]);var id:String=parts[1]
		if n<1 or n>MAX_SERIAL or _key(id,n)!=key or sequence.has(n) or not records.has(id):return false
		var record:Dictionary=records[id]
		if record.definition_id!=TYPE_ID or record.status not in ["complete","repairing"]:return false
		var receipt:Dictionary=stock.reservation(key)
		if receipt.get("status") not in ["reserved","released"] or receipt.requirements.size()!=1:return false
		var resource:String=receipt.requirements.keys()[0]
		var units=receipt.requirements[resource]
		if not _eligible(stock,resource) or not _whole(units,1,MAX_LOT):return false
		var hour:=int(receipt.hour)-offset
		var final_stage:Dictionary=stock.reservation("build:"+id+":stage:"+str(int(record.stage_index)-1))
		if final_stage.get("status")!="consumed" or int(receipt.hour)<int(final_stage.hour):return false
		if hour%24!=0 or hour/24<int(record.created_day)+1 or hour/24>day:return false
		sequence[n]=hour
		if receipt.status=="reserved":
			var rows:Dictionary=candidate.get(id,{})
			rows[key]={"resource":resource,"units":int(units)}
			if _units(rows)>CAPACITY:return false
			candidate[id]=rows
	var previous:=-1
	for n in range(1,sequence.size()+1):
		if not sequence.has(n) or int(sequence[n])<previous:return false
		previous=int(sequence[n])
	active=candidate;serial=sequence.size()
	return true
