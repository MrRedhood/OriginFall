class_name OriginFallProduction
extends RefCounted
## Local manual-development stock backend; not OriginAI economic authority.
## Player/UI only uses commands and copied snapshots. Future bridge replaces
## this backend, never mutates a second simultaneous inventory.
const Catalog=preload("res://production_catalog.gd")
const SeedEfficiency=preload("res://game/scripts/city_seed_efficiency.gd")
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
const SCHEMA:=1
const API_VERSION:=1
const MAX_STOCK:=1000000000
const MAX_RECEIPTS:=100000
const MAX_JOBS:=50000
const MAX_ACTIVE:=2048
const MAX_WORK:=10000
var catalog:OriginFallProductionCatalog
var _inventory:Dictionary={}
var _trade_inflight:Dictionary={}
var _external:Dictionary={}
var _reservations:Dictionary={}
# Derived presentation totals only. Exact typed receipts stay authoritative.
var _reserved_units:Dictionary={}
var _jobs:Dictionary={}
# Derived bounded workshop index: only stable IDs, never copied row state.
# Jobs are append-only, so accepted starts update it; validated load rebuilds
# it once. Exact historical jobs remain in the authoritative map unchanged.
var _workshop_recent_ids:Array[String]=[]
var _workshop_job_count:=0
var _active:Array[String]=[]
var _station_locks:Dictionary={}
var _pending_ids:Array[String]=[]
var clock:int=0
var _cursor:int=0
var _pending:bool=false
# Ephemeral read-only presentation revision; never persisted or used by simulation.
var _economy_revision:=0
var last_error:String=""
var inventory:Dictionary:
	get:return inventory_snapshot()
func _init(read_only_catalog:OriginFallProductionCatalog=null)->void:
	catalog=read_only_catalog if read_only_catalog!=null else Catalog.new()

func _fail(msg:String)->bool:
	last_error=msg;return false
func _ready()->bool:
	last_error=""
	return catalog.valid and not _pending and _trade_inflight.is_empty()
func _id_ok(id:String)->bool:
	return not id.is_empty() and id.length()<=160
func _whole(x:Variant,lo:int,hi:int)->bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(x)) and float(x)==floorf(float(x)) and float(x)>=lo and float(x)<=hi
func _valid_units(req:Variant,allow_empty:bool=false)->bool:
	if not req is Dictionary or (req.is_empty() and not allow_empty) or req.size()>catalog.resource_count():return false
	for id in req:
		if not id is String or not catalog.has_resource(id) or not _whole(req[id],1,MAX_STOCK):return false
	return true
func _normalized(req:Dictionary)->Dictionary:
	var out:Dictionary={}
	for id in req:out[id]=int(req[id])
	return out
func _receipt_identity_available(id:String)->bool:
	return _id_ok(id) and not _external.has(id) and not _reservations.has(id)

func _receipt_capacity_available(required:int=1)->bool:
	return _external.size()+_reservations.size()<=MAX_RECEIPTS-required

func _receipt_available(id:String)->bool:
	return _receipt_identity_available(id) and _receipt_capacity_available()

func receipt_capacity_remaining()->int:return MAX_RECEIPTS-_external.size()-_reservations.size()

## Exact O(1) occupancy; diagnostics must not copy lifetime receipt/job maps.
func ledger_capacity_counts()->Dictionary:
	return {"receipts":_external.size()+_reservations.size(),"jobs":_jobs.size(),"active_jobs":_active.size()}

func resource(id:String)->Dictionary:return catalog.resource(id)
func recipe(id:String)->Dictionary:return catalog.recipe(id)
func list_recipes(era:String="",workstation:String="")->Array[Dictionary]:return catalog.list_recipes(era,workstation)
func recipes_for_output(id:String)->Array[Dictionary]:return catalog.recipes_for_output(id)
func available(id:String)->int:return int(_inventory.get(id,0))
func inventory_snapshot()->Dictionary:return _inventory.duplicate(true)
func reserved_stock_snapshot()->Dictionary:return _reserved_units.duplicate()
func reservation(id:String)->Dictionary:return _reservations.get(id,{}).duplicate(true)
func job(id:String)->Dictionary:return _jobs.get(id,{}).duplicate(true)
func active_jobs()->Array[String]:return _active.duplicate()
func is_tick_pending()->bool:return _pending
func trade_inflight()->bool:return not _trade_inflight.is_empty()
func has_new_job_capacity()->bool:
	return not _pending and _jobs.size()<MAX_JOBS and _active.size()<MAX_ACTIVE and _external.size()+_reservations.size()<MAX_RECEIPTS

func _adjust_reserved(req:Dictionary,direction:int)->void:
	for id in req:
		var amount:=int(_reserved_units.get(id,0))+direction*int(req[id])
		if amount==0:_reserved_units.erase(id)
		else:_reserved_units[id]=amount

func _credit_fits(req:Dictionary)->bool:
	for id in req:
		if available(id)>MAX_STOCK-int(req[id]):return false
	return true
func _add(req:Dictionary)->void:
	_economy_revision+=1
	for id in req:_inventory[id]=available(id)+int(req[id])
func _subtract(req:Dictionary)->void:
	_economy_revision+=1
	for id in req:
		var amount:=available(id)-int(req[id])
		if amount==0:_inventory.erase(id)
		else:_inventory[id]=amount

func credit_external(id:String,quantity:int,receipt_id:String)->bool:
	# Internal trust boundary: caller already owned/debited finite upstream stock.
	# UI never invents receipt IDs to acquire materials.
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if receipt_id.begins_with("production:") or receipt_id.begins_with("trade:") or receipt_id.begins_with("power-commission:") or not _receipt_identity_available(receipt_id):return _fail("Duplicate or invalid external receipt")
	if not _receipt_capacity_available():return _fail("Production receipt limit reached; existing stock history must be preserved")
	if not catalog.has_resource(id) or quantity<=0 or quantity>MAX_STOCK:return _fail("Unknown resource or invalid stock units")
	var req:Dictionary={};req[id]=quantity
	if not _credit_fits(req):return _fail("Stock capacity exceeded")
	_add(req);_external[receipt_id]={"resource":id,"quantity":quantity,"hour":clock}
	return true

## Same-site redevelopment has one ordinary demolition receipt per refunded
## resource. Preflight the aggregate stock and all prospective build-stage
## receipts before payment; an internal batch cannot partially credit salvage.
func can_redevelopment_salvage(old_id:String,refund:Dictionary,new_id:String,stages:int)->bool:
	if not catalog.valid or _pending or stages<1 or stages>64 or not _valid_units(refund,true):return false
	for id in [old_id,new_id]:
		var serial:=str(id).trim_prefix("BUILD-")
		if not str(id).begins_with("BUILD-") or serial.length()!=8 or not serial.is_valid_int() or int(serial)<1 or str(id)!="BUILD-%08d"%int(serial):return false
	if old_id==new_id or not _receipt_capacity_available(refund.size()+stages) or not _credit_fits(refund):return false
	for res in refund:
		if not _receipt_identity_available("demolition:"+old_id+":"+str(res)):return false
	for i in stages:
		if not _receipt_identity_available("build:"+new_id+":stage:"+str(i)):return false
	return true

func commit_redevelopment_salvage(old_id:String,refund:Dictionary,new_id:String,stages:int)->bool:
	if not can_redevelopment_salvage(old_id,refund,new_id,stages):return _fail("Redevelopment salvage or future construction receipt capacity unavailable")
	if not refund.is_empty():
		_add(refund)
		var ids:Array=refund.keys();ids.sort()
		for res in ids:_external["demolition:"+old_id+":"+str(res)]={"resource":str(res),"quantity":int(refund[res]),"hour":clock}
	return true

