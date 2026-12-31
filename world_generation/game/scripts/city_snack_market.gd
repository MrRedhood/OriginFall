extends RefCounted
## Optional settlement-owned prepared snack sales. Physical stock remains in
## production authority and coin in the one existing citizen money authority.
## No sale before currency, no business wealth, durable possessions or prices
## inferred from an asset. Only actual paid, stocked sales support merchant work.
const Shops=preload("res://game/scripts/city_snack_market_catalog.gd")
const SCHEMA:=1
const RESERVE_SCHEMA:=2
const MAX_RESERVE_DAYS:=30
const MAX_DAY:=40000000
const MAX_SALES:=16384
const MAX_DAILY:=32
const MAX_SHOPS:=8
const MAX_ABORTED:=1024
const REACH_M:=160.0
const SHOP_INTERVAL:=7
const ADULT_DAYS:=18*365
var _world
var _stock
var _owner
var _camp
var last_day:=0
var start_day:=0
var _history:Dictionary={}
var _aborted:Dictionary={}
var _sale_count:=0
var _ration_reserve_days:=1

func _init(world,production,construction,camp)->void:
	_world=world;_stock=production;_owner=construction;_camp=camp
func synchronized(day:int)->bool:return last_day==day
func _receipt(day:int)->String:return "market-retail:%s:%d"%[str(_world.world_seed),day]
func _sale_id(day:int,buyer:String)->String:return "market-sale:%s:%d:%s"%[str(_world.world_seed),day,buyer]
func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and v>=lo and v<=hi
func _roll(day:int,id:String,label:String)->int:return ("%s:market:%d:%s:%s"%[str(_world.world_seed),day,id,label]).sha256_text().left(8).hex_to_int()%1000
func _merchant_willing(id:String)->bool:return ("%s:career:%s:merchant"%[str(_world.world_seed),id]).sha256_text().left(8).hex_to_int()%1000>=250
func _reachable(b:Dictionary)->bool:
	if _camp==null or _camp.point.size()!=2 or b.is_empty():return false
	var d:float=_world.distance_m(float(_camp.point[0]),float(_camp.point[1]),float(b.lat),float(b.lon))
	return is_finite(d) and d<=REACH_M
func _adult(p:Dictionary,day:int)->bool:
	return int(p.joined_day)<day and day-int(p.birth_day)>=ADULT_DAYS and (int(p.death_day)<0 or int(p.death_day)>=day)
func _sites(techs:Array,era:String)->Array:
	var rows:Array=[]
	for b in _owner.list_instances():
		var id:=str(b.definition_id)
		if not Shops.has(id) or not _owner.is_operational(str(b.id)) or not _reachable(b):continue
		var d:Dictionary=_owner.definition(id)
		if d.is_empty() or "research."+Shops.gate(id) not in techs or not _stock.catalog.era_allows(era,str(d.era)):continue
		rows.append({"station":str(b.id),"definition_id":id,"capacity":Shops.capacity(id)})
	rows.sort_custom(func(a,b):return str(a.station)<str(b.station))
	return rows
func _requirements(rows:Array)->Dictionary:
	var out:Dictionary={}
	for r in rows:out[r.resource]=int(out.get(r.resource,0))+1
	return out
func _payments(rows:Array,day:int)->Array:
	var out:Array=[]
	for r in rows:out.append({"id":_sale_id(day,str(r.buyer)),"buyer":str(r.buyer),"amount":int(r.price),"day":day})
	return out
func sales_on_day(day:int)->Array:return _history.get(str(day),[]).duplicate(true)
func staff_assignments(day:int=-1)->Array:
	var rows:Array=_history.get(str(last_day if day<0 else day),[])
	var seen:Dictionary={};var out:Array=[]
	for r in rows:
		if seen.has(r.merchant):continue
		seen[r.merchant]=true
		out.append({"entity_id":str(r.merchant),"role":"merchant","station":str(r.station),"definition_id":str(r.definition_id)})
	return out
func lifetime_assignments(up_to:int=MAX_DAY)->Dictionary:
	# One row per actual merchant day, regardless of number of paid sales.
	var out:Dictionary={};var days:=_history.keys();days.sort_custom(func(a,b):return int(a)<int(b))
	for key in days:
		var day:=int(key)
		if day>up_to:continue
		for r in staff_assignments(day):
			var id:String=r.entity_id
			var history:Dictionary=out.get(id,{"days":0,"first":day,"last":day})
			history.days+=1;history.last=day;out[id]=history
	return out
func lifetime_participants(up_to:int=MAX_DAY)->Array:
	var out:Array=[]
	for key in _history:
		var day:=int(key)
		if day>up_to:continue
		for r in staff_assignments(day):out.append({"entity_id":r.entity_id,"day":day})
		for r in _history[key]:out.append({"entity_id":str(r.buyer),"day":day})
	return out
