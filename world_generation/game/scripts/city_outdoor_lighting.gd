extends RefCounted
## The only authority over installed outdoor lamps' requested state and daily
## fuel ownership. Presentation may select a lit mesh after dark only when
## state().lit is true. No separate stock, heat, safety, light-grid or wage
## consequences. A paid unit supports one simulated night; no double debit.
const Extra=preload("res://game/scripts/city_oil_fixture_extras.gd")
const INSTALL_PREFIX:="oil-fixture-install:"
const MAX_INSTALLS:=128
const SolarCatalog=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const SolarService=preload("res://game/scripts/city_solar_streetlight_service.gd")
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
var solar:=SolarService.new()
var _installs:Dictionary={}
func configure(construction,production,completed_day:int=0)->bool:
	if construction==null or production==null or completed_day<0 or completed_day>MAX_DAY:return false
	_build=construction;_stock=production;last_day=completed_day
	_disabled.clear();_receipts.clear();_funded.clear();_installs.clear();solar.configure(construction,production,completed_day);return true
func synchronized(day:int)->bool:return last_day==day
func _error(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _extra(row:Dictionary)->bool:
	return _build!=null and not row.is_empty() and Extra.matches(_build.definition(str(row.definition_id)),_build)
func _supported(row:Dictionary)->bool:
	return not row.is_empty() and (Catalog.has(str(row.definition_id)) or _extra(row))
func _fuel(row:Dictionary)->String:return Extra.fuel(str(row.definition_id)) if _extra(row) else Catalog.fuel(row.definition_id)
func install_receipt(id:String)->String:return INSTALL_PREFIX+id
func _paid_site(id:String,row:Dictionary,day:int)->bool:
	var d:Dictionary=_build.definition(str(row.definition_id))
	if int(row.get("created_day",day))>=day or int(row.get("stage_index",-1))!=d.stages.size():return false
	for i in d.stages.size():
		var proof:Dictionary=_stock.reservation("build:"+id+":stage:"+str(i))
		if proof.get("status")!="consumed" or not _whole(proof.get("hour"),0,day*24):return false
	return true
func _install_entitled(row:Dictionary)->bool:
	return _extra(row) and _build.research_family(str(row.definition_id))==Extra.SPECS[row.definition_id].gate and "research."+str(Extra.SPECS[row.definition_id].gate) in row.get("accepted_techs",[])
func commission_oil(id:String,techs:Array,era:String)->Dictionary:
	var row:=_record(id)
	if not _ready() or not _install_entitled(row) or not _build.is_operational(id) or not _paid_site(id,row,last_day) or "research."+Extra.method(str(row.definition_id)) not in techs or _build.ERA_ORDER.find(era)<_build.ERA_ORDER.find("Neolithic" if str(row.definition_id)==Extra.FAT_ID else "Bronze Age"):return _error("Complete the paid historical site and required outdoor lighting research first.")
	if _installs.has(id) or not _stock.reservation(install_receipt(id)).is_empty() or _installs.size()>=MAX_INSTALLS:return _error("Already installed or installation limit reached.")
	var bill:=Extra.bill(str(row.definition_id))
	for item in bill:
		if _stock.available(item)<int(bill[item]):return _error("Missing owned fixture part: "+item.replace("_"," "))
	if not _stock.reserve_inputs(bill,install_receipt(id)) or not _stock.consume_reservation(install_receipt(id)):return _error("Unable to commit owned fixture parts.")
	_installs[id]=last_day
	return {"ok":true,"state":state(id)}
func validate_extra_research(purchased:Dictionary)->bool:
	for id in _installs:
		var row:=_record(id)
		if row.is_empty():return false
		var gate:=Extra.method(str(row.definition_id))
		if not purchased.has(gate) or int(purchased[gate])>int(_installs[id]):return false
	return true
func _record(id:String)->Dictionary:
	if _build==null:return {}
	var r:Dictionary=_build.get_instance(id)
	if not _supported(r) or r.get("status") not in ["complete","repairing"]:return {}
	return r
func _ready()->bool:
	return _build!=null and _stock!=null and not _build.pending_work() and not _stock.is_tick_pending() and _build.current_day()==last_day and _stock.clock==last_day*24
func set_enabled(instance_id:String,enabled:bool)->Dictionary:
	if _build!=null and str(_build.get_instance(instance_id).get("definition_id",""))==SolarCatalog.ID:return solar.set_enabled(instance_id,enabled)
	if not _ready():return _error("Lighting requires a completed shared simulation day")
	var record:=_record(instance_id)
	if record.is_empty() or (_extra(record) and not _installs.has(instance_id)):return _error("Unknown, unfinished or uninstalled outdoor lamp")
	if enabled:_disabled.erase(instance_id)
	else:
		if not _disabled.has(instance_id) and _disabled.size()>=MAX_LIGHTS:return _error("Lamp state limit reached")
		_disabled[instance_id]=true
	return {"ok":true,"state":state(instance_id)}
func state(instance_id:String)->Dictionary:
	if _build!=null and str(_build.get_instance(instance_id).get("definition_id",""))==SolarCatalog.ID:return solar.state(instance_id)
	var r:=_record(instance_id)
	if r.is_empty():return {}
	var extra:=_extra(r);var installed:=not extra or _installs.has(instance_id)
	var enabled:=installed and not _disabled.has(instance_id);var operational:bool=_build.is_operational(instance_id)
	var paid:=_funded.has(instance_id)
	var out:Dictionary={"instance_id":instance_id,"definition_id":r.definition_id,"enabled":enabled,"funded":paid,"lit":enabled and paid and operational,"operational":operational,"fuel":_fuel(r),"day":last_day,"receipt_id":_funded.get(instance_id,"")}
	if extra:
		var bill:=Extra.bill(str(r.definition_id));var missing:Dictionary={}
		for item in bill:
			if _stock.available(item)<int(bill[item]):missing[item]=int(bill[item])-_stock.available(item)
		out.merge({"oil_extra":true,"commissioned":installed,"missing":missing,"install_bill":bill,"install_method":Extra.method(str(r.definition_id)),"fat_fixture":str(r.definition_id)==Extra.FAT_ID},true)
	return out
func _receipt(id:String,day:int)->String:return PREFIX+id+":"+str(day)
func advance_day(day:int)->Dictionary:
	if _build==null or _stock==null or day!=last_day+1 or day>MAX_DAY or _build.current_day()!=day or _build.pending_work() or _stock.is_tick_pending() or _stock.clock!=day*24 or solar.last_day!=last_day:return _error("Lighting day must follow completed construction/production")
	var ids:Array[String]=[]
	for r in _build.list_instances():
		if _supported(r) and (not _extra(r) or _installs.has(str(r.id))) and _build.is_operational(str(r.id)) and not _disabled.has(str(r.id)):ids.append(str(r.id))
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
		var fuel:=_fuel(_record(id))
		if _stock.available(fuel)<1:shortages+=1;continue
		var receipt:=_receipt(id,day)
		if not _stock.reserve_inputs({fuel:1},receipt):
			capacity+=1;continue
		if not _stock.consume_reservation(receipt):
			# A just-created private receipt is ready and reserved. Abort rather
			# than invent light if a corrupt stock owner violates that contract.
			return _error("Outdoor lamp fuel transaction could not commit")
		_receipts.append(receipt);_funded[id]=receipt;count+=1
	if not solar.advance_day(day):return _error("Solar lighting boundary invalid")
	last_day=day
	return {"ok":true,"funded":count,"shortages":shortages,"capacity_blocked":capacity,"day":day}
func expected_reservation_ids()->Array:
	var ids:=_receipts.duplicate()+solar.expected_reservation_ids()
	for id in _installs:ids.append(install_receipt(str(id)))
	return ids
func snapshot()->Dictionary:
	var disabled:=_disabled.keys();disabled.sort()
	var out:Dictionary={"schema":1,"last_day":last_day,"disabled":disabled,"fuel_receipts":_receipts.duplicate()}
	var rows:=solar.snapshot()
	if not rows.is_empty():out.schema=2;out["solar"]=rows
	if not _installs.is_empty():out.schema=3;out["oil_installs"]=_installs.duplicate(true)
	return out
func _whole(v:Variant,lo:int,hi:int)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and float(v)>=lo and float(v)<=hi
func restore(raw:Variant,completed_day:int)->bool:
	# Omission is supported only for predecessor saves without outdoor lamps'
	# ownership records. New constructed but unfunded lamps remain dark.
	if _build==null or _stock==null or completed_day<0 or completed_day>MAX_DAY or _build.current_day()<completed_day:return false
	if raw==null:
		for fixture in _build.list_instances(true):
			if Catalog.has(str(fixture.definition_id)):return false
		for id in _stock.validation_reservation_ids():
			if str(id).begins_with(PREFIX) or str(id).begins_with(INSTALL_PREFIX):return false
		last_day=completed_day;_disabled.clear();_receipts.clear();_funded.clear();_installs.clear();return solar.restore({},completed_day)
	if not raw is Dictionary or (raw.get("schema")!=1 and raw.get("schema")!=2 and raw.get("schema")!=3) or raw.size()!=(4+int(raw.has("solar"))+int(raw.has("oil_installs"))) or (raw.has("solar") and (not raw.solar is Dictionary or raw.solar.is_empty())) or (raw.has("oil_installs") and (not raw.oil_installs is Dictionary or raw.oil_installs.is_empty() or raw.oil_installs.size()>MAX_INSTALLS)) or (int(raw.schema)!=(3 if raw.has("oil_installs") else 2 if raw.has("solar") else 1)) or not _whole(raw.get("last_day"),completed_day,completed_day) or not raw.get("disabled") is Array or raw.disabled.size()>MAX_LIGHTS or not raw.get("fuel_receipts") is Array or raw.fuel_receipts.size()>MAX_RECEIPTS:return false
	var installs:Dictionary={}
	for id in raw.get("oil_installs",{}):
		if not id is String:return false
		var row:=_record(id);var installed:Variant=raw.oil_installs[id]
		if not _install_entitled(row) or not _whole(installed,1,completed_day) or not _paid_site(id,row,int(installed)):return false
		var proof:Dictionary=_stock.reservation(install_receipt(id))
		if proof.get("status")!="consumed" or proof.get("requirements")!=Extra.bill(str(row.definition_id)) or not _whole(proof.get("hour"),int(installed)*24,int(installed)*24):return false
		installs[id]=int(installed)
	var disabled:Dictionary={};var prior:=""
	for id in raw.disabled:
		if not id is String or id<=prior or _record(id).is_empty() or (_extra(_record(id)) and not installs.has(id)):return false
		disabled[id]=true;prior=id
	var receipts:Array[String]=[];var seen:Dictionary={};var funded:Dictionary={}
	var prev_day:=0;var prev_id:="";var count:=0
	for receipt in raw.fuel_receipts:
		if not receipt is String or not receipt.begins_with(PREFIX) or seen.has(receipt):return false
		var parts:=str(receipt).split(":")
		if parts.size()!=3 or not parts[2].is_valid_int():return false
		var id:=parts[1];var day:=int(parts[2]);var r:=_record(id)
		if r.is_empty() or (_extra(r) and (not installs.has(id) or day<=int(installs[id]))) or receipt!=_receipt(id,day) or day<1 or day>completed_day or day<=int(r.created_day) or day<prev_day:return false
		if day==prev_day:
			if id<=prev_id:return false
		else:count=0
		count+=1
		if count>MAX_NIGHTLY:return false
		var stock_record:Dictionary=_stock.reservation(receipt)
		if stock_record.get("status")!="consumed" or stock_record.get("requirements")!={_fuel(r):1} or not _whole(stock_record.get("hour"),day*24,day*24):return false
		# The only stage reserve is immutable and consumed. It cannot precede
		# this lamp's placement; accepted fuel cannot predate paid construction.
		var built:Dictionary=_stock.reservation("build:"+id+":stage:0")
		if built.get("status")!="consumed" or int(built.get("hour",-1))<0 or int(built.hour)>day*24 or (_extra(r) and not _paid_site(id,r,day)):return false
		seen[receipt]=true;receipts.append(receipt);prev_day=day;prev_id=id
		if day==completed_day:funded[id]=receipt
	for receipt in _stock.validation_reservation_ids():
		if str(receipt).begins_with(PREFIX) and not seen.has(receipt):return false
		if str(receipt).begins_with(INSTALL_PREFIX) and not installs.has(str(receipt).trim_prefix(INSTALL_PREFIX)):return false
	if not solar.restore(raw.get("solar",{}),completed_day):return false
	last_day=completed_day;_disabled=disabled;_receipts=receipts;_funded=funded;_installs=installs;return true
