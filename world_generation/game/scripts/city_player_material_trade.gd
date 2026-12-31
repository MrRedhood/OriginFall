extends RefCounted
## One shared, finite abstract external merchant counterpart. This is not
## a second city or a fabricated global economy. Its initial offer stock
## exists outside player inventory until a real paid trade; no day grants,
## replenishment, taxes, wages, automatic sales or extra currency minting.
const Storage=preload("res://game/scripts/city_storage_catalog.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="PBL-000148"
const GATE:="family_1_industry"
const WAREHOUSE:="BLD-000030"
const WAREHOUSE_GATE:="family_5_storage"
const PACK:="Priority_Utilities_007.glb"
const PACK_BYTES:=1412944
const PACK_SHA256:="afb9a4784e578a579aa3bf17c64298307fd7923fb8d4a72daf1395808b0ce60b"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TRIANGLES:={"R0":464,"R1":368,"R2":152}
const REACH_M:=120.0
const MAX_UNITS:=24
const MAX_ROWS:=4096
const MAX_MERCHANT_UNITS:=4096
const INITIAL:={"cobble":40,"oak_log":20,"river_gravel":40,"common_reed_fiber":30,"alluvial_clay":30}
const SELL_PRICE:={"cobble":1,"oak_log":3,"river_gravel":1,"common_reed_fiber":2,"alluvial_clay":1}
var _world
var _stock
var _construction
var _money
var _stock_partner:Dictionary=INITIAL.duplicate()
var _rows:Array[Dictionary]=[]

func _init(world,stock,construction,money)->void:
	_world=world;_stock=stock;_construction=construction;_money=money

static func supports(id:String)->bool:return id in [ID,WAREHOUSE]
static func gate(id:String)->String:return WAREHOUSE_GATE if id==WAREHOUSE else GATE if id==ID else ""
static func matches(d:Dictionary)->bool:
	if d.get("id")==WAREHOUSE:return d==Storage.definition(WAREHOUSE)
	return d.get("id")==ID and d.get("role")=="exterior" and d.get("era")=="Neolithic" and d.get("exterior_style")=="yard" and float(d.get("site_width_m",0))==13.0 and float(d.get("site_depth_m",0))==11.0 and Exteriors.matches(d)
static func receipt(kind:String,serial:int,site:String)->String:return "trade:%s:%08d:%s"%[kind,serial,site]
static func whole(v:Variant,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi
static func price(kind:String,resource:String)->int:
	if kind not in ["buy","sale"] or not SELL_PRICE.has(resource):return 0
	return int(SELL_PRICE[resource])+int(kind=="buy")

func _site(instance:String,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	if _world==null or _construction==null or _stock==null or _money==null or not _construction.tile_placement_enabled() or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {"ok":false,"reason":"Wait for the completed local city day."}
	var site:Dictionary=_construction.get_instance(instance)
	if site.is_empty() or not matches(_construction.definition(str(site.definition_id))):return {"ok":false,"reason":"Select the building-materials supply yard or Early Trade Warehouse."}
	if not is_finite(lat) or not is_finite(lon) or not _world.valid_location(lat,lon) or _world.distance_m(lat,lon,float(site.lat),float(site.lon))>REACH_M:return {"ok":false,"reason":"Move within 120 m of the selected trade site."}
	if not _construction.is_operational(instance) or "research."+gate(str(site.definition_id)) not in techs:return {"ok":false,"reason":"Complete and maintain the selected researched trade site."}
	if "research.currency_cloth" not in techs or not _money.active() or not _money.synchronized(day) or not _money.has_method("trade_can_transfer") or not _money.has_method("trade_commit") or not _money.has_method("trade_receipts"):return {"ok":false,"reason":"Research OriginCoin before trading. No taxes or automatic money."}
	return {"ok":true,"reason":"Actual local paid trade site","instance_id":instance}

func view(instance:String,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	var check:=_site(instance,lat,lon,day,techs)
	var rows:Array[Dictionary]=[]
	for res in INITIAL:
		rows.append({"id":res,"name":str(_stock.resource(res).get("name",res)),"owned":int(_stock.available(res)),"merchant":int(_stock_partner[res]),"sell_price":price("sale",res),"buy_price":price("buy",res)})
	return {"ok":bool(check.ok),"reason":str(check.reason),"instance_id":instance,"day":day,"serial":_rows.size()+1,"player_balance":int(_money.public_balance) if _money!=null else 0,"merchant_balance":int(_money.treasury) if _money!=null and _money.active() else 0,"rows":rows,"limit":MAX_UNITS,"history_full":_rows.size()>=MAX_ROWS,"scope":"One shared finite abstract merchant partner; no restock or new credits."+(" Retrieve warehouse-held lots into available stock before sale." if _construction.get_instance(instance).get("definition_id")==WAREHOUSE else "")}

func quote(instance:String,kind:String,resource:String,units:Variant,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	var v:=_site(instance,lat,lon,day,techs)
	if not v.ok:return v
	if kind not in ["sale","buy"] or not INITIAL.has(resource) or not whole(units,1,MAX_UNITS):return {"ok":false,"reason":"Select an exact material, direction and 1–24 whole stock units."}
	var quantity:=int(units);var amount:=price(kind,resource)*quantity;var serial:=_rows.size()+1
	if serial>MAX_ROWS:return {"ok":false,"reason":"Trade history is full; old transactions retained."}
	var current:=int(_stock_partner[resource])
	if (kind=="buy" and current<quantity) or (kind=="sale" and current>MAX_MERCHANT_UNITS-quantity):return {"ok":false,"reason":"Finite merchant stock or receiving capacity unavailable."}
	if not _stock.can_trade_material(kind,resource,quantity,serial,day,instance):return {"ok":false,"reason":"Insufficient owned available stock, stock capacity, or receipt headroom."}
	if not _money.trade_can_transfer(kind,amount,day,serial):return {"ok":false,"reason":"Insufficient finite buyer credits or money receipt headroom."}
	return {"ok":true,"reason":"Confirm this exact finite trade.","instance_id":instance,"kind":kind,"resource":resource,"units":quantity,"amount":amount,"unit_price":price(kind,resource),"serial":serial,"day":day}

func commit(raw:Dictionary,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	if raw.size()!=9 or raw.get("api")!=1 or raw.get("action")!="confirm_material_trade" or not raw.get("instance_id") is String or not raw.get("kind") is String or not raw.get("resource") is String or not whole(raw.get("units"),1,MAX_UNITS) or not whole(raw.get("day"),day,day) or not whole(raw.get("serial"),1,MAX_ROWS) or not whole(raw.get("amount"),1,MAX_UNITS*4):return {"ok":false,"reason":"Invalid confirmed trade."}
	var q:=quote(raw.instance_id,raw.kind,raw.resource,raw.units,lat,lon,day,techs)
	if not q.ok:return q
	if int(raw.serial)!=int(q.serial) or int(raw.amount)!=int(q.amount):return {"ok":false,"reason":"Trade quote changed. Review a new quote."}
	# No user callback, wait, or concurrent owner write occurs between the
	# two validated commits. The stock owner can unwind only this fresh
	# in-flight transaction if the preflighted money commit unexpectedly fails.
	if not _stock.begin_trade_material(q.kind,q.resource,q.units,q.serial,q.day,q.instance_id):return {"ok":false,"reason":"Stock transaction changed before commit."}
	var paid:bool=_money.trade_commit(q.kind,q.amount,q.day,q.serial)
	if not _stock.finish_trade_material(q.serial,paid):return {"ok":false,"reason":"Unexpected in-flight transaction invariant."}
	if not paid:return {"ok":false,"reason":"Currency transaction refused; no material transferred."}
	_stock_partner[q.resource]=int(_stock_partner[q.resource])+(int(q.units) if q.kind=="sale" else -int(q.units))
	var row:Dictionary={"serial":q.serial,"kind":q.kind,"resource":q.resource,"units":q.units,"amount":q.amount,"day":q.day,"instance_id":q.instance_id}
	_rows.append(row)
	return {"ok":true,"reason":"%s %d %s · %d OriginCoin"%["Sold" if q.kind=="sale" else "Purchased",q.units,str(_stock.resource(q.resource).get("name",q.resource)),q.amount],"trade":row.duplicate(true)}

func snapshot()->Dictionary:return {} if _rows.is_empty() else {"schema":1,"rows":_rows.duplicate(true)}
func expected_external_ids()->Array:
	var out:Array=[]
	for row in _rows:
		if row.kind=="buy":out.append(receipt("buy",int(row.serial),str(row.instance_id)))
	return out
func expected_reservation_ids()->Array:
	var out:Array=[]
	for row in _rows:
		if row.kind=="sale":out.append(receipt("sale",int(row.serial),str(row.instance_id)))
	return out

func _paid_site(instance:String,day:int,production:Dictionary,proofs:Dictionary)->bool:
	if not proofs.has(instance):
		var site:Dictionary=_construction.get_instance(instance)
		if site.is_empty() or not matches(_construction.definition(str(site.definition_id))):return false
		var d:Dictionary=_construction.definition(str(site.definition_id));var last:int=d.stages.size()-1
		var final:Dictionary=production.reservations.get("build:"+instance+":stage:"+str(last),{})
		if final.get("status")!="consumed" or not whole(final.get("hour"),0,40000000*24):return false
		proofs[instance]={"created_day":int(site.created_day),"completed_hour":int(final.hour),"demolished_day":int(site.get("demolition",{}).get("day",40000001))}
	var proof:Dictionary=proofs[instance]
	return int(proof.created_day)<=day and int(proof.completed_hour)<=day*24 and day<=int(proof.demolished_day)

func restore(raw:Variant,day:int,production:Dictionary)->bool:
	var money_rows:Dictionary=_money.trade_receipts() if _money!=null and _money.has_method("trade_receipts") else {}
	if raw==null or raw=={}:
		if not money_rows.is_empty():return false
		_rows=[];_stock_partner=INITIAL.duplicate();return true
	if not raw is Dictionary or raw.size()!=2 or raw.get("schema")!=1 or not raw.get("rows") is Array or raw.rows.is_empty() or raw.rows.size()>MAX_ROWS or money_rows.size()!=raw.rows.size() or _money==null or not _money.active():return false
	var rows:Array[Dictionary]=[];var partner:=INITIAL.duplicate();var proofs:Dictionary={};var last_day:=-1
	for i in raw.rows.size():
		var r:Variant=raw.rows[i];var serial:int=i+1
		if not r is Dictionary or r.size()!=7 or not whole(r.get("serial"),serial,serial) or r.get("kind") not in ["sale","buy"] or not INITIAL.has(r.get("resource")) or not r.get("instance_id") is String or not whole(r.get("units"),1,MAX_UNITS) or not whole(r.get("day"),maxi(0,last_day),day) or not whole(r.get("amount"),1,MAX_UNITS*4):return false
		var quantity:=int(r.units);var when:=int(r.day);var amount:=price(str(r.kind),str(r.resource))*quantity
		if amount!=int(r.amount) or not _paid_site(r.instance_id,when,production,proofs):return false
		var coin:Variant=money_rows.get(str(serial),null)
		if not coin is Dictionary or coin.size()!=3 or coin.get("kind")!=r.kind or not whole(coin.get("amount"),amount,amount) or not whole(coin.get("day"),when,when):return false
		var id:=receipt(r.kind,serial,r.instance_id)
		if r.kind=="sale":
			var entry:Variant=production.reservations.get(id,null)
			if not entry is Dictionary or entry.get("status")!="consumed" or not whole(entry.get("hour"),when*24,when*24) or not entry.get("requirements") is Dictionary or entry.requirements.size()!=1 or not whole(entry.requirements.get(str(r.resource)),quantity,quantity) or int(partner[r.resource])+quantity>MAX_MERCHANT_UNITS:return false
			partner[r.resource]=int(partner[r.resource])+quantity
		else:
			var entry:Variant=production.external.get(id,null)
			if not entry is Dictionary or entry.get("resource")!=r.resource or not whole(entry.get("quantity"),quantity,quantity) or not whole(entry.get("hour"),when*24,when*24) or int(partner[r.resource])<quantity:return false
			partner[r.resource]=int(partner[r.resource])-quantity
		rows.append({"serial":serial,"kind":str(r.kind),"resource":str(r.resource),"units":quantity,"amount":amount,"day":when,"instance_id":str(r.instance_id)})
		last_day=when
	_rows=rows;_stock_partner=partner
	return true

func validate_research(research)->bool:
	if _rows.is_empty():return true
	if research==null or not research.purchased.has("currency_cloth") or int(research.purchased["currency_cloth"])>int(_rows[0].day):return false
	var gates:Dictionary={}
	for row in _rows:
		var site:=str(row.instance_id)
		if not gates.has(site):gates[site]=gate(str(_construction.get_instance(site).get("definition_id","")))
		var required:String=gates[site]
		if required.is_empty() or not research.purchased.has(required) or int(research.purchased[required])>int(row.day):return false
	return true