## A newly completed bread-wheat field may supply grain and its actual
## aboveground straw at the same day boundary. The farm owner computes the
## weather-adjusted yield and owns all progression. No intermediary partial
## stock is visible; this internal transaction cannot be invoked by UI.
func commit_wheat_harvest(harvest_id:String,grain:int,straw:int,damage_bp:int=-1,fertile_tiles:int=0,early_growth_days:int=-1,planted_area:int=-1,seed_pct:int=0,seed_input:String="bread_wheat")->bool:
	if not _ready() or clock%24!=0:return _fail("Invalid crop harvest boundary")
	var parts:=harvest_id.split(":")
	if parts.size()!=4 or parts[0]!="farm" or not parts[1].is_valid_int() or not parts[2].begins_with("FIELD-CYCLE-") or parts[3]!="harvest":return _fail("Invalid wheat harvest receipt")
	var serial:=parts[2].trim_prefix("FIELD-CYCLE-")
	if serial.length()!=5 or not serial.is_valid_int() or int(serial)<1 or parts[2]!="FIELD-CYCLE-%05d"%int(serial):return _fail("Invalid wheat cycle identity")
	var prefix:=harvest_id.trim_suffix(":harvest")
	var seed:Dictionary=_reservations.get(prefix+":seed",{})
	if seed_input not in ["bread_wheat","selected_planting_bread_wheat"]:return _fail("Invalid exact wheat planting stock")
	if seed.get("status")!="consumed" or not seed.get("requirements") is Dictionary or seed.requirements.size() not in [1,2] or not _whole(seed.requirements.get(seed_input),1,40000) or not _whole(seed.get("hour"),0,clock-1):return _fail("No exact consumed wheat planting stock")
	var paid_seed:=int(seed.requirements[seed_input])
	var area:=paid_seed
	# Researched seed efficiency reduces consumed propagation stock, not
	# the planted rectangle, yield or work. Only the actual farm owner
	# passes its validated area and recorded per-cycle policy; independently
	# reconcile exact paid units before either harvest credit.
	if seed_pct!=0:
		if not SeedEfficiency.valid_pct(seed_pct) or planted_area<1 or planted_area>40000 or paid_seed>=planted_area or SeedEfficiency.units(planted_area,seed_pct)!=paid_seed:return _fail("Invalid researched wheat seed/area proof")
		area=planted_area
	elif planted_area!=-1 and planted_area!=paid_seed:return _fail("Invalid ordinary wheat seed/area proof")
	if fertile_tiles<0 or fertile_tiles>area:return _fail("Soil bonus exceeds the actual planted rectangle")
	var yield_area:=area+fertile_tiles
	# Bread wheat reaches full yield after 105 suitable days. The crop owner
	# validates the actual history; this atomic transaction independently
	# bounds and recomputes each quantity, never trusting caller output.
	const WHEAT_GROWTH_DAYS:=105
	if early_growth_days!=-1 and (early_growth_days<63 or early_growth_days>=WHEAT_GROWTH_DAYS):return _fail("Emergency wheat cut needs 60–99% of actual growth")
	var ripe:=early_growth_days if early_growth_days!=-1 else WHEAT_GROWTH_DAYS
	if seed_pct>0 and clock-int(seed.hour)<ripe*24:return _fail("Research does not accelerate wheat growth time")
	# Fertilized grain and straw use different base quantities but must
	# reflect the same weather loss. Commit both outputs or neither.
	if seed.requirements.size()==2:
		var dose:=ceili(area/10.0)
		for key in seed.requirements:
			if key==seed_input:continue
			if not (str(key).ends_with("_manure") or key=="sugarcane_residue_compost") or not catalog.has_resource(key) or not _whole(seed.requirements[key],dose,dose):return _fail("Invalid field amendment")
		if area<2 or damage_bp<0 or damage_bp>5000 or damage_bp%200!=0:return _fail("Invalid amended wheat harvest")
		var potential:=yield_area*3+floori(yield_area*3*0.2)
		if grain!=maxi(1,floori(float(potential*(10000-damage_bp)*ripe)/float(10000*WHEAT_GROWTH_DAYS))) or straw!=floori(float(yield_area*(10000-damage_bp)*ripe)/float(10000*WHEAT_GROWTH_DAYS)):return _fail("Inconsistent amended grain and straw")
	elif fertile_tiles>0 or early_growth_days!=-1 or seed_pct>0:
		if damage_bp<0 or damage_bp>5000 or damage_bp%200!=0 or grain!=maxi(1,floori(float(yield_area*3*(10000-damage_bp)*ripe)/float(10000*WHEAT_GROWTH_DAYS))) or straw!=floori(float(yield_area*(10000-damage_bp)*ripe)/float(10000*WHEAT_GROWTH_DAYS)):return _fail("Inconsistent surveyed or emergency grain and straw")
	elif grain<maxi(1,area*3/2) or grain>area*3 or straw!=grain/3:return _fail("Invalid wheat/straw quantity relationship")
	var straw_id:=prefix+":straw"
	if not _receipt_identity_available(harvest_id) or not _receipt_identity_available(straw_id):return _fail("Duplicate or invalid wheat harvest receipts")
	if not _receipt_capacity_available(2 if straw>0 else 1):return _fail("Not enough receipt capacity for complete wheat harvest")
	var req:Dictionary={"bread_wheat":grain}
	if straw>0:req["bread_wheat_straw"]=straw
	if not _valid_units(req) or not _credit_fits(req):return _fail("Wheat and straw must both fit owned stock capacity")
	_add(req)
	_external[harvest_id]={"resource":"bread_wheat","quantity":grain,"hour":clock}
	if straw>0:_external[straw_id]={"resource":"bread_wheat_straw","quantity":straw,"hour":clock}
	return true

## Atomic raw-water source acquisition into exclusive held ownership. No
## intermediate available stock exists: either both ledger entries are made
## together or neither is created. Only the actual water source can call this.
func credit_external_reserved(id:String,quantity:int,external_id:String,reservation_id:String)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	var source_parts:=external_id.split(":");var hold_parts:=reservation_id.split(":")
	if id!="rainwater" or source_parts.size()!=5 or hold_parts.size()!=3 or source_parts[0]!="utility" or source_parts[1]!="rain" or source_parts[3]!="manual" or hold_parts[0]!="raw-water-tank" or source_parts[2]!=hold_parts[1] or not source_parts[2].is_valid_int() or not source_parts[4].is_valid_int() or int(source_parts[4])<1 or not hold_parts[2].is_valid_int() or int(hold_parts[2])<1 or not _receipt_identity_available(external_id) or not _receipt_identity_available(reservation_id):return _fail("Invalid atomic rainwater ownership receipt")
	if not _receipt_capacity_available(2):return _fail("Production receipt limit reached; atomic rainwater acquisition requires two available receipts")
	if not catalog.has_resource(id) or quantity<1 or quantity>10:return _fail("Invalid raw-water quantity")
	_external[external_id]={"resource":id,"quantity":quantity,"hour":clock}
	_reservations[reservation_id]={"status":"reserved","requirements":{id:quantity},"hour":clock}
	_adjust_reserved({id:quantity},1)
	_economy_revision+=1
	return true

## Internal livestock day transaction. The ecology owns already-planned
## pen forage/rations and biological products; the shared production owner
## validates every exact stock receipt and the aggregate before mutating any.
## Never exposed through UI commands or used for arbitrary resource grants.
func _livestock_receipt_valid(receipt:Variant,suffix:String)->bool:
	if not receipt is String or clock%24!=0:return false
	var parts:=str(receipt).split(":")
	return parts.size()>=4 and parts[0]=="livestock" and not parts[1].is_empty() and parts[2]==str(clock/24) and str(receipt)=="livestock:"+parts[1]+":"+parts[2]+suffix

