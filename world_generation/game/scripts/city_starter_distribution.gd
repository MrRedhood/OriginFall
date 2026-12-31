extends RefCounted
## The ordinary survival owner remains the sole ration consumer. A named
## willing idle adult releases whole already-owned market lots ONLY to fill
## the next authoritative ration deficit. No income, imported stock or food
## creation. The immutable receipt is a transfer witness, not a ration.
const Market=preload("res://game/scripts/city_starter_market.gd")
const PREFIX:="market-release:"
const MAX_HISTORY:=4096
const DAILY_UNITS:=30
const REACH_M:=160.0
var last_day:=0
var _history:Array=[]
var _world
var _stock
var _construction
var _camp
var _survival_ref:WeakRef
func _init(world,stock,construction,camp)->void:
	_world=world;_stock=stock;_construction=construction;_camp=camp
func synchronized(day:int)->bool:return last_day==day
func assignment(day:int)->String:
	if _history.is_empty() or int(_history.back().day)!=day:return ""
	return str(_history.back().worker)
func _whole(v:Variant,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(v)) and int(v)==float(v) and v>=lo and v<=hi
func _marker(day:int,worker:String,source:String)->String:return PREFIX+str(day)+":"+worker+":"+source
func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _site_ok(r:Dictionary)->bool:
	return Market.has(str(r.get("definition_id",""))) and _world.distance_m(_camp.point[0],_camp.point[1],float(r.lat),float(r.lon))<=REACH_M
func _food_kind(id:String,survival)->String:
	if id in survival._food_ids:return "food"
	if id in survival._water_ids:return "water"
	return ""
func view(site:String)->Dictionary:
	var today:Dictionary=_history.back() if not _history.is_empty() and int(_history.back().day)==last_day and _history.back().site==site else {}
	var survival=_survival_ref.get_ref() if _survival_ref!=null else null
	var worker:=str(today.get("worker",""))
	var worker_name:=str(survival.families.people.get(worker,{}).get("display_name",worker)) if survival!=null else worker
	var held:Dictionary={"food":0,"water":0};var locked:Dictionary={"food":0,"water":0}
	var deficit:Dictionary={"food":0,"water":0}
	var operational:bool=_site_ok(_construction.get_instance(site)) and _construction.is_operational(site)
	if survival!=null:
		var stock:Dictionary=survival.ration_reserve_view()
		deficit={"food":maxi(0,int(stock.population)-int(stock.food)),"water":maxi(0,int(stock.population)-int(stock.water))}
		var basket=_construction._basket_storage
		for id in basket.active.get(site,{}):
			var lot:Dictionary=basket.active[site][id];var kind:=_food_kind(str(lot.resource),survival)
			if kind.is_empty():continue
			held[kind]+=int(lot.units)
			if basket._haul_locks.has(id):locked[kind]+=int(lot.units)
	return {"day":last_day,"worker":worker,"worker_name":worker_name,"food":int(today.get("food",0)),"water":int(today.get("water",0)),"capacity_reached":_history.size()>=MAX_HISTORY,"held_food":held.food,"held_water":held.water,"locked_food":locked.food,"locked_water":locked.water,"deficit_food":deficit.food,"deficit_water":deficit.water,"operational":operational,"reserve_known":survival!=null}
func advance_day(day:int,survival,blocked:Array,_currency_active:bool)->Dictionary:
	_survival_ref=weakref(survival)
	if day==last_day:return {"ok":true,"worker":assignment(day)}
	if day!=last_day+1 or _construction.current_day()!=day or _construction.pending_work() or not survival.synchronized(day-1):return _fail("Market requires the next real ration boundary")
	# Communal ration duty remains available after currency research. No
	# extra fee, wage or merchant sale: physical obligations and accounting
	# stay independent, and survival retains the only ration debit.
	if _history.size()>=MAX_HISTORY:
		last_day=day;return {"ok":true,"worker":""}
	var stock:Dictionary=survival.ration_reserve_view()
	var deficit:Dictionary={"food":maxi(0,int(stock.population)-int(stock.food)),"water":maxi(0,int(stock.population)-int(stock.water))}
	if deficit.food+deficit.water==0:
		last_day=day;return {"ok":true,"worker":""}
	var workers:Array=survival.idle_search_ids(day,blocked)
	if workers.is_empty():
		last_day=day;return {"ok":true,"worker":""}
	var worker:String=workers[posmod(day,workers.size())]
	var basket=_construction._basket_storage
	# Iterate only nonempty owned cache sites, not the entire world/building list.
	var sites:Array=basket.active.keys();sites.sort()
	for site in sites:
		var r:Dictionary=_construction.get_instance(site)
		if not _site_ok(r) or not _construction.is_operational(site):continue
		var active:Dictionary=basket.active[site]
		var ids:Array=active.keys();ids.sort()
		var used:Dictionary={"food":0,"water":0}
		var transfers:Dictionary={}
		for source in ids:
			if basket._haul_locks.has(source):continue
			var lot:Dictionary=active[source]
			var kind:=_food_kind(str(lot.resource),survival);var n:=int(lot.units)
			if kind.is_empty() or n>int(deficit[kind])-int(used[kind]) or n+used.food+used.water>DAILY_UNITS:continue
			used[kind]+=n
			transfers[source]=_marker(day,worker,source)
		if transfers.is_empty():continue
		# Stock receipt pressure never discards ownership. User can still
		# release ordinary held lots manually when the audit capacity is full.
		if _stock.receipt_capacity_remaining()<transfers.size()+1:
			last_day=day;return {"ok":true,"worker":""}
		if not basket.release_market_batch(_stock,r,transfers):return _fail("Atomic market custody release refused: "+str(_stock.last_error))
		_history.append({"day":day,"worker":worker,"site":site,"food":used.food,"water":used.water,"lots":transfers.keys()})
		last_day=day
		return {"ok":true,"worker":worker}
	last_day=day;return {"ok":true,"worker":""}