func benefits()->Dictionary:
	var out:Dictionary={}
	for r in _history.get(str(last_day),[]):out[r.buyer]=1
	return out
func expected_reservation_ids()->Dictionary:
	var out:Dictionary={}
	for key in _history:out[_receipt(int(key))]=true
	for key in _aborted:out[_receipt(int(key))]=true
	return out
func expected_money_receipts()->Dictionary:
	var out:Dictionary={}
	for key in _history:
		for payment in _payments(_history[key],int(key)):out[payment.id]=payment
	return out
func report_since(day:int)->Array:
	if last_day<=day:return []
	var rows:Array=_history.get(str(last_day),[])
	if rows.is_empty():return []
	var total:=0
	for r in rows:total+=int(r.price)
	return [{"key":"market-retail:%d"%last_day,"day":last_day,"kind":"event","text":"%d optional prepared-food purchases, %d OriginCoin returned to communal treasury."%[rows.size(),total]}]
## An opt-in policy, not new inventory. Existing ration allocation can
## still spend these units; only optional commercial meals are restricted.
func reserve_view(survival)->Dictionary:
	var people:int=int(survival.living_count()) if survival!=null else 0
	var food:int=int(survival.ration_food_available()) if survival!=null else 0
	var target:int=people*_ration_reserve_days
	return {"days":_ration_reserve_days,"target":target,"available":food,"surplus":maxi(0,food-target)}

func set_ration_reserve(days:Variant,day:int,money)->bool:
	if not _whole(days,1,MAX_RESERVE_DAYS) or last_day!=day or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending() or money==null or not money.active() or money.last_day!=day:return false
	_ration_reserve_days=int(days)
	return true

func view()->Dictionary:
	var rows:=sales_on_day(last_day);var total:=0
	for r in rows:total+=int(r.price)
	return {"day":last_day,"sales":rows,"staff":staff_assignments(),"total_sales":_sale_count,"coin_today":total,"stock_used_today":_requirements(rows),"ration_reserve_days":_ration_reserve_days,"scope":"Optional communal ready-food retail; protected essential rations and living costs, real existing wallets only."}