func commit_livestock_day(supplies:Dictionary,products:Dictionary)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if supplies.is_empty() and products.is_empty():return true
	if _external.size()+_reservations.size()+supplies.size()+products.size()>MAX_RECEIPTS:return _fail("Production receipt limit reached; livestock day not committed")
	var debits:Dictionary={};var credits:Dictionary={}
	for receipt in supplies:
		if not _livestock_receipt_valid(receipt,":supply") or not _receipt_available(receipt) or products.has(receipt) or not _valid_units(supplies[receipt]):return _fail("Invalid or duplicate livestock supply receipt")
		for id in supplies[receipt]:
			var n:=int(supplies[receipt][id])
			if int(debits.get(id,0))>MAX_STOCK-n:return _fail("Livestock debit overflow")
			debits[id]=int(debits.get(id,0))+n
	for receipt in products:
		var row:Variant=products[receipt]
		if not row is Dictionary or row.size()!=2 or not row.get("resource") is String or not catalog.has_resource(row.resource) or not _whole(row.get("quantity"),1,MAX_STOCK):return _fail("Invalid livestock product")
		if not _livestock_receipt_valid(receipt,":output:"+str(row.resource)) or not _receipt_available(receipt):return _fail("Invalid or duplicate livestock output receipt")
		var n:=int(row.quantity)
		if int(credits.get(row.resource,0))>MAX_STOCK-n:return _fail("Livestock credit overflow")
		credits[row.resource]=int(credits.get(row.resource,0))+n
	for id in debits:
		if available(id)<int(debits[id]):return _fail("Insufficient owned livestock supply "+id)
	for id in credits:
		if available(id)-int(debits.get(id,0))>MAX_STOCK-int(credits[id]):return _fail("Livestock product stock capacity exceeded")
	# No callbacks or worker interleaving below; all checks preceded mutation.
	if not debits.is_empty():_subtract(debits)
	if not credits.is_empty():_add(credits)
	for receipt in supplies:_reservations[receipt]={"status":"consumed","requirements":_normalized(supplies[receipt]),"hour":clock}
	for receipt in products:_external[receipt]={"resource":str(products[receipt].resource),"quantity":int(products[receipt].quantity),"hour":clock}
	return true

## Typed exact player trade stock transaction. The external merchant
## owner has already validated its separate finite lot and coin transfer.
## Only the new in-flight row may unwind before the coordinator returns.
func can_trade_material(kind:String,resource:String,units:int,serial:int,day:int,site:String,arrival:String="")->bool:
	if not _ready() or not _trade_inflight.is_empty() or kind not in ["sale","buy"] or units<1 or units>24 or serial<1 or serial>4096 or day<0 or day>40000000 or clock!=day*24 or not catalog.has_resource(resource):return false
	var n:=site.trim_prefix("BUILD-")
	if not site.begins_with("BUILD-") or n.length()!=8 or not n.is_valid_int() or int(n)<1 or site!="BUILD-%08d"%int(n):return false
	var suffix:=""
	if not arrival.is_empty():
		var job:=arrival.trim_prefix("HAUL-")
		if not arrival.begins_with("HAUL-") or job.length()!=8 or not job.is_valid_int() or int(job)<1 or arrival!="HAUL-%08d"%int(job):return false
		suffix=":"+arrival
	var id:="trade:%s:%08d:%s"%[kind,serial,site]+suffix
	if not _receipt_available(id) or not _receipt_identity_available("trade:%s:%08d:%s"%["buy" if kind=="sale" else "sale",serial,site]+suffix):return false
	return available(resource)>=units if kind=="sale" else available(resource)<=MAX_STOCK-units

func begin_trade_material(kind:String,resource:String,units:int,serial:int,day:int,site:String,arrival:String="")->bool:
	if not can_trade_material(kind,resource,units,serial,day,site,arrival):return false
	var id:="trade:%s:%08d:%s"%[kind,serial,site]+(":"+arrival if not arrival.is_empty() else "");var req:Dictionary={};req[resource]=units
	if kind=="sale":
		_subtract(req)
		# Sold goods leave the player ledger. A settled consumed receipt
		# is not a held reservation and must never inflate the hold index.
		_reservations[id]={"status":"consumed","requirements":req,"hour":clock}
	else:
		_add(req);_external[id]={"resource":resource,"quantity":units,"hour":clock}
	_trade_inflight={"id":id,"serial":serial,"kind":kind,"resource":resource,"units":units,"hour":clock}
	return true

func finish_trade_material(serial:int,accepted:bool)->bool:
	if _trade_inflight.is_empty() or int(_trade_inflight.serial)!=serial or int(_trade_inflight.hour)!=clock:return false
	if not accepted:
		var row:Dictionary=_trade_inflight;var req:Dictionary={};req[row.resource]=int(row.units)
		if row.kind=="sale":
			if _reservations.get(row.id,{})!={"status":"consumed","requirements":req,"hour":clock} or not _credit_fits(req):return false
			_add(req);_reservations.erase(row.id)
		else:
			if _external.get(row.id,{})!={"resource":str(row.resource),"quantity":int(row.units),"hour":clock} or available(str(row.resource))<int(row.units):return false
			_subtract(req);_external.erase(row.id)
	_trade_inflight={};return true

## A barter exchanges two distinct, bounded physical lots synchronously.
## The merchant owner checks its own actual opposing stock and exact value
## before calling this typed entry. No currency owner is touched.
func can_barter_material(give:String,give_units:int,take:String,take_units:int,serial:int,day:int,site:String)->bool:
	if not _ready() or not _trade_inflight.is_empty() or give==take or give_units<1 or give_units>24 or take_units<1 or take_units>24 or serial<1 or serial>4096 or day<0 or day>40000000 or clock!=day*24 or not catalog.has_resource(give) or not catalog.has_resource(take) or not _receipt_capacity_available(2):return false
	var n:=site.trim_prefix("BUILD-")
	if not site.begins_with("BUILD-") or n.length()!=8 or not n.is_valid_int() or int(n)<1 or site!="BUILD-%08d"%int(n):return false
	var give_id:="trade:barter-give:%08d:%s"%[serial,site]
	var take_id:="trade:barter-take:%08d:%s"%[serial,site]
	return _receipt_identity_available(give_id) and _receipt_identity_available(take_id) and available(give)>=give_units and available(take)<=MAX_STOCK-take_units

func commit_barter_material(give:String,give_units:int,take:String,take_units:int,serial:int,day:int,site:String)->bool:
	if not can_barter_material(give,give_units,take,take_units,serial,day,site):return false
	var debit:Dictionary={};debit[give]=give_units
	var credit:Dictionary={};credit[take]=take_units
	# Every check is complete before the first mutation; no callback or
	# intermediate escrow is exposed to a caller or a save.
	_subtract(debit);_add(credit)
	_reservations["trade:barter-give:%08d:%s"%[serial,site]]={"status":"consumed","requirements":debit,"hour":clock}
	_external["trade:barter-take:%08d:%s"%[serial,site]]={"resource":take,"quantity":take_units,"hour":clock}
	return true

# One synchronous, exact typed hardware debit. No intermediate held lot,
# incomplete receipt or generic reservation namespace may authorize power.
# The commissioned service binds the checked physical route into the ID.
func commit_power_hardware(requirements:Dictionary,receipt_id:String)->bool:
	if not _ready() or clock%24!=0 or not _receipt_capacity_available() or not _receipt_identity_available(receipt_id):return _fail("Power commissioning boundary or receipt unavailable")
	var parts:=receipt_id.split(":")
	if parts.size()!=3 or parts[0]!="power-commission" or not parts[1].begins_with("BUILD-") or parts[2].length()!=64:return _fail("Invalid power commissioning receipt identity")
	var serial:=parts[1].trim_prefix("BUILD-")
	if serial.length()!=8 or not serial.is_valid_int() or int(serial)<1 or parts[1]!="BUILD-%08d"%int(serial):return _fail("Invalid power feeder identity")
	for digit in parts[2]:
		if digit not in "0123456789abcdef":return _fail("Invalid power route digest")
	if not _valid_units(requirements) or requirements.size()!=4 or not _whole(requirements.get("solar_cell"),8,8) or not _whole(requirements.get("transformer_core"),2,2) or not _whole(requirements.get("electric_motor"),1,1) or not _whole(requirements.get("insulated_cable"),2,37):return _fail("Invalid exact power equipment bill")
	for resource in requirements:
		if available(resource)<int(requirements[resource]):return _fail("Insufficient owned "+str(resource))
	_subtract(requirements)
	_reservations[receipt_id]={"status":"consumed","requirements":_normalized(requirements),"hour":clock}
	return true

