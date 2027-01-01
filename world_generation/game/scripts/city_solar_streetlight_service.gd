extends RefCounted
## Abstract single-fixture off-grid charge owner, separate from flame fuel
## and grid dispatch. One immutable paid hardware receipt per fixture.
## At most one night of reserve survives; older energy expires instead of
## accumulating or generating currency, inventory or connected grid power.
const Solar=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Grid=preload("res://game/scripts/city_renewable_grid.gd")
const PREFIX:="solar-light-commission:"
const MAX_FIXTURES:=64
const MAX_CHARGE:=1
var _owner
var _stock
var last_day:=0
var _rows:Dictionary={}
func configure(owner,stock,day:int)->void:
	_owner=owner;_stock=stock;last_day=day;_rows.clear()
func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and float(v)>=lo and float(v)<=hi
func _site(id:String)->Dictionary:
	var row:Dictionary=_owner.get_instance(id)
	return row if not row.is_empty() and Solar.matches(_owner.definition(str(row.definition_id)),_owner) else {}
func _ready()->bool:return _owner.current_day()==last_day and not _owner.pending_work() and not _stock.is_tick_pending() and _stock.clock==last_day*24
func _error(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func receipt(id:String)->String:return PREFIX+id
func _entitled(site:Dictionary)->bool:
	return not site.is_empty() and "research."+Solar.GATE in site.get("accepted_techs",[])
func _paid_build(id:String,site:Dictionary,day:int)->bool:
	var d:Dictionary=_owner.definition(Solar.ID)
	if int(site.get("created_day",day))>=day or int(site.get("stage_index",-1))!=d.stages.size():return false
	for i in d.stages.size():
		var bill:Dictionary=_stock.reservation("build:"+id+":stage:"+str(i))
		if bill.get("status")!="consumed" or not _whole(bill.get("hour"),0,day*24):return false
	return true
func commission(id:String,techs:Array,era:String)->Dictionary:
	var site:=_site(id)
	if not _ready() or not _owner.is_operational(id) or not _entitled(site) or _owner.research_family(Solar.ID)!=Solar.GATE or "research."+Solar.GATE not in techs or _owner.ERA_ORDER.find(era)<_owner.ERA_ORDER.find("Modern") or not _paid_build(id,site,last_day):return _error("Complete the researched paid Modern fixture first.")
	if _rows.has(id) or not _stock.reservation(receipt(id)).is_empty():return _error("A fixture can be commissioned only once.")
	if _rows.size()>=MAX_FIXTURES:return _error("Off-grid fixture lifetime limit reached.")
	for item in Solar.BILL:
		if _stock.available(item)<int(Solar.BILL[item]):return _error("Missing owned commissioning part: "+item.replace("_"," "))
	if not _stock.reserve_inputs(Solar.BILL,receipt(id)) or not _stock.consume_reservation(receipt(id)):return _error("Unable to commit paid hardware.")
	_rows[id]={"commissioned_day":last_day,"retired_day":-1,"daily":last_day,"enabled":true,"day_enabled":false,"operational":false,"previous_operational":false,"previous_enabled":false,"previous_generation":0,"charge_before":0,"generation":0,"charge":0,"funded":false}
	return {"ok":true,"state":state(id)}
func retire(id:String)->Dictionary:
	if not _ready() or not _rows.has(id) or int(_rows[id].retired_day)>=0:return _error("No active commissioned streetlight.")
	var row:Dictionary=_rows[id]
	row.retired_day=last_day;row.daily=last_day;row.enabled=false;row.day_enabled=false;row.operational=false;row.previous_operational=false;row.previous_enabled=false;row.previous_generation=0;row.charge_before=0;row.generation=0;row.charge=0;row.funded=false
	return {"ok":true,"state":state(id)}
func set_enabled(id:String,enabled:bool)->Dictionary:
	if not _ready() or not _rows.has(id) or int(_rows[id].retired_day)>=0:return _error("Commission the solar light before enabling it.")
	_rows[id].enabled=enabled
	return {"ok":true,"state":state(id)}
func locked_endpoint(id:String)->bool:return _rows.has(id) and int(_rows[id].retired_day)<0
# Explicit game unit, not an electrical engineering estimate. Actual
# weather potential and daily hours of sunshine gate 0/1/2 charge units.
static func potential(climate:Dictionary)->int:
	var light:Variant=climate.get("daylight_hours")
	if not (light is int or light is float) or not is_finite(float(light)) or float(light)<0 or float(light)>24:return 0
	var power:=Grid.solar_capacity(climate)
	if climate.get("storm",true):return 0
	if float(light)>=9.0 and power>=8:return 2
	if float(light)>=5.0 and power>=4:return 1
	return 0
# Use a current generated unit first. If no current generation, spend at
# most one previous night's charge. Capacity 2, reserve at most one unit
# of today's surplus; unused older reserve expires at the day boundary.
static func transition(before:int,generation:int,operational:bool,enabled:bool)->Dictionary:
	var g:=generation if operational else 0
	var funded:=operational and enabled and mini(2,before+g)>0
	var carry:=mini(MAX_CHARGE,maxi(0,g-int(funded))) if operational else 0
	return {"charge":carry,"funded":funded}
func advance_day(day:int)->bool:
	if day!=last_day+1 or _owner.current_day()!=day or _owner.pending_work():return false
	var ids:Array=_rows.keys();ids.sort()
	for id in ids:
		var row:Dictionary=_rows[id]
		if int(row.retired_day)>=0:continue
		row.previous_operational=bool(row.operational);row.previous_enabled=bool(row.day_enabled);row.previous_generation=int(row.generation)
		row.daily=day;row.charge_before=int(row.charge);row.operational=_owner.is_operational(id);row.day_enabled=bool(row.enabled)
		row.generation=potential(_owner.solar_site_climate(id,day)) if row.operational else 0
		var result:=transition(int(row.charge_before),int(row.generation),row.operational,row.day_enabled)
		row.charge=result.charge;row.funded=result.funded
	last_day=day;return true
func state(id:String)->Dictionary:
	var site:=_site(id)
	if site.is_empty() or site.get("status") not in ["complete","repairing"]:return {}
	var row:Dictionary=_rows.get(id,{})
	var ready:bool=_owner.is_operational(id)
	var commissioned:=not row.is_empty()
	var retired:=commissioned and int(row.retired_day)>=0
	var enabled:bool=commissioned and not retired and bool(row.enabled)
	var funded:bool=commissioned and not retired and bool(row.funded) and int(row.daily)==last_day
	var missing:Dictionary={}
	for item in Solar.BILL:
		if _stock.available(item)<int(Solar.BILL[item]):missing[item]=int(Solar.BILL[item])-_stock.available(item)
	return {"instance_id":id,"definition_id":Solar.ID,"solar":true,"commissioned":commissioned,"retired":retired,"enabled":enabled,"funded":funded,"lit":enabled and funded and ready,"operational":ready,"fuel":"","day":last_day,"charge":int(row.get("charge",0)),"generation":int(row.get("generation",0)),"commission_bill":Solar.BILL.duplicate(),"missing":missing,"receipt_id":receipt(id) if commissioned else ""}
func snapshot()->Dictionary:return _rows.duplicate(true)
func expected_reservation_ids()->Array:
	var out:Array=[]
	for id in _rows:out.append(receipt(str(id)))
	out.sort();return out
func restore(raw:Variant,day:int)->bool:
	if not raw is Dictionary or raw.size()>MAX_FIXTURES:return false
	var checked:Dictionary={}
	for id in raw:
		if not id is String:return false
		var row:Variant=raw[id];var site:=_site(id)
		if not row is Dictionary or row.size()!=13 or not _entitled(site):return false
		if not _whole(row.get("commissioned_day"),1,day) or not _whole(row.get("retired_day"),-1,day) or not _whole(row.get("daily"),int(row.commissioned_day),day):return false
		var retired:=int(row.retired_day)>=0
		if retired and (int(row.retired_day)<int(row.commissioned_day) or int(row.daily)!=int(row.retired_day)):return false
		if not retired and (int(row.daily)!=day or site.get("status") not in ["complete","repairing"]):return false
		if site.get("status")=="cancelled" and (not retired or not site.has("demolition") or int(site.demolition.day)<int(row.retired_day)):return false
		var transaction:Dictionary=_stock.reservation(receipt(id))
		if transaction.get("status")!="consumed" or transaction.get("requirements")!=Solar.BILL or not _whole(transaction.get("hour"),int(row.commissioned_day)*24,int(row.commissioned_day)*24) or not _paid_build(id,site,int(row.commissioned_day)):return false
		for k in ["enabled","day_enabled","operational","previous_operational","previous_enabled","funded"]:
			if not row.get(k) is bool:return false
		if not _whole(row.get("charge_before"),0,MAX_CHARGE) or not _whole(row.get("charge"),0,MAX_CHARGE) or not _whole(row.get("generation"),0,2) or not _whole(row.get("previous_generation"),0,2):return false
		if retired or int(row.daily)==int(row.commissioned_day):
			if row.funded or row.operational or row.day_enabled or int(row.charge)!=0 or int(row.generation)!=0 or int(row.charge_before)!=0 or row.previous_operational or row.previous_enabled or int(row.previous_generation)!=0 or (retired and row.enabled):return false
		else:
			if int(row.daily)==int(row.commissioned_day)+1:
				if int(row.charge_before)!=0 or row.previous_operational or row.previous_enabled or int(row.previous_generation)!=0:return false
			else:
				# Reserve is from yesterday's own generation only. An older
				# stored charge can fund one night, but never be carried again.
				var prior_gen:=potential(_owner.solar_site_climate(id,int(row.daily)-1)) if row.previous_operational else 0
				var prior_carry:=mini(MAX_CHARGE,maxi(0,prior_gen-int(row.previous_enabled and prior_gen>0))) if row.previous_operational else 0
				if int(row.previous_generation)!=prior_gen or int(row.charge_before)!=prior_carry:return false
			var generation:=potential(_owner.solar_site_climate(id,int(row.daily))) if row.operational else 0
			var result:=transition(int(row.charge_before),generation,row.operational,row.day_enabled)
			if int(row.generation)!=generation or int(row.charge)!=result.charge or row.funded!=result.funded:return false
		var clean:Dictionary=row.duplicate(true)
		for key in ["commissioned_day","retired_day","daily","previous_generation","charge_before","generation","charge"]:clean[key]=int(clean[key])
		checked[id]=clean
	for rid in _stock.validation_reservation_ids():
		if str(rid).begins_with(PREFIX) and not checked.has(str(rid).trim_prefix(PREFIX)):return false
	_rows=checked;last_day=day;return true
func validate_research(purchased:Dictionary)->bool:
	for id in _rows:
		var row:Dictionary=_rows[id]
		if not purchased.has(Solar.GATE) or int(purchased[Solar.GATE])>int(row.commissioned_day):return false
	return true
