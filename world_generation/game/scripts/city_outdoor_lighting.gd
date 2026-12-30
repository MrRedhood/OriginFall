extends RefCounted
## The only authority over installed outdoor lamps' requested state and daily
## fuel ownership. Presentation may select a lit mesh after dark only when
## state().lit is true. No separate stock, heat, safety, light-grid or wage
## consequences. A paid unit supports one simulated night; no double debit.
const Catalog=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const PREFIX:="outdoor-light:"
const MAX_NIGHTLY:=128
const MAX_RECEIPTS:=16384
const MAX_LIGHTS:=1024
const MAX_DAY:=40000000
var last_day:=0
var _build=null
var _stock=null
var _disabled:Dictionary={}
var _receipts:Array[String]=[]
var _funded:Dictionary={}
func configure(construction,production,completed_day:int=0)->bool:
	if construction==null or production==null or completed_day<0 or completed_day>MAX_DAY:return false
	_build=construction;_stock=production;last_day=completed_day
	_disabled.clear();_receipts.clear();_funded.clear();return true
func synchronized(day:int)->bool:return last_day==day
func _error(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _record(id:String)->Dictionary:
	if _build==null:return {}
	var r:Dictionary=_build.get_instance(id)
	if r.is_empty() or not Catalog.has(str(r.get("definition_id"))) or r.get("status") not in ["complete","repairing"]:return {}
	return r
func _ready()->bool:
	return _build!=null and _stock!=null and not _build.pending_work() and not _stock.is_tick_pending() and _build.current_day()==last_day and _stock.clock==last_day*24
func set_enabled(instance_id:String,enabled:bool)->Dictionary:
	if not _ready():return _error("Lighting requires a completed shared simulation day")
	if _record(instance_id).is_empty():return _error("Unknown or unfinished outdoor lamp")
	if enabled:_disabled.erase(instance_id)
	else:
		if not _disabled.has(instance_id) and _disabled.size()>=MAX_LIGHTS:return _error("Lamp state limit reached")
		_disabled[instance_id]=true
	return {"ok":true,"state":state(instance_id)}
func state(instance_id:String)->Dictionary:
	var r:=_record(instance_id)
	if r.is_empty():return {}
	var enabled:=not _disabled.has(instance_id);var operational:bool=_build.is_operational(instance_id)
	var paid:=_funded.has(instance_id)
	return {"instance_id":instance_id,"definition_id":r.definition_id,"enabled":enabled,"funded":paid,"lit":enabled and paid and operational,"operational":operational,"fuel":Catalog.fuel(r.definition_id),"day":last_day,"receipt_id":_funded.get(instance_id,"")}
func _receipt(id:String,day:int)->String:return PREFIX+id+":"+str(day)
func advance_day(day:int)->Dictionary:
	if _build==null or _stock==null or day!=last_day+1 or day>MAX_DAY or _build.current_day()!=day or _build.pending_work() or _stock.is_tick_pending() or _stock.clock!=day*24:return _error("Lighting day must follow completed construction/production")
	var ids:Array[String]=[]
	for r in _build.list_instances():
		if Catalog.has(str(r.definition_id)) and _build.is_operational(str(r.id)) and not _disabled.has(str(r.id)):ids.append(str(r.id))
	ids.sort()
	# A forged or previously executed same-day payment is a hard conflict;
	# check before the first stock debit so a failing request is atomic.
	for id in ids:
		if not _stock.reservation(_receipt(id,day)).is_empty():return _error("Outdoor lamp fuel receipt already exists")
	_funded.clear()
	var count:=0;var shortages:=0;var capacity:=0
	for id in ids:
		if count>=MAX_NIGHTLY or _receipts.size()>=MAX_RECEIPTS:
			capacity+=1;continue
		var fuel:=Catalog.fuel(_record(id).definition_id)
		if _stock.available(fuel)<1:shortages+=1;continue
		var receipt:=_receipt(id,day)
		if not _stock.reserve_inputs({fuel:1},receipt):
			capacity+=1;continue
		if not _stock.consume_reservation(receipt):
			# A just-created private receipt is ready and reserved. Abort rather
			# than invent light if a corrupt stock owner violates that contract.
			return _error("Outdoor lamp fuel transaction could not commit")
		_receipts.append(receipt);_funded[id]=receipt;count+=1
	last_day=day
	return {"ok":true,"funded":count,"shortages":shortages,"capacity_blocked":capacity,"day":day}
func expected_reservation_ids()->Array:return _receipts.duplicate()
func snapshot()->Dictionary:
	var disabled:=_disabled.keys();disabled.sort()
	return {"schema":1,"last_day":last_day,"disabled":disabled,"fuel_receipts":_receipts.duplicate()}
func _whole(v:Variant,lo:int,hi:int)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and float(v)>=lo and float(v)<=hi
func restore(raw:Variant,completed_day:int)->bool:
	# Omission is supported only for predecessor saves without outdoor lamps'
	# ownership records. New constructed but unfunded lamps remain dark.
	if _build==null or _stock==null or completed_day<0 or completed_day>MAX_DAY or _build.current_day()<completed_day:return false
	if raw==null:
		for fixture in _build.list_instances(true):
			if Catalog.has(str(fixture.definition_id)):return false
		for id in _stock.validation_reservation_ids():
			if str(id).begins_with(PREFIX):return false
		last_day=completed_day;_disabled.clear();_receipts.clear();_funded.clear();return true
	if not raw is Dictionary or raw.get("schema")!=1 or raw.size()!=4 or not _whole(raw.get("last_day"),completed_day,completed_day) or not raw.get("disabled") is Array or raw.disabled.size()>MAX_LIGHTS or not raw.get("fuel_receipts") is Array or raw.fuel_receipts.size()>MAX_RECEIPTS:return false
	var disabled:Dictionary={};var prior:=""
	for id in raw.disabled:
		if not id is String or id<=prior or _record(id).is_empty():return false
		disabled[id]=true;prior=id
	var receipts:Array[String]=[];var seen:Dictionary={};var funded:Dictionary={}
	var prev_day:=0;var prev_id:="";var count:=0
	for receipt in raw.fuel_receipts:
		if not receipt is String or not receipt.begins_with(PREFIX) or seen.has(receipt):return false
		var parts:=str(receipt).split(":")
		if parts.size()!=3 or not parts[2].is_valid_int():return false
		var id:=parts[1];var day:=int(parts[2]);var r:=_record(id)
		if r.is_empty() or receipt!=_receipt(id,day) or day<1 or day>completed_day or day<=int(r.created_day) or day<prev_day:return false
		if day==prev_day:
			if id<=prev_id:return false
		else:count=0
		count+=1
		if count>MAX_NIGHTLY:return false
		var stock_record:Dictionary=_stock.reservation(receipt)
		if stock_record.get("status")!="consumed" or stock_record.get("requirements")!={Catalog.fuel(r.definition_id):1} or not _whole(stock_record.get("hour"),day*24,day*24):return false
		# The only stage reserve is immutable and consumed. It cannot precede
		# this lamp's placement; accepted fuel cannot predate paid construction.
		var built:Dictionary=_stock.reservation("build:"+id+":stage:0")
		if built.get("status")!="consumed" or int(built.get("hour",-1))<0 or int(built.hour)>day*24:return false
		seen[receipt]=true;receipts.append(receipt);prev_day=day;prev_id=id
		if day==completed_day:funded[id]=receipt
	for receipt in _stock.validation_reservation_ids():
		if str(receipt).begins_with(PREFIX) and not seen.has(receipt):return false
	last_day=completed_day;_disabled=disabled;_receipts=receipts;_funded=funded;return true