# An in-service feeder repair uses the ordinary construction escrow once.
# Independent typed completion evidence is written into that same receipt;
# no second bill, free hardware, or separate stock credit is created.
func _power_repair_identity(id:String)->bool:
	var fields:=id.split(":")
	if fields.size()!=4 or fields[0]!="build" or fields[2]!="repair" or not fields[1].begins_with("BUILD-"):return false
	var number:=fields[1].trim_prefix("BUILD-")
	return number.length()==8 and number.is_valid_int() and int(number)>0 and fields[1]=="BUILD-%08d"%int(number) and fields[3].is_valid_int() and str(int(fields[3]))==fields[3] and int(fields[3])>=1 and int(fields[3])<=4096

func _power_repair_commission(id:String,records:Dictionary,hour:int)->bool:
	if not id.begins_with("power-commission:"):return false
	var row:Variant=records.get(id,{})
	return row is Dictionary and row.get("status")=="consumed" and _whole(row.get("hour"),0,hour)

func reserve_power_repair(requirements:Dictionary,id:String,commission:String)->bool:
	if not _ready() or clock%24!=0 or not _power_repair_identity(id) or not _power_repair_commission(commission,_reservations,clock):return _fail("Invalid paid feeder repair boundary")
	if not _reserve(requirements,id):return false
	_reservations[id]["power_repair"]={"commission":commission,"completed_hour":-1}
	return true

func consume_power_repair(id:String,commission:String)->bool:
	if not _ready() or clock%24!=0 or not _power_repair_identity(id):return _fail("Invalid paid feeder repair completion boundary")
	var row:Dictionary=_reservations.get(id,{})
	var evidence:Dictionary=row.get("power_repair",{})
	if row.get("status")!="reserved" or evidence.get("commission")!=commission or evidence.get("completed_hour")!=-1 or int(row.get("hour",clock))>=clock or not _power_repair_commission(commission,_reservations,int(row.hour)):return _fail("Invalid exact feeder repair escrow")
	if not _consume(id):return false
	_reservations[id].power_repair.completed_hour=clock
	return true

func reserve_inputs(requirements:Dictionary,receipt_id:String)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if receipt_id.begins_with("production:") or receipt_id.begins_with("market-release:") or receipt_id.begins_with("trade:") or receipt_id.begins_with("power-commission:"):return _fail("Private production receipt namespace")
	return _reserve(requirements,receipt_id)

func _reserve(requirements:Dictionary,receipt_id:String)->bool:
	if not _receipt_identity_available(receipt_id):return _fail("Duplicate or invalid stock receipt")
	if not _receipt_capacity_available():return _fail("Production receipt limit reached; existing stock history must be preserved")
	if not _valid_units(requirements):return _fail("Invalid stock requirements")
	for id in requirements:
		if available(id)<int(requirements[id]):return _fail("Insufficient "+id)
	_subtract(requirements)
	_reservations[receipt_id]={"status":"reserved","requirements":_normalized(requirements),"hour":clock}
	_adjust_reserved(requirements,1)
	return true

# Named construction delivery owns only already available stock and exact
# unlocked storage lots offered by the storage owner. Releasing whole cache
# lots and reserving the precise delivered quantity is atomic; unused lot
# surplus becomes common available stock. Never creates an external credit.
func reserve_construction_delivery(id:String,requirements:Dictionary,cache_sources:Dictionary)->bool:
	if not _ready() or not _construction_delivery_identity(id) or not _receipt_available(id) or not _valid_units(requirements) or cache_sources.size()>64:return false
	var released:Dictionary={};var carried:Dictionary={}
	for source in cache_sources:
		var row:Dictionary=_reservations.get(source,{})
		if not source is String or not source.begins_with("cache:") or row.get("status")!="reserved" or row.requirements.size()!=1:return false
		var resource:String=row.requirements.keys()[0]
		var n:int=int(row.requirements[resource])
		var used:Variant=cache_sources[source]
		if not _whole(used,1,n) or not requirements.has(resource):return false
		released[resource]=int(released.get(resource,0))+n
		carried[resource]=int(carried.get(resource,0))+int(used)
	for resource in requirements:
		var n:=int(requirements[resource])
		var source_units:=int(carried.get(resource,0))
		if source_units>n or available(resource)<n-source_units or available(resource)+int(released.get(resource,0))-n>MAX_STOCK:return false
	for source in cache_sources:
		_reservations[source].status="released"
		_adjust_reserved(_reservations[source].requirements,-1)
	_add(released)
	_subtract(requirements)
	_reservations[id]={"status":"reserved","requirements":_normalized(requirements),"hour":clock}
	_adjust_reserved(requirements,1)
	return true

func _construction_delivery_identity(id:String)->bool:
	var fields:=id.split(":")
	return fields.size()==6 and fields[0]=="build" and fields[1].begins_with("BUILD-") and fields[2]=="stage" and fields[3].is_valid_int() and int(fields[3])>=0 and fields[4]=="delivery" and fields[5].is_valid_int() and int(fields[5])>0

# Exact aggregate escrow preserves the historical stage receipt contract.
# Released partial receipts become immutable history; their ownership
# transfers atomically without touching available inventory.
func merge_construction_deliveries(stage_receipt:String,lots:Array,requirements:Dictionary)->bool:
	if not _ready() or not stage_receipt.begins_with("build:") or stage_receipt.split(":").size()!=4 or not _receipt_available(stage_receipt) or not _valid_units(requirements) or lots.is_empty() or lots.size()>2048:return false
	var total:Dictionary={};var seen:Dictionary={}
	for id in lots:
		var row:Dictionary=_reservations.get(id,{})
		if not id is String or not id.begins_with(stage_receipt+":delivery:") or not _construction_delivery_identity(id) or seen.has(id) or row.get("status")!="reserved":return false
		seen[id]=true
		_sum_into(total,row.requirements,1)
	if _normalized(total)!=_normalized(requirements):return false
	for id in lots:_reservations[id].status="released"
	_reservations[stage_receipt]={"status":"reserved","requirements":_normalized(requirements),"hour":clock}
	_economy_revision+=1
	return true

# Cancellation of a partially materialized stage is one bounded operation,
# with no partial state change on an overflow or duplicate/invalid lot.
func cancel_construction_deliveries(stage_receipt:String,lots:Array)->bool:
	if not _ready() or lots.is_empty() or lots.size()>2048:return false
	var total:Dictionary={};var seen:Dictionary={}
	for id in lots:
		var row:Dictionary=_reservations.get(id,{})
		if not id is String or not id.begins_with(stage_receipt+":delivery:") or not _construction_delivery_identity(id) or seen.has(id) or row.get("status")!="reserved":return false
		seen[id]=true
		_sum_into(total,row.requirements,1)
	if not _credit_fits(total):return false
	for id in lots:_reservations[id].status="released"
	_add(total);_adjust_reserved(total,-1)
	return true

func consume_reservation(receipt_id:String)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if receipt_id.begins_with("production:") or receipt_id.begins_with("market-release:") or receipt_id.begins_with("trade:") or receipt_id.begins_with("power-commission:") or _reservations.get(receipt_id,{}).has("power_repair"):return _fail("Private production receipt")
	return _consume(receipt_id)
func _consume(receipt_id:String)->bool:
	if not _reservations.has(receipt_id) or _reservations[receipt_id].status!="reserved":return _fail("Reservation unavailable")
	_adjust_reserved(_reservations[receipt_id].requirements,-1)
	_reservations[receipt_id].status="consumed";_economy_revision+=1;return true