func snapshot()->Dictionary:
	return {} if _history.is_empty() else {"schema":1,"history":_history.duplicate(true)}
func expected_receipts()->Array:
	var ids:Array=[]
	for row in _history:
		for source in row.lots:ids.append(_marker(int(row.day),str(row.worker),str(source)))
	return ids
func restore(raw:Variant,day:int,survival)->bool:
	_survival_ref=weakref(survival)
	if not raw is Dictionary:return false
	var actual:Array=_stock.validation_reservation_ids_matching(PREFIX)
	if raw.is_empty():
		if not actual.is_empty():return false
		last_day=day;_history.clear();return true
	if raw.size()!=2 or raw.get("schema")!=1 or not raw.get("history") is Array or raw.history.is_empty() or raw.history.size()>MAX_HISTORY:return false
	var prior:=0;var used_ids:Dictionary={};var seen_markers:Dictionary={};var accepted:Array=[]
	for row in raw.history:
		if not row is Dictionary or row.size()!=6 or not _whole(row.get("day"),prior+1,day) or not row.get("worker") is String or not row.get("site") is String or not row.get("lots") is Array or row.lots.is_empty() or row.lots.size()>DAILY_UNITS:return false
		var at:=int(row.day);var worker:String=row.worker;var building:Dictionary=_construction.get_instance(row.site)
		if not _site_ok(building) or not survival.states.has(worker) or not survival.families.people.has(worker) or int(survival.families.people[worker].joined_day)>=at or not survival.families.adult(worker,at):return false
		var died:=int(survival.states[worker].death_day)
		if died>=0 and died<at:return false
		# The real paid site must already have completed every stage.
		var last_stage:Dictionary=_stock.reservation("build:"+str(row.site)+":stage:"+str(Market.definition(Market.ID).stages.size()-1))
		if last_stage.get("status")!="consumed" or int(last_stage.hour)>24*at:return false
		var ration:Dictionary=_stock.reservation("survival:%s:%d"%[str(_world.world_seed),at])
		if ration.get("status")!="consumed" or int(ration.hour)!=at*24:return false
		var totals:Dictionary={"food":0,"water":0};var transferred:Dictionary={}
		for source in row.lots:
			if not source is String or not source.begins_with("cache:"+str(row.site)+":") or used_ids.has(source):return false
			var marker:=_marker(at,worker,source)
			var a:Dictionary=_stock.reservation(source);var b:Dictionary=_stock.reservation(marker)
			if a.get("status")!="released" or b.get("status")!="released" or int(a.hour)>24*at or int(b.hour)!=24*at or a.get("requirements")!=b.get("requirements") or a.requirements.size()!=1:return false
			var id:String=a.requirements.keys()[0];var n:int=int(a.requirements[id]);var kind:=_food_kind(id,survival)
			if kind.is_empty() or not Market.eligible(_stock,id) or n<1 or n>Market.LOT:return false
			totals[kind]+=n;transferred[id]=int(transferred.get(id,0))+n
			used_ids[source]=true;seen_markers[marker]=true
		if not _whole(row.get("food"),0,DAILY_UNITS) or not _whole(row.get("water"),0,DAILY_UNITS) or int(row.food)!=totals.food or int(row.water)!=totals.water or totals.food+totals.water>DAILY_UNITS:return false
		for id in transferred:
			if int(ration.requirements.get(id,0))<int(transferred[id]):return false
		accepted.append({"day":at,"worker":worker,"site":row.site,"food":totals.food,"water":totals.water,"lots":row.lots.duplicate()})
		prior=at
	if actual.size()!=seen_markers.size() or actual.any(func(id):return not seen_markers.has(id)):return false
	_history=accepted;last_day=day;return true
