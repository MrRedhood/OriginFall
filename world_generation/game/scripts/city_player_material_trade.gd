extends RefCounted
## One shared, finite abstract external merchant counterpart. This is not
## a second city or a fabricated global economy. Its initial offer stock
## exists outside player inventory until a real paid trade; no day grants,
## replenishment, taxes, wages, automatic sales or extra currency minting.
const Camp=preload("res://game/scripts/settler_camp.gd")
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const HaulAssets=preload("res://game/scripts/city_haul_catalog.gd")
const TERMINAL:=HaulAssets.TERMINAL
const TERMINAL_GATE:="family_1_storage"
const Storage=preload("res://game/scripts/city_storage_catalog.gd")
const MasonryExports=preload("res://game/scripts/city_masonry_exports.gd")
const WoodExports=preload("res://game/scripts/city_wood_exports.gd")
const TextileExports=preload("res://game/scripts/city_textile_exports.gd")
const LocalVariants=preload("res://game/scripts/city_local_merchant_variants.gd")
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
const MAX_BARTERS:=4096
const MAX_MERCHANT_UNITS:=4096
# The original five offer balances/prices are immutable save ancestry.
# New types enter external custody only through an actual player sale.
const LEGACY_INITIAL:={"cobble":40,"oak_log":20,"river_gravel":40,"common_reed_fiber":30,"alluvial_clay":30}
const NEW_GOODS:=["oak_branch","willow_twig","river_pebble","common_reed_culm","wild_apple","common_reed_thatch","green_firewood","dry_firewood","fired_brick","roof_tile","cut_limestone_block","lime_mortar"]
const INITIAL:={"cobble":40,"oak_log":20,"river_gravel":40,"common_reed_fiber":30,"alluvial_clay":30,"oak_branch":0,"willow_twig":0,"river_pebble":0,"common_reed_culm":0,"wild_apple":0,"common_reed_thatch":0,"green_firewood":0,"dry_firewood":0,"fired_brick":0,"roof_tile":0,"cut_limestone_block":0,"lime_mortar":0}
const SELL_PRICE:={"cobble":1,"oak_log":3,"river_gravel":1,"common_reed_fiber":2,"alluvial_clay":1,"oak_branch":1,"willow_twig":1,"river_pebble":1,"common_reed_culm":1,"wild_apple":1,"common_reed_thatch":2,"green_firewood":2,"dry_firewood":3,"fired_brick":3,"roof_tile":3,"cut_limestone_block":3,"lime_mortar":3}
# Two bounded outside-player opening lots. This is acquisition by trade,
# not a new geological source, domestic recipe or repeating commodity order.
# Keep INITIAL and NEW_GOODS immutable for historical schema1–3 receipts.
const IMPORTS:={"cast_bronze":{"units":12,"gate":"currency_metal","era":"Bronze Age","rank":3,"min_day":Camp.DAYS[3],"min_structures":Camp.TARGETS[3]},"aluminum_ingot":{"units":48,"gate":"currency_digital","era":"Modern","rank":8,"min_day":Camp.DAYS[8],"min_structures":Camp.TARGETS[8]}}
# Separate schema5 extension; existing metal-import schema4 is immutable.
# Finite components for one commissioned civilian feeder, not domestic output.
const ELECTRICAL_IMPORTS:={
	"solar_cell":{"units":8,"gate":"currency_digital","additional_gate":"family_8_industry","era":"Modern","rank":8,"min_day":Camp.DAYS[8],"min_structures":Camp.TARGETS[8]},
	"transformer_core":{"units":2,"gate":"currency_digital","additional_gate":"family_8_industry","era":"Modern","rank":8,"min_day":Camp.DAYS[8],"min_structures":Camp.TARGETS[8]},
	"insulated_cable":{"units":64,"gate":"currency_digital","additional_gate":"family_8_industry","era":"Modern","rank":8,"min_day":Camp.DAYS[8],"min_structures":Camp.TARGETS[8]},
	"electric_motor":{"units":1,"gate":"currency_digital","additional_gate":"family_8_industry","era":"Modern","rank":8,"min_day":Camp.DAYS[8],"min_structures":Camp.TARGETS[8]}}
# These exact ingredient lots are externally procured, not a wilderness
# species or fisheries grant. One genuine paid regional delivery authorizes
# purchases at the transfer terminal only. No reseller stock or restocking.
const TERMINAL_IMPORTS:={
	"atlantic_cod_meat":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"common_carp_meat":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"rainbow_trout_meat":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"atlantic_salmon_meat":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"western_honey_bee_honey":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true}}