func release_reservation(receipt_id:String)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if receipt_id.begins_with("production:") or receipt_id.begins_with("market-release:") or receipt_id.begins_with("trade:") or receipt_id.begins_with("power-commission:") or _reservations.get(receipt_id,{}).has("power_repair"):return _fail("Private production receipt")
	return _release(receipt_id)
func _release(receipt_id:String)->bool:
	if not _reservations.has(receipt_id) or _reservations[receipt_id].status!="reserved":return _fail("Reservation unavailable")
	var req:Dictionary=_reservations[receipt_id].requirements
	if not _credit_fits(req):return _fail("No room to release stock; reservation retained")
	_add(req);_adjust_reserved(req,-1);_reservations[receipt_id].status="released";return true

## Exact finite cache transfer for communal market distribution. Mark the
## old held lot and an immutable evidence receipt released together. The
## latter records the actual distribution hour but adds no stock itself.
func release_market_lots(transfers:Dictionary)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if transfers.is_empty() or transfers.size()>30 or clock%24!=0 or not _receipt_capacity_available(transfers.size()+1):return _fail("Invalid market batch or receipt capacity")
	var requirements:Dictionary={};var markers:Dictionary={}
	for source in transfers:
		if not source is String or not source.begins_with("cache:") or not _reservations.has(source) or _reservations[source].status!="reserved":return _fail("Unavailable market lot")
		var marker:Variant=transfers[source]
		if not marker is String or not marker.begins_with("market-release:") or not marker.ends_with(":"+source) or markers.has(marker) or not _receipt_identity_available(marker):return _fail("Invalid or duplicate market evidence")
		var fields:=str(marker).split(":")
		if fields.size()!=6 or fields[1]!=str(int(clock/24)) or fields[2].is_empty() or fields[3]!="cache" or not fields[5].is_valid_int() or int(fields[5])<=0:return _fail("Invalid market evidence day or lot")
		markers[marker]=true
		var req:Dictionary=_reservations[source].requirements
		if not _valid_units(req) or req.size()!=1:return _fail("Invalid market lot requirements")
		for id in req:requirements[id]=int(requirements.get(id,0))+int(req[id])
	if not _credit_fits(requirements):return _fail("No available stock room for market lot")
	_add(requirements);_adjust_reserved(requirements,-1)
	for source in transfers:
		var req:Dictionary=_reservations[source].requirements
		_reservations[source].status="released"
		_reservations[transfers[source]]={"status":"released","requirements":req.duplicate(true),"hour":clock}
	_economy_revision+=1
	return true

## Internal local logistics transaction. Preserve immutable typed receipt
## history and available inventory; atomically change reserved ownership.
## No public command invokes this, and production/building/cultivation
## namespaces cannot be involved.
func relocate_local_cargo(source_receipt:String,destination_receipt:String)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	var source_cache:=source_receipt.begins_with("cache:")
	var dest_cache:=destination_receipt.begins_with("cache:")
	if not ((source_cache and destination_receipt.begins_with("haul:cargo:")) or (source_receipt.begins_with("haul:cargo:") and dest_cache)):return _fail("Invalid local cargo transfer namespace")
	if not _receipt_available(destination_receipt) or not _reservations.has(source_receipt) or _reservations[source_receipt].status!="reserved":return _fail("Invalid, unavailable or duplicate cargo receipt")
	var req:Dictionary=_reservations[source_receipt].requirements
	if not _valid_units(req) or req.size()!=1:return _fail("Cargo must be an exact single-resource owned lot")
	_reservations[source_receipt].status="released"
	_reservations[destination_receipt]={"status":"reserved","requirements":req.duplicate(true),"hour":clock}
	_economy_revision+=1
	return true

## Reconcile a real regional cargo reservation atomically into its
## surviving destination cache lot and immutable consumed spoilage receipt.
## Available inventory remains unchanged; no charge can be applied twice.
func settle_regional_cargo(source_receipt:String,destination_receipt:String,loss_receipt:String,lost:int)->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if not source_receipt.begins_with("haul:cargo:") or not _reservations.has(source_receipt) or _reservations[source_receipt].status!="reserved":return _fail("Invalid or unavailable regional cargo receipt")
	var req:Dictionary=_reservations[source_receipt].requirements
	if not _valid_units(req) or req.size()!=1:return _fail("Regional cargo requires an exact single-resource lot")
	var resource:String=req.keys()[0]
	var total:int=int(req[resource])
	if lost<0 or lost>total:return _fail("Invalid cargo spoilage quantity")
	var delivered:=total-lost
	if (delivered>0 and (not destination_receipt.begins_with("cache:") or not _receipt_identity_available(destination_receipt))) or (delivered==0 and not destination_receipt.is_empty()):return _fail("Invalid or duplicate regional destination receipt")
	if (lost>0 and (loss_receipt!="haul:loss:"+source_receipt.trim_prefix("haul:cargo:") or not _receipt_identity_available(loss_receipt))) or (lost==0 and not loss_receipt.is_empty()):return _fail("Invalid or duplicate regional spoilage receipt")
	var required:=(1 if delivered>0 else 0)+(1 if lost>0 else 0)
	if not _receipt_capacity_available(required):return _fail("Production receipt limit reached; regional cargo retained")
	_reservations[source_receipt].status="released"
	if delivered>0:_reservations[destination_receipt]={"status":"reserved","requirements":{resource:delivered},"hour":clock}
	if lost>0:
		_reservations[loss_receipt]={"status":"consumed","requirements":{resource:lost},"hour":clock}
		_adjust_reserved({resource:lost},-1)
	_economy_revision+=1;return true

func quote(recipe_id:String,workstation:String,techs:Array,era:String,workers:int=1,station_instance:String="")->Dictionary:
	var r:=recipe(recipe_id);var reasons:Array[String]=[];var missing:Dictionary={}
	if r.is_empty():return {"ready":false,"reasons":["Unknown recipe"],"missing":{}}
	if not catalog.era_allows(era,r.era):reasons.append("Requires "+r.era)
	if r.tech not in techs:reasons.append("Requires "+str(r.tech))
	if r.workstation!=workstation:reasons.append("Requires "+str(catalog.workstation(r.workstation).get("name",r.workstation)))
	if workers<1 or workers>int(r.max_workers):reasons.append("Worker count outside supported capacity")
	var station:=station_instance if not station_instance.is_empty() else workstation
	if _station_locks.has(station):reasons.append("Workstation occupied")
	if _pending:reasons.append("Wait until current simulation hour completes")
	for id in r.inputs:
		var n:=int(r.inputs[id])-available(id)
		if n>0:missing[id]=n
	if not missing.is_empty():reasons.append("Insufficient resources")
	return {"ready":reasons.is_empty(),"reasons":reasons,"missing":missing,"recipe":r}

func aromatic_space(site:String)->Dictionary:
	return Aromatic.occupancy(_jobs,site)

func start(recipe_id:String,job_id:String,workstation:String,techs:Array,workers:int=1,era:String="Stone Age",station_instance:String="")->bool:
	if not _ready():return _fail("Invalid catalog or unfinished simulation hour")
	if not _id_ok(job_id) or job_id.length()>140 or _jobs.has(job_id) or _jobs.size()>=MAX_JOBS or _active.size()>=MAX_ACTIVE:return _fail("Duplicate or invalid job ID or job cap")
	var q:=quote(recipe_id,workstation,techs,era,workers,station_instance)
	if not q.ready:return _fail("; ".join(q.reasons))
	var instance:=station_instance if not station_instance.is_empty() else workstation
	if not _id_ok(instance):return _fail("Invalid workstation instance")
	var r:Dictionary=q.recipe
	var receipt_id:="production:"+job_id
	if Aromatic.applies(r,job_id,instance) and aromatic_space(instance).free<=0:return _fail("Sealed process storage full")
	if not _reserve(Aromatic.bill(r,job_id,instance),receipt_id):return false
	_jobs[job_id]={"id":job_id,"recipe_id":recipe_id,"station_type":workstation,"station_instance":instance,"workers":workers,"status":"running","elapsed_hours":0,"labor_done":0,"reservation_id":receipt_id,"started_at":clock,"completed_at":-1,"era":era,"technology":r.tech}
	_index_workshop_job(job_id)
	_active.insert(_active.bsearch(job_id),job_id);_station_locks[instance]=job_id
	return true