func advance_day(day:int,survival,techs:Array,era:String,occupied_ids:Array=[],care_patients:Array=[],careers=null,money=null)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or not survival.synchronized(day-1) or _owner.current_day()!=day or _owner.pending_work() or _stock.clock!=day*24 or _stock.is_tick_pending():return {"ok":false,"reason":"Retail requires completed stock and previous resident boundary."}
	if money==null or not money.active() or day%SHOP_INTERVAL!=0 or careers==null or _sale_count>=MAX_SALES or _aborted.size()>=MAX_ABORTED:
		last_day=day;return {"ok":true,"day":day,"events":[]}
	if money.last_day!=day-1 or not survival.has_method("ration_food_available"):return {"ok":false,"reason":"Retail awaits actual pre-payroll wallet and ration-stock owner."}
	var food_surplus:int=int(reserve_view(survival).surplus)
	var limit:=mini(MAX_DAILY,mini(MAX_VISITS_REMAINING(care_patients),mini(MAX_SALES-_sale_count,food_surplus)))
	if limit<=0:last_day=day;return {"ok":true,"day":day,"events":[]}
	var people:Dictionary={};var buyer_pool:Array=[];var balances:Dictionary={}
	for p in survival.all_residents():
		var id:=str(p.entity_id)
		if not _adult(p,day) or id in occupied_ids or id in care_patients:continue
		people[id]=p
		var wallet:Dictionary=money.profile(id)
		var available:=int(wallet.get("balance",0))-int(money.ADULT_COST)
		if available>0 and int(p.get("wellbeing",100))<99 and _roll(day,id,"shop")<550:buyer_pool.append(id);balances[id]=available
	buyer_pool.sort_custom(func(a,b):return _roll(day,str(a),"priority")<_roll(day,str(b),"priority") if _roll(day,str(a),"priority")!=_roll(day,str(b),"priority") else str(a)<str(b))
	var workers:Array=[]
	for p in survival.workforce_residents():
		if people.has(str(p.entity_id)) and _merchant_willing(str(p.entity_id)):workers.append(str(p.entity_id))
	workers.sort()
	if not careers.has_workday(day):workers=workers.slice(mini(int(_owner.workforce_snapshot().used),workers.size()))
	var rows:Array=[];var needed:Dictionary={};var staffed:=0
	for site in _sites(techs,era):
		if workers.is_empty() or buyer_pool.is_empty() or staffed>=MAX_SHOPS or limit==0:break
		var merchant:String=careers.choose(workers,"merchant")
		if merchant.is_empty() or merchant not in workers or not _merchant_willing(merchant):break
		var served:Array=[];var products:=Shops.products(site.definition_id)
		for buyer in buyer_pool:
			if served.size()>=int(site.capacity) or limit==0:break
			if buyer==merchant:continue
			var eligible:Array=[]
			for resource in products:
				if not _stock.catalog.has_resource(resource) or not _stock.catalog.era_allows(era,str(_stock.catalog.resource(resource).era)) or int(products[resource])>int(balances[buyer]) or _stock.available(resource)<=int(needed.get(resource,0)):continue
				eligible.append(resource)
			eligible.sort_custom(func(a,b):return _roll(day,str(buyer),str(a))<_roll(day,str(buyer),str(b)) if _roll(day,str(buyer),str(a))!=_roll(day,str(buyer),str(b)) else str(a)<str(b))
			if eligible.is_empty():continue
			var resource:String=eligible[0]
			rows.append({"buyer":str(buyer),"name":str(people[buyer].display_name),"merchant":merchant,"station":str(site.station),"definition_id":str(site.definition_id),"resource":resource,"price":int(products[resource]),"era":era})
			needed[resource]=int(needed.get(resource,0))+1;served.append(buyer);limit-=1
		if served.is_empty():continue
		staffed+=1;workers.erase(merchant);buyer_pool.erase(merchant)
		for buyer in served:buyer_pool.erase(buyer);workers.erase(buyer)
	if rows.is_empty():last_day=day;return {"ok":true,"day":day,"events":[]}
	var payments:=_payments(rows,day)
	# Deterministic synchronous two-owner commit. Money preflights the full
	# batch before any physical stock is reserved; each buyer appears once.
	# Failed stock admission does not charge any wallet. Defensive rollback
	# after unexpected payment/consume failure owns the released receipt.
	if not money.market_quote_batch(payments,day,survival):return {"ok":false,"reason":"Optional retail wallet batch preflight failed."}
	if not _stock.reserve_inputs(needed,_receipt(day)):return {"ok":false,"reason":"Optional retail stock reservation failed."}
	if not money.market_pay_batch(payments,day,survival):
		if not _stock.release_reservation(_receipt(day)):return {"ok":false,"reason":"Retail stock rollback failed."}
		_aborted[str(day)]=needed;last_day=day;return {"ok":true,"day":day,"events":[]}
	if not _stock.consume_reservation(_receipt(day)):
		if not money.market_rollback_batch(payments,day) or not _stock.release_reservation(_receipt(day)):return {"ok":false,"reason":"Retail transaction rollback failed."}
		_aborted[str(day)]=needed;last_day=day;return {"ok":true,"day":day,"events":[]}
	_history[str(day)]=rows;_sale_count+=rows.size();last_day=day
	return {"ok":true,"day":day,"events":report_since(day-1)}

static func MAX_VISITS_REMAINING(care_patients:Array)->int:return maxi(0,48-care_patients.size())
func snapshot()->Dictionary:
	var result:Dictionary={"schema":SCHEMA,"last_day":last_day,"start_day":start_day,"history":_history.duplicate(true),"aborted":_aborted.duplicate(true)}
	if _ration_reserve_days>1:
		result["schema"]=RESERVE_SCHEMA;result["ration_reserve_days"]=_ration_reserve_days
	return result