# Schema 8 is additive; immutable earlier schema7 fish/honey lots remain unchanged.
const ADDITIONAL_TERMINAL_IMPORTS:={
	"nile_tilapia_meat":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"cayenne_pepper_fruit":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"paprika_pepper_fruit":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"anise_seed":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"black_pepper_peppercorn":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"cumin_seed":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"groundnut_seed":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"arabica_coffee_bean":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"robusta_coffee_bean":{"units":10,"gate":"currency_cloth","additional_gate":"family_1_food","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"english_oak_log":{"units":20,"gate":"currency_cloth","additional_gate":"family_1_industry","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"scots_pine_log":{"units":20,"gate":"currency_cloth","additional_gate":"family_1_industry","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"silver_birch_log":{"units":20,"gate":"currency_cloth","additional_gate":"family_1_industry","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"western_red_cedar_log":{"units":20,"gate":"currency_cloth","additional_gate":"family_1_industry","era":"Neolithic","rank":1,"min_day":Camp.DAYS[1],"min_structures":Camp.TARGETS[1],"terminal_only":true,"buy_only":true},
	"aspergillus_oryzae_spore_culture":{"units":12,"gate":"currency_paper","additional_gate":"family_7_industry","era":"Industrial","rank":7,"min_day":Camp.DAYS[7],"min_structures":Camp.TARGETS[7],"terminal_only":true,"buy_only":true},
	"refined_copper":{"units":24,"gate":"currency_metal","additional_gate":"family_2_industry","era":"Copper Age","rank":2,"min_day":Camp.DAYS[2],"min_structures":Camp.TARGETS[2],"terminal_only":true,"buy_only":true},
	"copper_ingot":{"units":24,"gate":"currency_metal","additional_gate":"family_2_industry","era":"Copper Age","rank":2,"min_day":Camp.DAYS[2],"min_structures":Camp.TARGETS[2],"terminal_only":true,"buy_only":true},
	"bronze_ingot":{"units":48,"gate":"currency_metal","additional_gate":"family_3_industry","era":"Bronze Age","rank":3,"min_day":Camp.DAYS[3],"min_structures":Camp.TARGETS[3],"terminal_only":true,"buy_only":true}}
const ADDITIONAL_IMPORT_PRICES:={"nile_tilapia_meat":2,"cayenne_pepper_fruit":2,"paprika_pepper_fruit":2,"anise_seed":2,"black_pepper_peppercorn":2,"cumin_seed":2,"groundnut_seed":2,"arabica_coffee_bean":2,"robusta_coffee_bean":2,"english_oak_log":2,"scots_pine_log":2,"silver_birch_log":2,"western_red_cedar_log":2,"aspergillus_oryzae_spore_culture":3,"refined_copper":3,"copper_ingot":3,"bronze_ingot":3}
# Separate schema9 hardware opening lots. No new manufacturing or free stock.
const SOLAR_DEVICE_IMPORTS:={
	"lithium_ion_battery_cell":{"units":16,"gate":"currency_digital","additional_gate":"family_8_industry","era":"Modern","rank":8,"min_day":Camp.DAYS[8],"min_structures":Camp.TARGETS[8],"buy_only":true},
	"led_emitter":{"units":16,"gate":"currency_digital","additional_gate":"family_8_industry","era":"Modern","rank":8,"min_day":Camp.DAYS[8],"min_structures":Camp.TARGETS[8],"buy_only":true}}
static func terminal_import(resource:String)->bool:return TERMINAL_IMPORTS.has(resource) or ADDITIONAL_TERMINAL_IMPORTS.has(resource)
static func purchase_only_import(resource:String)->bool:return terminal_import(resource) or SOLAR_DEVICE_IMPORTS.has(resource)

const IMPORT_SELL_PRICE:={"cast_bronze":3,"aluminum_ingot":3,"solar_cell":3,"transformer_core":3,"insulated_cable":3,"electric_motor":3,"atlantic_cod_meat":2,"common_carp_meat":2,"rainbow_trout_meat":2,"atlantic_salmon_meat":2,"western_honey_bee_honey":2}
const MAX_UNIT_PRICE:=4
static func initial_partner_stock()->Dictionary:
	var result:=INITIAL.duplicate()
	for resource in import_ids():result[resource]=int(import_detail(resource).units)
	for resource in TextileExports.ids()+WoodExports.ids()+MasonryExports.ids():result[resource]=0
	return result
static func import_ids()->Array:return IMPORTS.keys()+ELECTRICAL_IMPORTS.keys()+TERMINAL_IMPORTS.keys()+ADDITIONAL_TERMINAL_IMPORTS.keys()+SOLAR_DEVICE_IMPORTS.keys()
static func external_import(resource:String)->bool:return IMPORTS.has(resource) or ELECTRICAL_IMPORTS.has(resource) or purchase_only_import(resource)
static func import_detail(resource:String)->Dictionary:return IMPORTS.get(resource,ELECTRICAL_IMPORTS.get(resource,TERMINAL_IMPORTS.get(resource,ADDITIONAL_TERMINAL_IMPORTS.get(resource,SOLAR_DEVICE_IMPORTS.get(resource,{}))))).duplicate()
func _import_unlocked(resource:String,techs:Array,era:String,day:int)->bool:
	if not external_import(resource):return true
	var spec:Dictionary=import_detail(resource)
	return "research."+str(spec.gate) in techs and (not spec.has("additional_gate") or "research."+str(spec.additional_gate) in techs) and day>=int(spec.min_day) and _stock.catalog.era_allows(era,str(spec.era))
const FOOD_GOODS:=["wild_apple"]
const FOOD_RESERVE_DAYS:=1
var _world
var _stock
var _construction
var _money
var _haul
var _survival_ref:WeakRef
var _used_arrival_sales:Dictionary={}
var _stock_partner:Dictionary=initial_partner_stock()
var _rows:Array[Dictionary]=[]
# Separate serial namespace: pre-currency exchanges never create coin rows.
var _barter_rows:Array[Dictionary]=[]
# Derived from successful receipts only. All exchange locations share one partner.
var _activity:Dictionary={}
var _sales_days:=0
var _last_sale:=-1
const LEVEL_DAYS:=[0,2,5,10,20]

static func standing(days:int)->int:
	var level:=1
	while level<LEVEL_DAYS.size() and days>=LEVEL_DAYS[level]:level+=1
	return level

static func discount(days:int,units:int)->int:
	# Reduce the merchant markup only. Buying and reselling cannot mint money.
	return floori(float(units*(standing(days)-1))/10.0)

func _record(row:Dictionary)->void:
	if row.kind=="sale" and int(row.day)!=_last_sale:
		_sales_days+=1
		_last_sale=int(row.day)
	var totals:Dictionary=_activity.get(row.resource,{"sold":0,"bought":0,"earned":0,"spent":0})
	var flow:="sold" if row.kind=="sale" else "bought"
	var coins:="earned" if row.kind=="sale" else "spent"
	totals[flow]+=int(row.units)
	totals[coins]+=int(row.amount)
	_activity[row.resource]=totals

func _rebuild_activity()->void:
	_activity.clear()
	_sales_days=0
	_last_sale=-1
	for row in _rows:_record(row)


func _init(world,stock,construction,money,haul=null,survival=null)->void:
	_world=world;_stock=stock;_construction=construction;_money=money;_haul=haul
	if survival!=null:_survival_ref=weakref(survival)

func _winter_reserve(day:int)->Dictionary:
	var survival=_survival_ref.get_ref() if _survival_ref!=null else null
	return survival.winter_reserve_view(day) if survival!=null else {}

# This is the survival owner's exact unreserved edible tally, not a
# fabricated merchant stock pool. Protect one upcoming daily game ration
# per living resident; other food types count toward the same floor.
func _food_reserve(day:int)->Dictionary:
	var survival=_survival_ref.get_ref() if _survival_ref!=null else null
	if survival==null or int(survival.last_day)!=day:return {}
	var people:int=survival.living_count()
	var available:int=survival.ration_food_available()
	var required:=people*FOOD_RESERVE_DAYS
	return {"people":people,"available":available,"required":required,"surplus":maxi(0,available-required),"days":FOOD_RESERVE_DAYS}

static func supports(id:String)->bool:return id in [ID,WAREHOUSE,TERMINAL] or LocalVariants.has(id)
static func barter_supported(id:String)->bool:return id in [ID,LocalVariants.BARTER]
static func gate(id:String)->String:return WAREHOUSE_GATE if id==WAREHOUSE else TERMINAL_GATE if id==TERMINAL else GATE if id==ID else LocalVariants.GATE if LocalVariants.has(id) else ""
static func matches(d:Dictionary)->bool:
	if LocalVariants.has(str(d.get("id",""))):return LocalVariants.matches(d)
	if d.get("id")==WAREHOUSE:return d==Storage.definition(WAREHOUSE)
	if d.get("id")==TERMINAL:return d==HaulAssets.definition(TERMINAL)
	return d.get("id")==ID and d.get("role")=="exterior" and d.get("era")=="Neolithic" and d.get("exterior_style")=="yard" and float(d.get("site_width_m",0))==13.0 and float(d.get("site_depth_m",0))==11.0 and Exteriors.matches(d)
static func receipt(kind:String,serial:int,site:String,arrival:String="")->String:return "trade:%s:%08d:%s"%[kind,serial,site]+(":"+arrival if not arrival.is_empty() else "")
static func whole(v:Variant,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi
static func sale_only_export(resource:String)->bool:return TextileExports.has(resource) or WoodExports.has(resource) or MasonryExports.has(resource)
static func sale_only_price(resource:String)->int:return TextileExports.price(resource) if TextileExports.has(resource) else WoodExports.price(resource) if WoodExports.has(resource) else MasonryExports.price(resource)
static func price(kind:String,resource:String)->int:
	if sale_only_export(resource):return sale_only_price(resource) if kind=="sale" else 0
	if kind=="sale" and purchase_only_import(resource):return 0
	if SOLAR_DEVICE_IMPORTS.has(resource):return 4 if kind=="buy" else 0
	if kind not in ["buy","sale"] or not (SELL_PRICE.has(resource) or IMPORT_SELL_PRICE.has(resource) or ADDITIONAL_IMPORT_PRICES.has(resource)):return 0
	return int(SELL_PRICE.get(resource,IMPORT_SELL_PRICE.get(resource,ADDITIONAL_IMPORT_PRICES.get(resource,0))))+int(kind=="buy")

# Terminal exchange is available on the actual regional delivery day only.
# Exact already-retrieved whole arrival lots authorize one sale each. Stock
# remains fungible in the existing available ledger; no new owner or pool.
func _arrival_valid(arrival:String,instance:String,day:int,kind:String,resource:String,units:int,production:Dictionary={},historical:bool=false,historical_sales:Dictionary={})->bool:
	if _haul==null or not _haul.jobs.has(arrival):return false
	var job:Dictionary=_haul.jobs[arrival]
	if not job.has("regional") or job.status!="delivered" or str(job.destination)!=instance or int(job.resolved_day)!=day or int(job.dispatch_day)<0:return false
	if kind=="buy" and not terminal_import(resource):return true
	if kind=="buy":
		# New exact imported lots require a genuinely positive, intact
		# delivery. A total spoilage receipt is not new ingredient access.
		var delivered:=int(job.units)-int(job.regional.loss_units)
		if delivered<=0 or str(job.delivery_receipt).is_empty():return false
		var custody:Dictionary=production.reservations.get(job.delivery_receipt,{}) if historical else _stock.reservation(str(job.delivery_receipt))
		return custody.get("status") in ["reserved","released"] and custody.get("requirements",{}).size()==1 and int(custody.requirements.get(str(job.resource),0))==delivered
	if (historical_sales if historical else _used_arrival_sales).has(arrival) or str(job.resource)!=resource or int(job.units)-int(job.regional.loss_units)!=units or str(job.delivery_receipt).is_empty():return false
	var lot:Dictionary=production.reservations.get(job.delivery_receipt,{}) if historical else _stock.reservation(str(job.delivery_receipt))
	return lot.get("status")=="released" and lot.get("requirements",{}).size()==1 and int(lot.requirements.get(resource,0))==units

func _arrival(instance:String,day:int,kind:String,resource:String="",units:int=0)->String:
	if _haul==null:return ""
	for row in _haul.regional_report(day):
		var id:=str(row.id)
		if _arrival_valid(id,instance,day,kind,resource,units):return id
	return ""

# Describe actual arriving cargo and its physical custody, not a second
# stock ledger. A released lot is in the general ledger (which may later
# consume it); only an exact reviewed unused whole lot authorizes a sale.
func _delivery_status(arrival:String)->Dictionary:
	if _haul==null or not _haul.jobs.has(arrival):return {}
	var job:Dictionary=_haul.jobs[arrival]
	var arrived:=int(job.units)-int(job.regional.loss_units)
	var state:="lost" if arrived==0 else "not_available"
	if arrived>0 and not str(job.delivery_receipt).is_empty():
		var lot:Dictionary=_stock.reservation(str(job.delivery_receipt))
		if lot.get("requirements",{}).size()==1 and int(lot.requirements.get(str(job.resource),0))==arrived:
			if _used_arrival_sales.has(arrival):state="sold"
			elif lot.get("status")=="reserved":state="held"
			elif lot.get("status")=="released":state="released"
	return {"id":arrival,"resource":str(job.resource),"units":arrived,"lost":int(job.regional.loss_units),"custody":state}

func _delivery_summary(instance:String,day:int)->Dictionary:
	var out:Dictionary={"count":0,"units":0,"lost":0,"held":0,"released":0,"sold":0,"not_available":0,"lots":[]}
	if _haul==null:return out
	for row in _haul.regional_report(day):
		if row.status!="delivered" or str(row.destination)!=instance or not bool(row.dispatched):continue
		var lot:=_delivery_status(str(row.id))
		if lot.is_empty():continue
		out.count+=1;out.units+=lot.units;out.lost+=lot.lost
		if lot.custody!="lost":out[lot.custody]+=lot.units
		if out.lots.size()<8:out.lots.append(lot)
	return out

static func max_order_unit_price(kind:String,resource:String)->int:
	return sale_only_price(resource) if kind=="sale" and sale_only_export(resource) else MAX_UNIT_PRICE

func _physical_site(instance:String,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	if _world==null or _construction==null or _stock==null or _money==null or not _construction.tile_placement_enabled() or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {"ok":false,"reason":"Wait for the completed local city day."}
	var site:Dictionary=_construction.get_instance(instance)
	if site.is_empty() or not matches(_construction.definition(str(site.definition_id))):return {"ok":false,"reason":"Select a verified researched trade site."}
	if not is_finite(lat) or not is_finite(lon) or not _world.valid_location(lat,lon) or _world.distance_m(lat,lon,float(site.lat),float(site.lon))>REACH_M:return {"ok":false,"reason":"Move within 120 m of the selected trade site."}
	if not _construction.is_operational(instance) or "research."+gate(str(site.definition_id)) not in techs:return {"ok":false,"reason":"Complete and maintain the selected researched trade site."}
	if not LocalVariants.admitted(_construction,_world,site):return {"ok":false,"reason":"Complete the original researched trade site; a river house needs a real dry river-bank approach."}
	return {"ok":true,"reason":"Actual local paid trade site","instance_id":instance}

func _site(instance:String,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	var site_check:=_physical_site(instance,lat,lon,day,techs)
	if not site_check.ok:return site_check
	var site:Dictionary=_construction.get_instance(instance)
	if "research.currency_cloth" not in techs or not _money.active() or not _money.synchronized(day) or not _money.has_method("trade_can_transfer") or not _money.has_method("trade_commit") or not _money.has_method("trade_receipts"):return {"ok":false,"reason":"Research OriginCoin before trading. No taxes or automatic money."}
	if site.definition_id==TERMINAL and _arrival(instance,day,"buy").is_empty():return {"ok":false,"reason":"Terminal exchange requires an actual delivered regional caravan today."}
	return {"ok":true,"reason":"Actual local paid trade site","instance_id":instance}

# The locally built materials supply yard can exchange physical goods
# before cloth currency is researched. Other sites retain their existing
# currency and arrival gates; barter is not a new foreign caravan.
func _barter_site(instance:String,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	var site_check:=_physical_site(instance,lat,lon,day,techs)
	if not site_check.ok:return site_check
	if not barter_supported(str(_construction.get_instance(instance).get("definition_id",""))):return {"ok":false,"reason":"Before currency, use the completed researched supply yard or open-air barter square."}
	if "research.currency_cloth" in techs or _money.active() or not _money.synchronized(day):return {"ok":false,"reason":"Barter ends when OriginCoin is researched; use ordinary paid trade."}
	return site_check

static func barter_receipt(kind:String,serial:int,site:String)->String:
	return "trade:barter-%s:%08d:%s"%[kind,serial,site]

func barter_quote(instance:String,give:String,give_units:Variant,take:String,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	var site_check:=_barter_site(instance,lat,lon,day,techs)
	if not site_check.ok:return site_check
	if give==take or not INITIAL.has(give) or not INITIAL.has(take) or not whole(give_units,1,MAX_UNITS):return {"ok":false,"reason":"Choose two distinct ordinary goods and 1–24 owned whole units. Later researched imports require currency."}
	var q:=int(give_units)
	var value:=price("sale",give)*q
	var cost:=price("buy",take)
	if cost<=0 or value%cost!=0 or value/cost>MAX_UNITS:return {"ok":false,"reason":"Give an exact whole lot with value divisible by %d. Receipt must contain 1–24 whole incoming units; no leftover money."%cost}
	var receive:=int(value/cost)
	if receive<1:return {"ok":false,"reason":"Offer value is too small for one incoming unit."}
	if give in FOOD_GOODS:
		var food:=_food_reserve(day)
		if food.is_empty() or q>int(food.surplus):return {"ok":false,"reason":"Food barter protected: retain the next daily ration for all living residents."}
	var serial:=_barter_rows.size()+1
	if serial>MAX_BARTERS:return {"ok":false,"reason":"Barter history is full; all previous transactions remain recorded."}
	if int(_stock_partner[give])>MAX_MERCHANT_UNITS-q or int(_stock_partner[take])<receive:return {"ok":false,"reason":"The finite merchant stock or receiving capacity is unavailable."}
	if not _stock.can_barter_material(give,q,take,receive,serial,day,instance):return {"ok":false,"reason":"Insufficient owned unreserved stock, incoming capacity, or two receipt slots."}
	return {"ok":true,"reason":"Review this exact exchange of goods; no OriginCoin.","instance_id":instance,"give_resource":give,"give_units":q,"take_resource":take,"take_units":receive,"value":value,"serial":serial,"day":day}

func commit_barter(raw:Dictionary,lat:float,lon:float,day:int,techs:Array)->Dictionary:
	if raw.size()!=10 or raw.get("api")!=1 or raw.get("action")!="confirm_material_barter" or not raw.get("instance_id") is String or not raw.get("give_resource") is String or not raw.get("take_resource") is String or not whole(raw.get("give_units"),1,MAX_UNITS) or not whole(raw.get("take_units"),1,MAX_UNITS) or not whole(raw.get("value"),1,MAX_UNITS*MAX_UNIT_PRICE) or not whole(raw.get("serial"),1,MAX_BARTERS) or not whole(raw.get("day"),day,day):return {"ok":false,"reason":"Invalid confirmed barter."}
	var q:=barter_quote(raw.instance_id,raw.give_resource,raw.give_units,raw.take_resource,lat,lon,day,techs)
	if not q.ok:return q
	if int(raw.serial)!=int(q.serial) or int(raw.value)!=int(q.value) or int(raw.take_units)!=int(q.take_units):return {"ok":false,"reason":"Barter quote changed. Review a new exact exchange."}
	if not _stock.commit_barter_material(q.give_resource,q.give_units,q.take_resource,q.take_units,q.serial,q.day,q.instance_id):return {"ok":false,"reason":"The actual stock ledger changed before barter."}
	_stock_partner[q.give_resource]+=int(q.give_units)
	_stock_partner[q.take_resource]-=int(q.take_units)
	var row:Dictionary={"serial":q.serial,"day":q.day,"instance_id":q.instance_id,"give_resource":q.give_resource,"give_units":q.give_units,"take_resource":q.take_resource,"take_units":q.take_units,"value":q.value}
	_barter_rows.append(row)
	return {"ok":true,"reason":"Bartered %d %s for %d %s, no OriginCoin."%[q.give_units,str(_stock.resource(q.give_resource).get("name",q.give_resource)),q.take_units,str(_stock.resource(q.take_resource).get("name",q.take_resource))],"barter":row.duplicate(true)}

func view(instance:String,lat:float,lon:float,day:int,techs:Array,era:String="")->Dictionary:
	var check:=_site(instance,lat,lon,day,techs)
	var barter_mode:bool=_money!=null and not _money.active() and not "research.currency_cloth" in techs and barter_supported(str(_construction.get_instance(instance).get("definition_id","")))
	var barter_check:=_barter_site(instance,lat,lon,day,techs) if barter_mode else {"ok":false,"reason":"Barter unavailable."}
	var rows:Array[Dictionary]=[]
	var site_type:=str(_construction.get_instance(instance).get("definition_id",""))
	var terminal:bool=site_type==TERMINAL
	var delivery_summary:=_delivery_summary(instance,day) if terminal else {}
	var delivery_quantities:Dictionary={}
	if terminal and _haul!=null:
		for arrival in _haul.regional_report(day):
			if _stock_partner.has(arrival.resource) and not purchase_only_import(arrival.resource) and _import_unlocked(str(arrival.resource),techs,era,day) and _arrival_valid(str(arrival.id),instance,day,"sale",str(arrival.resource),int(arrival.units)):
				var units:Array=delivery_quantities.get(arrival.resource,[]);units.append(int(arrival.units));delivery_quantities[arrival.resource]=units
	for res in _stock_partner:
		if not LocalVariants.accepts_good(site_type,res):continue
		# Pre-currency barter accepts only the original ordinary physical
		# goods. A researched manufactured export belongs in the paid
		# currency desk, never in a barter picker that cannot quote it.
		if sale_only_export(res) and (barter_mode or not _stock.catalog.has_resource(res) or not _stock.catalog.era_allows(era,str(_stock.resource(res).get("era","")))):continue
		if terminal_import(res) and not terminal:continue
		if not _import_unlocked(res,techs,era,day):continue
		var item:Dictionary=_stock.resource(res)
		rows.append({"id":res,"name":str(item.get("name",res)),"category":str(item.get("category","")),"owned":int(_stock.available(res)),"merchant":int(_stock_partner[res]),"sell_price":price("sale",res),"buy_price":price("buy",res),"food":res in FOOD_GOODS,"player_sales_only":res in NEW_GOODS})
		rows[-1]["activity"]=_activity.get(res,{}).duplicate()
		if external_import(res):rows[-1]["finite_external_import"]=import_detail(res)
		if purchase_only_import(res):rows[-1]["buy_only"]=true
		if sale_only_export(res):rows[-1]["sale_only"]=true;rows[-1]["player_sales_only"]=true
		if terminal:rows[-1]["arrival_sale_units"]=delivery_quantities.get(res,[])
	if check.ok or barter_check.ok:
		var food:=_food_reserve(day)
		for row in rows:
			if row.food:row["food_reserve"]=food
		var winter:=_winter_reserve(day)
		if not winter.is_empty():
			for row in rows:
				if row.id=="dry_firewood":row["winter_reserve"]=winter;break
	var level:=standing(_sales_days)
	var result:Dictionary={"arrival_summary":delivery_summary,"barter_mode":barter_mode,"barter_ok":barter_check.ok,"barter_reason":barter_check.reason,"barter_serial":_barter_rows.size()+1,"barter_history_full":_barter_rows.size()>=MAX_BARTERS,"barter_count":_barter_rows.size(),"standing":level,"sales_days":_sales_days,"next_level_days":LEVEL_DAYS[level] if level<5 else 0,"ok":bool(check.ok),"reason":str(check.reason),"instance_id":instance,"day":day,"serial":_rows.size()+1,"player_balance":int(_money.public_balance) if _money!=null else 0,"merchant_balance":int(_money.treasury) if _money!=null and _money.active() else 0,"rows":rows,"limit":MAX_UNITS,"history_full":_rows.size()>=MAX_ROWS,"scope":"One shared finite abstract merchant partner; no restock or new credits. Expanded and finished export-only goods enter external stock only through actual owned-goods sales; separately era/research-gated finite external import lots never passively restock."+(" Retrieve warehouse-held lots into available stock before sale." if _construction.get_instance(instance).get("definition_id")==WAREHOUSE else "")+(" Actual regional delivery day only. Retrieve a whole cargo lot before sale. Exact terminal-only researched ingredients are purchase-only after a positive arrival. No foreign merchant voyage or local species source simulated." if terminal else "")}
	if site_type==LocalVariants.EXCHANGE:
		result["minimum_trade_units"]=LocalVariants.BULK_MIN
		result["scope"]=LocalVariants.notes(site_type)
	return result

func quote(instance:String,kind:String,resource:String,units:Variant,lat:float,lon:float,day:int,techs:Array,era:String="")->Dictionary:
	var v:=_site(instance,lat,lon,day,techs)
	if not v.ok:return v
	if kind not in ["sale","buy"] or not _stock_partner.has(resource) or not whole(units,1,MAX_UNITS):return {"ok":false,"reason":"Select a supported good, direction and 1–24 whole stock units."}
	if not LocalVariants.accepts_order(str(_construction.get_instance(instance).get("definition_id","")),resource,int(units)):return {"ok":false,"reason":"Commodity exchange accepts only its listed physical goods, in lots of 5–24 units."}
	if sale_only_export(resource) and (kind!="sale" or not _stock.catalog.has_resource(resource) or not _stock.catalog.era_allows(era,str(_stock.resource(resource).get("era","")))):return {"ok":false,"reason":"This exact produced finished good is sale-only at its admitted era; no merchant buyback."}
	if SOLAR_DEVICE_IMPORTS.has(resource) and kind!="buy":return {"ok":false,"reason":"Exact external solar hardware is purchase-only, no resale."}
	if terminal_import(resource) and (kind!="buy" or _construction.get_instance(instance).get("definition_id")!=TERMINAL):return {"ok":false,"reason":"This exact imported ingredient is purchase-only at the regional transfer terminal on a real delivery day."}
	if not _import_unlocked(resource,techs,era,day):
		var spec:=import_detail(resource)
		return {"ok":false,"reason":"This finite import requires "+str(spec.era)+" and "+str(spec.gate).replace("_"," ")+(" + "+str(spec.additional_gate).replace("_"," ") if spec.has("additional_gate") else "")+" research."}
	var quantity:=int(units);var amount:=price(kind,resource)*quantity;var serial:=_rows.size()+1
	var food:Dictionary={}
	if kind=="sale" and resource in FOOD_GOODS:
		food=_food_reserve(day)
		if food.is_empty():return {"ok":false,"reason":"Wait for the settled resident ration reserve before exporting food."}
		if quantity>int(food.surplus):return {"ok":false,"reason":"Food export protected: %d available rations, retain %d for %d living residents. At most %d surplus units may be sold."%[food.available,food.required,food.people,food.surplus]}

	var saving:=discount(_sales_days,quantity) if kind=="buy" else 0
	amount-=saving
	var terminal:bool=_construction.get_instance(instance).get("definition_id")==TERMINAL
	var arrival:=_arrival(instance,day,kind,resource,quantity) if terminal else ""
	if terminal and arrival.is_empty():
		if kind=="buy":return {"ok":false,"reason":"This imported ingredient requires an actual positive delivered cargo lot today."}
		return {"ok":false,"reason":"Retrieve one matching unused whole regional delivery lot before selling at this terminal."}
	if serial>MAX_ROWS:return {"ok":false,"reason":"Trade history is full; old transactions retained."}
	var current:=int(_stock_partner[resource])
	if (kind=="buy" and current<quantity) or (kind=="sale" and current>MAX_MERCHANT_UNITS-quantity):return {"ok":false,"reason":"Finite merchant stock or receiving capacity unavailable."}
	if not _stock.can_trade_material(kind,resource,quantity,serial,day,instance,arrival):return {"ok":false,"reason":"Insufficient owned available stock, stock capacity, or receipt headroom."}
	if not _money.trade_can_transfer(kind,amount,day,serial):return {"ok":false,"reason":"Insufficient finite buyer credits or money receipt headroom."}
	var q:Dictionary={"ok":true,"reason":"Confirm this exact finite trade.","instance_id":instance,"kind":kind,"resource":resource,"units":quantity,"amount":amount,"unit_price":price(kind,resource),"serial":serial,"day":day}
	if saving>0:q["saving"]=saving
	if terminal:q["arrival"]=arrival;q["arrival_custody"]=_delivery_status(arrival)
	if not food.is_empty():q["warning"]="After sale: %d available rations; %d protected for %d living residents."%[int(food.available)-quantity,food.required,food.people]
	if kind=="sale" and resource=="dry_firewood":
		var winter:=_winter_reserve(day)
		if not winter.is_empty() and int(winter.required)>0 and _stock.available(resource)-quantity<int(winter.required):
			q["warning"]="Cold forecast: selling leaves fewer than the estimated %d dry firewood units for the next %d game days. You may choose that protected stock floor before confirming."%[winter.required,winter.horizon]
	return q

func commit(raw:Dictionary,lat:float,lon:float,day:int,techs:Array,era:String="")->Dictionary:
	if raw.has("keep") and (raw.get("kind")!="sale" or not whole(raw.keep,0,1000000000)):return {"ok":false,"reason":"Invalid sale reserve."}
	if raw.size()-int(raw.has("keep"))!=(10 if raw.has("arrival") else 9) or (raw.has("arrival") and not raw.arrival is String) or raw.get("api")!=1 or raw.get("action")!="confirm_material_trade" or not raw.get("instance_id") is String or not raw.get("kind") is String or not raw.get("resource") is String or not whole(raw.get("units"),1,MAX_UNITS) or not whole(raw.get("day"),day,day) or not whole(raw.get("serial"),1,MAX_ROWS) or not whole(raw.get("amount"),1,MAX_UNITS*max_order_unit_price(str(raw.get("kind","")),str(raw.get("resource","")))):return {"ok":false,"reason":"Invalid confirmed trade."}
	var q:=quote(raw.instance_id,raw.kind,raw.resource,raw.units,lat,lon,day,techs,era)
	if not q.ok:return q
	if raw.has("keep") and _stock.available(q.resource)-int(q.units)<int(raw.keep):
		return {"ok":false,"reason":"Sale would breach the protected stock amount."}
	if int(raw.serial)!=int(q.serial) or int(raw.amount)!=int(q.amount) or raw.get("arrival","")!=q.get("arrival","") or raw.has("arrival")!=q.has("arrival"):return {"ok":false,"reason":"Trade quote changed. Review a new quote."}
	# No user callback, wait, or concurrent owner write occurs between the
	# two validated commits. The stock owner can unwind only this fresh
	# in-flight transaction if the preflighted money commit unexpectedly fails.
	if not _stock.begin_trade_material(q.kind,q.resource,q.units,q.serial,q.day,q.instance_id,str(q.get("arrival",""))):return {"ok":false,"reason":"Stock transaction changed before commit."}
	var paid:bool=_money.trade_commit(q.kind,q.amount,q.day,q.serial)
	if not _stock.finish_trade_material(q.serial,paid):return {"ok":false,"reason":"Unexpected in-flight transaction invariant."}
	if not paid:return {"ok":false,"reason":"Currency transaction refused; no material transferred."}
	_stock_partner[q.resource]=int(_stock_partner[q.resource])+(int(q.units) if q.kind=="sale" else -int(q.units))
	var row:Dictionary={"serial":q.serial,"kind":q.kind,"resource":q.resource,"units":q.units,"amount":q.amount,"day":q.day,"instance_id":q.instance_id}
	if q.has("arrival"):
		row["arrival"]=q.arrival
		if q.kind=="sale":_used_arrival_sales[q.arrival]=true
	_rows.append(row)
	_record(row)
	return {"ok":true,"reason":"%s %d %s · %d OriginCoin"%["Sold" if q.kind=="sale" else "Purchased",q.units,str(_stock.resource(q.resource).get("name",q.resource)),q.amount],"trade":row.duplicate(true)}

static func history_schema(rows:Array,barters:Array)->int:
	if rows.any(func(row):return MasonryExports.has(row.resource)):return 12
	if rows.any(func(row):return WoodExports.has(row.resource)):return 11
	if rows.any(func(row):return TextileExports.has(row.resource)):return 10
	if rows.any(func(row):return SOLAR_DEVICE_IMPORTS.has(row.resource)):return 9
	if rows.any(func(row):return ADDITIONAL_TERMINAL_IMPORTS.has(row.resource)):return 8
	if rows.any(func(row):return terminal_import(row.resource)):return 7
	if not barters.is_empty():return 6
	if rows.any(func(row):return ELECTRICAL_IMPORTS.has(row.resource)):return 5
	if rows.any(func(row):return IMPORTS.has(row.resource)):return 4
	if rows.any(func(row):return row.resource in NEW_GOODS):return 3
	return 2 if rows.any(func(row):return row.has("arrival")) else 1

func snapshot()->Dictionary:
	if _rows.is_empty() and _barter_rows.is_empty():return {}
	var result:Dictionary={"schema":history_schema(_rows,_barter_rows),"rows":_rows.duplicate(true)}
	if not _barter_rows.is_empty():result["barter"]=_barter_rows.duplicate(true)
	return result
func expected_external_ids()->Array:
	var out:Array=[]
	for row in _barter_rows:out.append(barter_receipt("take",int(row.serial),str(row.instance_id)))
	for row in _rows:
		if row.kind=="buy":out.append(receipt("buy",int(row.serial),str(row.instance_id),str(row.get("arrival",""))))
	return out
func expected_reservation_ids()->Array:
	var out:Array=[]
	for row in _barter_rows:out.append(barter_receipt("give",int(row.serial),str(row.instance_id)))
	for row in _rows:
		if row.kind=="sale":out.append(receipt("sale",int(row.serial),str(row.instance_id),str(row.get("arrival",""))))
	return out

func _paid_site(instance:String,day:int,production:Dictionary,proofs:Dictionary)->bool:
	if not proofs.has(instance):
		var site:Dictionary=_construction.get_instance(instance)
		if site.is_empty() or not matches(_construction.definition(str(site.definition_id))) or not LocalVariants.historical_admitted(_construction,_world,site):return false
		var d:Dictionary=_construction.definition(str(site.definition_id));var last:int=d.stages.size()-1
		var final:Dictionary=production.reservations.get("build:"+instance+":stage:"+str(last),{})
		if final.get("status")!="consumed" or not whole(final.get("hour"),0,40000000*24):return false
		proofs[instance]={"created_day":int(site.created_day),"completed_hour":int(final.hour),"demolished_day":int(site.get("demolition",{}).get("day",40000001))}
	var proof:Dictionary=proofs[instance]
	return int(proof.created_day)<=day and int(proof.completed_hour)<=day*24 and day<=int(proof.demolished_day)

# Derive the historical era evidence once from actual final consumed stage
# receipts. A later progressed save cannot backdate a gate and import before
# enough construction milestones really completed. This is only used by new
# schema4; restoration of old trade histories remains byte-compatible.
func _completion_hours(production:Dictionary)->Array:
	var out:Array=[]
	for site in _construction.list_instances(true):
		var is_path:=Footpath.is_route(str(site.definition_id))
		if is_path and not site.has("demolition"):continue
		var d:Dictionary=_construction.definition(str(site.definition_id))
		if d.is_empty():continue
		var last:Dictionary=production.reservations.get("build:"+str(site.id)+":stage:"+str(d.stages.size()-1),{})
		if last.get("status")=="consumed" and whole(last.get("hour"),0,40000000*24):
			out.append(int(site.demolition.day)*24 if is_path else int(last.hour))
	out.sort()
	return out

func _restore_barter(rows:Variant,day:int,production:Dictionary,partner:Dictionary,proofs:Dictionary)->Dictionary:
	if not rows is Array or rows.is_empty() or rows.size()>MAX_BARTERS or _money==null or _money._legacy_currency:return {}
	var checked:Array[Dictionary]=[]
	var last_day:=-1
	for i in rows.size():
		var r:Variant=rows[i];var serial:int=i+1
		if not r is Dictionary or r.size()!=8 or not whole(r.get("serial"),serial,serial) or not whole(r.get("day"),maxi(0,last_day),day) or not r.get("instance_id") is String or not r.get("give_resource") is String or not r.get("take_resource") is String or not INITIAL.has(r.give_resource) or not INITIAL.has(r.take_resource) or r.give_resource==r.take_resource or not whole(r.get("give_units"),1,MAX_UNITS) or not whole(r.get("take_units"),1,MAX_UNITS) or not whole(r.get("value"),1,MAX_UNITS*MAX_UNIT_PRICE):return {}
		var when:=int(r.day);var give:=int(r.give_units);var take:=int(r.take_units);var value:=int(r.value)
		if _money.active() and int(_money.unlock_day)<when:return {}
		if value!=price("sale",str(r.give_resource))*give or value!=price("buy",str(r.take_resource))*take or not barter_supported(str(_construction.get_instance(r.instance_id).get("definition_id",""))) or not _paid_site(r.instance_id,when,production,proofs):return {}
		var receipt_give:Variant=production.reservations.get(barter_receipt("give",serial,r.instance_id),null)
		var receipt_take:Variant=production.external.get(barter_receipt("take",serial,r.instance_id),null)
		if not receipt_give is Dictionary or receipt_give.get("status")!="consumed" or not whole(receipt_give.get("hour"),when*24,when*24) or not receipt_give.get("requirements") is Dictionary or receipt_give.requirements.size()!=1 or not whole(receipt_give.requirements.get(str(r.give_resource)),give,give):return {}
		if not receipt_take is Dictionary or receipt_take.get("resource")!=r.take_resource or not whole(receipt_take.get("quantity"),take,take) or not whole(receipt_take.get("hour"),when*24,when*24):return {}
		if int(partner[r.give_resource])+give>MAX_MERCHANT_UNITS or int(partner[r.take_resource])<take:return {}
		partner[r.give_resource]+=give;partner[r.take_resource]-=take
		checked.append({"serial":serial,"day":when,"instance_id":str(r.instance_id),"give_resource":str(r.give_resource),"give_units":give,"take_resource":str(r.take_resource),"take_units":take,"value":value})
		last_day=when
	return {"rows":checked,"last_day":last_day}

func restore(raw:Variant,day:int,production:Dictionary)->bool:
	var money_rows:Dictionary=_money.trade_receipts() if _money!=null and _money.has_method("trade_receipts") else {}
	if raw==null or raw=={}:
		if not money_rows.is_empty():return false
		_rows=[];_barter_rows=[];_rebuild_activity();_used_arrival_sales.clear();_stock_partner=initial_partner_stock();return true
	if not raw is Dictionary or not whole(raw.get("schema"),1,12) or not raw.get("rows") is Array or raw.rows.size()>MAX_ROWS or money_rows.size()!=raw.rows.size() or _money==null:return false
	var has_barter:bool=int(raw.schema)==6 or (int(raw.schema) in [7,8,9,10,11,12] and raw.has("barter"))
	if raw.size()!=(3 if has_barter else 2) or (not has_barter and (raw.rows.is_empty() or raw.has("barter"))) or (not raw.rows.is_empty() and not _money.active()):return false
	var rows:Array[Dictionary]=[];var partner:=initial_partner_stock();var proofs:Dictionary={};var last_day:=-1
	var barter_rows:Array[Dictionary]=[]
	if has_barter:
		var prior:=_restore_barter(raw.get("barter"),day,production,partner,proofs)
		if prior.is_empty():return false
		barter_rows=prior.rows;last_day=int(prior.last_day)
	var sale_days:=0;var prior_sale:=-1;var discounted:=false
	var restored_sales:Dictionary={}
	var completion_hours:Array=_completion_hours(production) if int(raw.schema)>=4 else []
	for i in raw.rows.size():
		var r:Variant=raw.rows[i];var serial:int=i+1
		if not r is Dictionary or r.size()!=(8 if r.has("arrival") else 7) or (r.has("arrival") and (int(raw.schema)<2 or not r.arrival is String)) or not whole(r.get("serial"),serial,serial) or r.get("kind") not in ["sale","buy"] or not partner.has(r.get("resource")) or not r.get("instance_id") is String or not whole(r.get("units"),1,MAX_UNITS) or not whole(r.get("day"),maxi(0,last_day),day) or not whole(r.get("amount"),1,MAX_UNITS*max_order_unit_price(str(r.get("kind","")),str(r.get("resource","")))):return false
		if sale_only_export(r.resource) and (int(raw.schema)<(12 if MasonryExports.has(r.resource) else 11 if WoodExports.has(r.resource) else 10) or r.kind!="sale" or not _stock.catalog.has_resource(r.resource)):return false
		if r.resource in NEW_GOODS:
			if int(raw.schema)<3:return false
		if external_import(r.resource):
			var spec:=import_detail(r.resource)
			var needed:=int(spec.min_structures)
			var electrical:=ELECTRICAL_IMPORTS.has(r.resource)
			var is_terminal_import:=terminal_import(r.resource)
			var additional:=ADDITIONAL_TERMINAL_IMPORTS.has(r.resource)
			var solar_device:=SOLAR_DEVICE_IMPORTS.has(r.resource)
			if solar_device and r.kind!="buy":return false
			if is_terminal_import and (r.kind!="buy" or _construction.get_instance(r.instance_id).get("definition_id")!=TERMINAL):return false
			if int(raw.schema)<(9 if solar_device else 8 if additional else 7 if is_terminal_import else 5 if electrical else 4) or int(r.day)<int(spec.min_day) or completion_hours.size()<needed or int(completion_hours[needed-1])>int(r.day)*24:return false
		var quantity:=int(r.units);var when:=int(r.day);var amount:=price(str(r.kind),str(r.resource))*quantity
		if not LocalVariants.accepts_order(str(_construction.get_instance(r.instance_id).get("definition_id","")),str(r.resource),quantity):return false
		if r.kind=="sale" and when!=prior_sale:
			prior_sale=when
			sale_days+=1
		if r.kind=="buy":
			# Historical saves charged full price. After the first rebate the
			# entire remainder must follow the deterministic discounted tariff.
			if int(r.amount)!=amount:discounted=true
			if discounted:amount-=discount(sale_days,quantity)
		if amount!=int(r.amount) or not _paid_site(r.instance_id,when,production,proofs):return false
		var coin:Variant=money_rows.get(str(serial),null)
		if not coin is Dictionary or coin.size()!=3 or coin.get("kind")!=r.kind or not whole(coin.get("amount"),amount,amount) or not whole(coin.get("day"),when,when):return false
		var terminal:bool=_construction.get_instance(r.instance_id).get("definition_id")==TERMINAL
		if terminal!=r.has("arrival"):return false
		if terminal:
			if not _arrival_valid(r.arrival,r.instance_id,when,str(r.kind),str(r.resource),quantity,production,true,restored_sales):return false
			if r.kind=="sale":restored_sales[r.arrival]=true
		var id:=receipt(r.kind,serial,r.instance_id,str(r.get("arrival","")))
		if r.kind=="sale":
			var entry:Variant=production.reservations.get(id,null)
			if not entry is Dictionary or entry.get("status")!="consumed" or not whole(entry.get("hour"),when*24,when*24) or not entry.get("requirements") is Dictionary or entry.requirements.size()!=1 or not whole(entry.requirements.get(str(r.resource)),quantity,quantity) or int(partner[r.resource])+quantity>MAX_MERCHANT_UNITS:return false
			partner[r.resource]=int(partner[r.resource])+quantity
		else:
			var entry:Variant=production.external.get(id,null)
			if not entry is Dictionary or entry.get("resource")!=r.resource or not whole(entry.get("quantity"),quantity,quantity) or not whole(entry.get("hour"),when*24,when*24) or int(partner[r.resource])<quantity:return false
			partner[r.resource]=int(partner[r.resource])-quantity
		rows.append({"serial":serial,"kind":str(r.kind),"resource":str(r.resource),"units":quantity,"amount":amount,"day":when,"instance_id":str(r.instance_id)})
		if terminal:rows[-1]["arrival"]=r.arrival
		last_day=when
	var expected_schema:=history_schema(rows,barter_rows)
	if int(raw.schema)!=expected_schema:return false
	_rows=rows;_barter_rows=barter_rows;_rebuild_activity();_stock_partner=partner;_used_arrival_sales=restored_sales
	return true

func validate_research(research)->bool:
	if not _barter_rows.is_empty():
		if research==null or not research.purchased.has(GATE):return false
		for row in _barter_rows:
			if int(research.purchased[GATE])>int(row.day):return false
			var building:Dictionary=_construction.get_instance(str(row.instance_id))
			if LocalVariants.has(str(building.get("definition_id",""))) and (research.gates.get(str(building.definition_id))!=LocalVariants.GATE or int(research.purchased[GATE])>int(building.created_day)):return false
			if research.purchased.has("currency_cloth") and int(research.purchased["currency_cloth"])<int(row.day):return false
	if _rows.is_empty():return true
	if research==null or not research.purchased.has("currency_cloth") or int(research.purchased["currency_cloth"])>int(_rows[0].day):return false
	var gates:Dictionary={}
	for row in _rows:
		var site:=str(row.instance_id)
		if not gates.has(site):gates[site]=gate(str(_construction.get_instance(site).get("definition_id","")))
		var required:String=gates[site]
		if required.is_empty() or not research.purchased.has(required) or int(research.purchased[required])>int(row.day):return false
		var building:Dictionary=_construction.get_instance(site)
		if LocalVariants.has(str(building.get("definition_id",""))) and (research.gates.get(str(building.definition_id))!=LocalVariants.GATE or int(research.purchased[required])>int(building.created_day)):return false
		if external_import(row.resource):
			var spec:=import_detail(row.resource)
			if not research.purchased.has(spec.gate) or int(research.purchased[spec.gate])>int(row.day) or int(row.day)<int(spec.min_day):return false
			if spec.has("additional_gate") and (not research.purchased.has(spec.additional_gate) or int(research.purchased[spec.additional_gate])>int(row.day)):return false
	return true