func set_workers(job_id:String,workers:int)->bool:
	if not _ready() or not _jobs.has(job_id) or _jobs[job_id].status not in ["running","blocked_output"]:return _fail("Job unavailable")
	var r:=recipe(_jobs[job_id].recipe_id)
	if workers<0 or workers>int(r.max_workers):return _fail("Worker count outside supported capacity")
	if int(_jobs[job_id].workers)!=workers:_economy_revision+=1
	_jobs[job_id].workers=workers;return true

func cancel(job_id:String)->bool:
	if not _ready() or not _jobs.has(job_id) or _jobs[job_id].status not in ["running","blocked_output"]:return _fail("Job unavailable")
	var j:Dictionary=_jobs[job_id]
	if Aromatic.applies(recipe(j.recipe_id),job_id,j.station_instance) and int(j.elapsed_hours)>0:return _fail("This heated batch must finish before its vessel is sealed")
	if not _release(j.reservation_id):return false
	j.status="cancelled";j.completed_at=clock
	_active.erase(job_id);_station_locks.erase(j.station_instance)
	return true

# V2 named daily labor authorization. It does not alter the requested
# worker count or produce any stock; it only limits actual work at each hour.
var _named_workday:int=-1
var _named_worker_caps:Dictionary={}
func set_named_workday(day:int,caps:Dictionary)->bool:
	if day<0 or day>40000000 or caps.size()>MAX_ACTIVE:return false
	for id in caps:
		if not _jobs.has(id) or not _whole(caps[id],0,100):return false
	_named_workday=day;_named_worker_caps=caps.duplicate()
	return true
# Session-only electricity authorization, reconstructed before each live
# workday. Standalone catalog/exhaustive recipe owners retain old behavior.
var _electricity_gate:=false
var _electric_workday:=-1
var _electric_job:=""
func enable_electricity_gate()->void:_electricity_gate=true
func named_workday_workers(day:int,id:String)->int:
	return int(_named_worker_caps.get(id,0)) if _named_workday==day else 0
func set_electric_workday(day:int,id:String)->bool:
	if not _electricity_gate or day<1 or day>40000000:return false
	if not id.is_empty():
		var row:Dictionary=_jobs.get(id,{})
		if row.get("station_type") not in ["BLD-000139","BLD-000159"] or not id.begins_with("BUILDJOB-"):return false
	_electric_workday=day;_electric_job=id;return true
func _work(id:String,at:int)->void:
	var j:Dictionary=_jobs[id];var r:=recipe(j.recipe_id)
	var workers:=int(j.workers)
	if j.station_type==Aromatic.STATION and id.begins_with("BUILDJOB-") and ceili(float(at)/24.0)!=_named_workday:workers=0
	if ceili(float(at)/24.0)==_named_workday:workers=mini(workers,int(_named_worker_caps.get(id,0)))
	if _electricity_gate and j.station_type in ["BLD-000139","BLD-000159"] and id.begins_with("BUILDJOB-") and (ceili(float(at)/24.0)!=_electric_workday or id!=_electric_job):
		# A previously fully processed blocked-output job may release its own
		# held output once space is available, but gets no new labor or time.
		workers=0
	if workers>0:
		j.elapsed_hours=mini(int(r.min_hours),int(j.elapsed_hours)+1)
		j.labor_done=mini(int(r.labor_hours),int(j.labor_done)+workers)
	if int(j.elapsed_hours)<int(r.min_hours) or int(j.labor_done)<int(r.labor_hours):return
	if not _credit_fits(r.outputs):
		if j.status!="blocked_output":_economy_revision+=1
		j.status="blocked_output";return
	if not _consume(j.reservation_id):return
	_add(r.outputs)
	j.status="completed";j.completed_at=at
	_active.erase(id);_station_locks.erase(j.station_instance)

func advance_budget(target_tick:int,budget:int)->Dictionary:
	if not _trade_inflight.is_empty():return {"clock":clock,"work":0,"complete":false}
	if target_tick<clock or target_tick>1000000000 or (_pending and target_tick==clock) or budget<=0:return {"clock":clock,"work":0,"complete":target_tick==clock and not _pending}
	var work:=0;var cap:=mini(budget,MAX_WORK)
	while work<cap and (clock<target_tick or _pending):
		if not _pending:
			_pending_ids.assign(_active);_cursor=0;_pending=true
		if _cursor<_pending_ids.size():
			_work(_pending_ids[_cursor],clock+1);_cursor+=1;work+=1
		else:
			clock+=1;_pending=false;_cursor=0;_pending_ids.clear()
			if _active.is_empty():work+=1
	if _pending and _cursor==_pending_ids.size():
		clock+=1;_pending=false;_cursor=0;_pending_ids.clear()
	return {"clock":clock,"work":work,"complete":clock>=target_tick and not _pending}

func execute_command(command:Dictionary)->Dictionary:
	# Versioned game-facing command contract, no external stock grants.
	if command.get("api")!=API_VERSION:return {"ok":false,"error":"Unsupported command version"}
	var ok:=false
	match command.get("action"):
		"start":
			if command.get("recipe_id") is String and command.get("job_id") is String and command.get("station_type") is String and command.get("station_instance") is String and command.get("techs") is Array and command.get("era") is String and _whole(command.get("workers"),1,100):
				ok=start(command.recipe_id,command.job_id,command.station_type,command.techs,int(command.workers),command.era,command.station_instance)
		"cancel":
			if command.get("job_id") is String:ok=cancel(command.job_id)
		"workers":
			if command.get("job_id") is String and _whole(command.get("workers"),0,100):ok=set_workers(command.job_id,int(command.workers))
		_:return {"ok":false,"error":"Unknown command"}
	return {"ok":ok,"error":"" if ok else (last_error if not last_error.is_empty() else "Malformed command")}

func station_busy(instance_id:String)->bool:return _station_locks.has(instance_id)
# Existing one-station lock index; no active-job list allocation for feeder UI.
func active_job_at_station(instance_id:String)->Dictionary:return job(str(_station_locks.get(instance_id,"")))
func reservations_snapshot()->Dictionary:return _reservations.duplicate(true)

func snapshot()->Dictionary:
	if not _trade_inflight.is_empty():return {}
	return {"schema":SCHEMA,"api":API_VERSION,"catalog_digest":catalog.digest,"clock_unit":"game_hour","clock":clock,"inventory":_inventory.duplicate(true),"external":_external.duplicate(true),"reservations":_reservations.duplicate(true),"jobs":_jobs.duplicate(true),"pending":_pending,"pending_ids":_pending_ids.duplicate(),"cursor":_cursor}

func _sum_into(total:Dictionary,req:Dictionary,sign_value:int)->void:
	for id in req:total[id]=int(total.get(id,0))+int(req[id])*sign_value

func _without_zero(rows:Dictionary)->Dictionary:
	var result:Dictionary={}
	for k in rows:
		if int(rows[k])!=0:result[k]=int(rows[k])
	return result

func audit()->Dictionary:
	# Independent reconciliation of inventory against immutable typed receipts,
	# rather than comparing unlike resources as if physical mass.
	var expected:Dictionary={};var reserved:Dictionary={};var completed_count:=0;var loss:=0
	for receipt in _external.values():
		expected[receipt.resource]=int(expected.get(receipt.resource,0))+int(receipt.quantity)
	for receipt in _reservations.values():
		if receipt.status in ["reserved","consumed"]:_sum_into(expected,receipt.requirements,-1)
		if receipt.status=="reserved":_sum_into(reserved,receipt.requirements,1)
	for j in _jobs.values():
		if j.status=="completed":
			var r:=recipe(j.recipe_id)
			_sum_into(expected,r.outputs,1);loss+=int(r.loss_units);completed_count+=1
	return {"valid":_without_zero(expected)==_inventory and reserved==_reserved_units,"expected":_without_zero(expected),"reserved":reserved,"completed_jobs":completed_count,"recipe_stock_loss_units":loss,"unit":"abstract_stock_unit"}