func restore(raw:Variant,completed_day:int,survival,production_data:Dictionary)->bool:
	if survival==null or not production_data.get("reservations") is Dictionary:return false
	if raw==null or (raw is Dictionary and raw.is_empty()):
		for id in production_data.reservations:
			if str(id).begins_with("market-retail:"):return false
		last_day=survival.last_day;start_day=last_day;_history={};_aborted={};_sale_count=0;_ration_reserve_days=1;return last_day>=maxi(0,completed_day-1) and last_day<=completed_day
	if not raw is Dictionary or not _whole(raw.get("schema"),SCHEMA,RESERVE_SCHEMA) or not _whole(raw.get("last_day"),maxi(0,completed_day-1),completed_day) or not _whole(raw.get("start_day"),0,int(raw.last_day)):return false
	var reserve_days:=1
	if int(raw.schema)==RESERVE_SCHEMA:
		if raw.size()!=6 or not _whole(raw.get("ration_reserve_days"),2,MAX_RESERVE_DAYS):return false
		reserve_days=int(raw.ration_reserve_days)
	elif raw.has("ration_reserve_days"):return false
	var today:=int(raw.last_day)
	if not (survival.synchronized(today) or (today>0 and today==completed_day and survival.synchronized(today-1))):return false
	if not raw.get("history") is Dictionary or raw.history.size()>MAX_SALES or not raw.get("aborted") is Dictionary or raw.aborted.size()>MAX_ABORTED:return false
	var people:Dictionary={}
	for p in survival.all_residents():people[str(p.entity_id)]=p
	var history:Dictionary={};var aborted:Dictionary={};var expected:Dictionary={};var sales_count:=0
	for key in raw.history:
		var rows=raw.history[key]
		if not key is String or not key.is_valid_int() or str(int(key))!=key or int(key)<=int(raw.start_day) or int(key)>today or int(key)%SHOP_INTERVAL!=0 or not rows is Array or rows.is_empty() or rows.size()>MAX_DAILY:return false
		var day:=int(key);var buyers:Dictionary={};var staff:Dictionary={};var per_site:Dictionary={};var clean:Array=[]
		for r in rows:
			if not r is Dictionary or r.size()!=8 or not r.get("era") is String or not r.get("buyer") is String or not r.get("name") is String or not r.get("merchant") is String or not r.get("station") is String or not r.get("definition_id") is String or not r.get("resource") is String or not _whole(r.get("price"),1,3):return false
			if buyers.has(r.buyer) or not people.has(r.buyer) or not people.has(r.merchant) or r.buyer==r.merchant or not _adult(people[r.buyer],day) or not _adult(people[r.merchant],day) or str(people[r.buyer].display_name)!=r.name or not _merchant_willing(r.merchant) or _roll(day,r.buyer,"shop")>=550:return false
			if not Shops.has(r.definition_id) or Shops.price(r.definition_id,r.resource)!=int(r.price) or not _stock.catalog.has_resource(r.resource) or not _stock.catalog.era_allows(r.era,str(_stock.catalog.resource(r.resource).era)):return false
			var b:Dictionary=_owner.get_instance(r.station);var d:Dictionary=_owner.definition(r.definition_id)
			if b.is_empty() or d.is_empty() or b.definition_id!=r.definition_id or not _stock.catalog.era_allows(r.era,str(d.era)) or int(b.created_day)>=day or int(b.stage_index)!=d.stages.size() or not _reachable(b):return false
			if staff.has(r.merchant) and staff[r.merchant]!=r.station:return false
			staff[r.merchant]=r.station;buyers[r.buyer]=true
			if not per_site.has(r.station):per_site[r.station]={"merchant":r.merchant,"count":0}
			if per_site[r.station].merchant!=r.merchant:return false
			per_site[r.station].count+=1
			if int(per_site[r.station].count)>Shops.capacity(r.definition_id):return false
			var copy:Dictionary=r.duplicate(true);copy.price=int(copy.price);clean.append(copy)
		if staff.size()>MAX_SHOPS:return false
		for merchant in staff:
			if buyers.has(merchant):return false
		var receipt:=_receipt(day);var held:Dictionary=_stock.reservation(receipt)
		if held.get("status")!="consumed" or int(held.get("hour",-1))!=day*24 or held.get("requirements")!=_requirements(clean):return false
		expected[receipt]=true;history[key]=clean;sales_count+=clean.size()
		if sales_count>MAX_SALES:return false
	for key in raw.aborted:
		var req=raw.aborted[key]
		if not key is String or not key.is_valid_int() or str(int(key))!=key or int(key)<=int(raw.start_day) or int(key)>today or int(key)%SHOP_INTERVAL!=0 or history.has(key) or not req is Dictionary or req.is_empty():return false
		var normalized:Dictionary={};var count:=0
		for resource in req:
			var recognized:=false
			for id in Shops.IDS+Shops.MEAL_IDS+Shops.SPECIALTY_IDS:
				if Shops.price(id,resource)>0:recognized=true;break
			if not recognized or not _whole(req[resource],1,MAX_DAILY):return false
			count+=int(req[resource]);normalized[resource]=int(req[resource])
		if count>MAX_DAILY:return false
		var receipt:=_receipt(int(key));var held:Dictionary=_stock.reservation(receipt)
		if held.get("status")!="released" or int(held.get("hour",-1))!=int(key)*24 or held.get("requirements")!=normalized:return false
		expected[receipt]=true;aborted[key]=normalized
	for id in production_data.reservations:
		if str(id).begins_with("market-retail:") and not expected.has(id):return false
	last_day=today;start_day=int(raw.start_day);_history=history;_aborted=aborted;_sale_count=sales_count;_ration_reserve_days=reserve_days;return true

func validate_research(purchased:Dictionary,current_era:String="")->bool:
	if _ration_reserve_days>1 and (not purchased.has("currency_cloth") or not _whole(purchased.currency_cloth,0,last_day)):return false
	for key in _history:
		var day:=int(key)
		for sale in _history[key]:
			var gate:=Shops.gate(sale.definition_id)
			if not purchased.has(gate) or not _whole(purchased[gate],0,day) or (not current_era.is_empty() and not _stock.catalog.era_allows(current_era,str(sale.era))):return false
	return true