func restore(s:Dictionary)->bool:
	if not _trade_inflight.is_empty():return _fail("Unfinished trade transaction")
	last_error=""
	if not catalog.valid or s.get("schema")!=SCHEMA or s.get("api")!=API_VERSION or (not s.get("catalog_digest") is String or not catalog.accepts_save_digest(s.catalog_digest)) or s.get("clock_unit")!="game_hour":return _fail("Incompatible production save contract or catalog")
	if not _whole(s.get("clock"),0,1000000000) or typeof(s.get("pending"))!=TYPE_BOOL:return _fail("Invalid clock")
	for key in ["inventory","external","reservations","jobs"]:
		if not s.get(key) is Dictionary:return _fail("Invalid save map: "+key)
	if not _valid_units(s.inventory,true) or s.external.size()+s.reservations.size()>MAX_RECEIPTS or s.jobs.size()>MAX_JOBS:return _fail("Invalid stock or record cap")
	# Additive resources must not be forged into an earlier catalog digest.
	for resource_id in s.inventory:
		if not catalog.save_resource_allowed(s.catalog_digest,resource_id):return _fail("Stock absent from saved catalog")
	var expected:Dictionary={};var held:Dictionary={};var active:Array[String]=[];var locks:Dictionary={};var used_job_receipts:Dictionary={}
	var vessels:Dictionary={}
	for id in s.external:
		var e=s.external[id]
		if not id is String or not _id_ok(id) or id.begins_with("production:") or s.reservations.has(id) or not e is Dictionary:return _fail("Invalid external receipt")
		if not e.get("resource") is String or not catalog.save_resource_allowed(s.catalog_digest,e.resource) or not _whole(e.get("quantity"),1,MAX_STOCK) or not _whole(e.get("hour"),0,int(s.clock)):return _fail("Invalid external quantity")
		expected[e.resource]=int(expected.get(e.resource,0))+int(e.quantity)
	for id in s.reservations:
		var r=s.reservations[id]
		if not id is String or not _id_ok(id) or not r is Dictionary or r.get("status") not in ["reserved","consumed","released"] or not _valid_units(r.get("requirements")) or not _whole(r.get("hour"),0,int(s.clock)):return _fail("Invalid reservation")
		if r.has("power_repair"):
			var ev=r.power_repair
			if not _power_repair_identity(id) or not ev is Dictionary or ev.size()!=2 or not ev.get("commission") is String or not _power_repair_commission(ev.commission,s.reservations,int(r.hour)) or int(r.hour)%24!=0:return _fail("Invalid feeder repair receipt")
			if r.status=="reserved":
				if ev.get("completed_hour")!=-1:return _fail("Pending feeder repair claims completion")
			elif r.status!="consumed" or not _whole(ev.get("completed_hour"),int(r.hour)+24,int(s.clock)) or int(ev.completed_hour)%24!=0:return _fail("Invalid feeder repair completion")
		for resource_id in r.requirements:
			if not catalog.save_resource_allowed(s.catalog_digest,resource_id):return _fail("Reservation stock absent from saved catalog")
		if r.status in ["reserved","consumed"]:_sum_into(expected,r.requirements,-1)
		if r.status=="reserved":_sum_into(held,r.requirements,1)
	var max_completion:int=int(s.clock)+(1 if s.pending else 0)
	for id in s.jobs:
		var j=s.jobs[id]
		if not id is String or not _id_ok(id) or id.length()>140 or not j is Dictionary or j.get("id")!=id or not j.get("recipe_id") is String:return _fail("Invalid job identity")
		var r:=recipe(j.recipe_id)
		if r.is_empty() or not catalog.save_recipe_allowed(s.catalog_digest,j.recipe_id) or j.get("station_type")!=r.workstation or not j.get("station_instance") is String or not _id_ok(j.station_instance) or j.get("technology")!=r.tech or not j.get("era") is String or not catalog.era_allows(j.era,r.era):return _fail("Invalid job requirements")
		if j.get("status") not in ["running","blocked_output","completed","cancelled"] or not _whole(j.get("workers"),0,int(r.max_workers)) or not _whole(j.get("elapsed_hours"),0,int(r.min_hours)) or not _whole(j.get("labor_done"),0,int(r.labor_hours)) or not _whole(j.get("started_at"),0,int(s.clock)) or not _whole(j.get("completed_at"),-1,max_completion):return _fail("Invalid job progress")
		if int(j.elapsed_hours)>max_completion-int(j.started_at) or int(j.labor_done)>(max_completion-int(j.started_at))*int(r.max_workers):return _fail("Impossible job progress")
		var receipt_id:String="production:"+str(id)
		if j.get("reservation_id")!=receipt_id or not s.reservations.has(receipt_id) or used_job_receipts.has(receipt_id):return _fail("Missing job reservation")
		used_job_receipts[receipt_id]=true
		var receipt:Dictionary=s.reservations[receipt_id]
		if Aromatic.applies(r,id,j.station_instance):
			if j.status=="cancelled" and int(j.elapsed_hours)>0:return _fail("Heated batch cancellation")
			if j.status!="cancelled":
				vessels[j.station_instance]=int(vessels.get(j.station_instance,0))+1
				if vessels[j.station_instance]>Aromatic.MAX_VESSELS:return _fail("Sealed vessel capacity")
		if _normalized(receipt.requirements)!=_normalized(Aromatic.bill(r,id,j.station_instance)) or int(receipt.hour)!=int(j.started_at):return _fail("Mismatched recipe escrow")
		if j.status in ["running","blocked_output"]:
			if receipt.status!="reserved" or j.completed_at!=-1 or locks.has(j.station_instance):return _fail("Invalid active job escrow or lock")
			if j.status=="blocked_output" and (j.elapsed_hours!=r.min_hours or j.labor_done!=r.labor_hours):return _fail("Invalid blocked production")
			active.append(id);locks[j.station_instance]=id
		elif j.status=="completed":
			if receipt.status!="consumed" or int(j.completed_at)<int(j.started_at) or int(j.completed_at)-int(j.started_at)<int(r.min_hours) or j.elapsed_hours!=r.min_hours or j.labor_done!=r.labor_hours:return _fail("Invalid completed job")
			_sum_into(expected,r.outputs,1)
		else:
			if receipt.status!="released" or int(j.completed_at)<int(j.started_at):return _fail("Invalid cancelled job")
	for id in s.reservations:
		if str(id).begins_with("production:") and not used_job_receipts.has(id):return _fail("Orphan production receipt")
	if active.size()>MAX_ACTIVE:return _fail("Active job limit")
	active.sort()
	if not s.get("pending_ids") is Array or not _whole(s.get("cursor"),0,s.pending_ids.size()) or s.pending_ids.size()>MAX_ACTIVE:return _fail("Invalid pending queue")
	var pending_list:Array=s.pending_ids
	if s.pending:
		if pending_list.is_empty() or int(s.cursor)>=pending_list.size():return _fail("Invalid partial hour cursor")
		var seen:Dictionary={}
		var previous:=""
		for i in range(pending_list.size()):
			var id=pending_list[i]
			if not id is String or not s.jobs.has(id) or seen.has(id) or (i>0 and id<previous):return _fail("Invalid pending job ordering")
			if i>=int(s.cursor) and id not in active:return _fail("Inactive unprocessed job")
			if id not in active and (s.jobs[id].status!="completed" or s.jobs[id].completed_at!=max_completion):return _fail("Invalid completed pending job")
			seen[id]=true;previous=id
		for id in active:
			if not seen.has(id):return _fail("Missing active pending job")
	else:
		if not pending_list.is_empty() or s.cursor!=0:return _fail("Unexpected pending work")
	for id in expected:
		if int(expected[id])<0 or int(expected[id])>MAX_STOCK:return _fail("Unconserved or overflowing stock")
	if _without_zero(expected)!=_normalized(s.inventory):return _fail("Stock conservation failed")
	# Atomic replacement only after all validation and typed normalization.
	_inventory=_normalized(s.inventory);_external=s.external.duplicate(true);_reservations=s.reservations.duplicate(true);_jobs=s.jobs.duplicate(true)
	_reserved_units=held
	for id in _external:
		for k in ["quantity","hour"]:_external[id][k]=int(_external[id][k])
	for id in _reservations:
		_reservations[id].hour=int(_reservations[id].hour)
		_reservations[id].requirements=_normalized(_reservations[id].requirements)
		if _reservations[id].has("power_repair"):_reservations[id].power_repair.completed_hour=int(_reservations[id].power_repair.completed_hour)
	_workshop_recent_ids.clear();_workshop_job_count=0
	for id in _jobs:
		for k in ["workers","elapsed_hours","labor_done","started_at","completed_at"]:_jobs[id][k]=int(_jobs[id][k])
		_index_workshop_job(str(id))
	_active=active;_station_locks=locks;clock=int(s.clock);_pending=bool(s.pending);_pending_ids.assign(pending_list);_cursor=int(s.cursor)
	_named_workday=-1;_named_worker_caps={};_trade_inflight={}
	_economy_revision+=1
	return true

## A bounded presentation protocol; never expose escrow IDs, receipts, or full
## historical job records to the workshop UI.
const VIEW_VERSION:=1
const VIEW_MAX_STOCK:=30
const VIEW_MAX_JOBS:=24

func workshop_stock_view(query:String="",limit:int=VIEW_MAX_STOCK)->Dictionary:
	if not catalog.valid or limit<0 or limit>VIEW_MAX_STOCK:return {"ok":false}
	var needle:=query.strip_edges().to_lower()
	var keys:Array=_inventory.keys();keys.sort()
	var rows:Array[Dictionary]=[]
	var matches:=0
	for id in keys:
		var label:=catalog.resource_name(id)
		if not needle.is_empty() and needle not in str(id).to_lower() and needle not in label.to_lower():continue
		matches+=1
		if rows.size()<limit:rows.append({"id":str(id),"name":label,"units":int(_inventory[id])})
	return {"ok":true,"version":VIEW_VERSION,"rows":rows,"matches":matches}

func _workshop_job_row(id:String)->Dictionary:
	var j:Dictionary=_jobs[id]
	return {"id":id,"recipe_id":str(j.recipe_id),"status":str(j.status),"elapsed_hours":int(j.elapsed_hours),"labor_done":int(j.labor_done),"workers":int(j.workers)}

func _index_workshop_job(id:String)->void:
	if not id.begins_with("BUILDJOB-"):return
	_workshop_job_count+=1
	if _workshop_recent_ids.size()==VIEW_MAX_JOBS:
		if id<_workshop_recent_ids[0]:return
		_workshop_recent_ids.pop_front()
	_workshop_recent_ids.insert(_workshop_recent_ids.bsearch(id),id)

func workshop_jobs_view(limit:int=VIEW_MAX_JOBS)->Dictionary:
	if not catalog.valid or limit<0 or limit>VIEW_MAX_JOBS:return {"ok":false}
	var rows:Array[Dictionary]=[]
	# Fresh live fields, newest lexical IDs first; no historical scan.
	for i in mini(limit,_workshop_recent_ids.size()):
		rows.append(_workshop_job_row(_workshop_recent_ids[_workshop_recent_ids.size()-1-i]))
	return {"ok":true,"version":VIEW_VERSION,"rows":rows,"matches":_workshop_job_count}

func workshop_job_view(id:String)->Dictionary:
	if not catalog.valid or not id.begins_with("BUILDJOB-") or not _jobs.has(id):return {"ok":false}
	return {"ok":true,"version":VIEW_VERSION,"row":_workshop_job_row(id)}

## Internal persistence cross-validation, not player presentation. Copy only
## stable ID order and one scalar job reference at a time; no full history or
## private escrow ledger needs to be resident in the secondary validator.
func validation_job_ids()->Array:
	return _jobs.keys()

# Internal owner-proof queries. These inspect authority in place, never
# copy every unrelated historical row or expose mutable ledger references.
func validation_job_ids_matching(prefix:String,station_type:String,recipe_id:String)->Array[String]:
	var ids:Array[String]=[]
	for id:String in _jobs:
		var row:Dictionary=_jobs[id]
		if id.begins_with(prefix) and row.station_type==station_type and row.recipe_id==recipe_id:ids.append(id)
	return ids

# Detached evidence for existing pure save validators. The validator
# still receives every matching ID (including foreign-seed orphans) and
# exact row values; unrelated owner records are deliberately not copied.
func validation_external_snapshot(prefix:String)->Dictionary:
	var rows:Dictionary={}
	for id:String in _external:
		if id.begins_with(prefix):rows[id]=_external[id].duplicate(true)
	return {"clock":clock,"external":rows}

func validation_external_ids_matching(prefix:String)->Array[String]:
	var ids:Array[String]=[]
	for id:String in _external:
		if id.begins_with(prefix):ids.append(id)
	return ids

func validation_external_matches(id:String,resource:String,quantity:Variant,hour:Variant)->bool:
	if not _external.has(id):return false
	var row:Dictionary=_external[id]
	return row.resource==resource and row.quantity==quantity and row.hour==hour

func validation_job(id:String)->Dictionary:
	if not _jobs.has(id):return {}
	var j:Dictionary=_jobs[id]
	return {"id":str(j.id),"recipe_id":str(j.recipe_id),"station_type":str(j.station_type),"station_instance":str(j.station_instance),"status":str(j.status),"workers":int(j.workers),"started_at":int(j.started_at)}

func validation_reservation_ids()->Array:
	return _reservations.keys()

func validation_reservation_ids_matching(prefix:String)->Array[String]:
	var ids:Array[String]=[]
	for id:String in _reservations:
		if id.begins_with(prefix):ids.append(id)
	return ids

func jobs_snapshot()->Dictionary:return _jobs.duplicate(true)


func can_credit_external(id:String,quantity:int,receipt_id:String)->bool:
	if not catalog.valid or _pending or receipt_id.begins_with("production:") or receipt_id.begins_with("trade:") or receipt_id.begins_with("power-commission:") or not _receipt_available(receipt_id):return false
	return catalog.has_resource(id) and quantity>0 and quantity<=MAX_STOCK and available(id)<=MAX_STOCK-quantity


## Independent economy presentation protocol. Read-only, not another ledger.
## Index arrays are copied once per explicit modal refresh/revision, never per
## frame; entries are examined incrementally with exact revision checks.
func economy_revision()->int:return _economy_revision

func economy_index_snapshot()->Dictionary:
	if not catalog.valid or _pending:return {}
	return {"revision":_economy_revision,"hour":clock,"inventory":_inventory.duplicate(),"external":_external.keys(),"reservations":_reservations.keys(),"jobs":_jobs.keys()}

func economy_entry(kind:String,id:String,revision:int)->Dictionary:
	if _pending or revision!=_economy_revision or not _id_ok(id):return {}
	match kind:
		"external":
			if _external.has(id):
				var row:Dictionary=_external[id]
				return {"kind":"external","id":id,"hour":int(row.hour),"resource":str(row.resource),"units":int(row.quantity)}
		"reservations":
			if _reservations.has(id):
				var row:Dictionary=_reservations[id]
				return {"kind":"reservation","id":id,"hour":int(row.hour),"status":str(row.status),"requirements":row.requirements.duplicate()}
		"jobs":
			if _jobs.has(id):
				var row:Dictionary=_jobs[id]
				return {"kind":"job","id":id,"recipe_id":str(row.recipe_id),"station":str(row.station_instance),"status":str(row.status),"started_at":int(row.started_at),"completed_at":int(row.completed_at),"workers":int(row.workers)}
	return {}
