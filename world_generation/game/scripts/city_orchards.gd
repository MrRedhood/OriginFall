extends RefCounted
## Persistent cultivated fruit trees. One local identity, one seed debit,
## juvenile suitable-day progress and one bounded mature fruit crop per civil
## year. Mature trees remain physically occupied after a harvest.
const Modules=preload("res://game/scripts/city_orchard_module_aliases.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const REVISION:=13
const POLICY:="v2_perennial_orchard_v1"
const MAX_RECORDS:=64
const MAX_ACTIVE:=24
const MAX_HARVESTS:=150
const REACH:=160.0
const MAX_DAY:=40000000
# input, output, name, suitable juvenile days, germination days, lifespan,
# radius metres, fruit suitable days, sow slots, fruit-gather slots,
# minimum temperature, maximum temperature, moisture, warm-winter growth,
# suitable biome IDs. Yield = 36 existing biological units per tree/year.
const SPECIES={
 "PLT-000118":["peach_pit","peach","Peach",1825,28,54750,4.0,55,[0],[1,2],6.0,32.0,.26,false,[2,4]],
 "PLT-000119":["plum_pit","plum","Plum",2190,28,54750,4.0,60,[0],[1,2],5.0,31.0,.28,false,[2,4]],
 "PLT-000120":["apricot_pit","apricot","Apricot",2190,28,54750,4.0,55,[0],[1,2],6.0,32.0,.24,false,[2,4,5]],
 "PLT-000121":["cherry_pit","cherry","Cherry",2555,28,54750,5.0,60,[0],[1],5.0,29.0,.30,false,[2,4]],
 "PLT-000125":["orange_seed","orange","Orange",2920,28,54750,4.0,80,[0,1],[2,3],12.0,35.0,.32,true,[1,2,5,11,14]],
 "PLT-000126":["lemon_seed","lemon","Lemon",2555,28,54750,4.0,70,[0,1],[1,2,3],12.0,35.0,.32,true,[1,2,5,11,14]],
 "PLT-000127":["lime_seed","lime","Lime",2555,28,54750,4.0,70,[0,1],[1,2,3],15.0,36.0,.34,true,[1,5,11,14]],
 "PLT-000129":["pomegranate_seed","pomegranate","Pomegranate",1825,28,54750,3.0,65,[0],[2],8.0,35.0,.24,false,[2,4,5]],
 "PLT-000130":["mango_seed","mango","Mango",3650,28,54750,6.0,90,[0,1],[1,2],17.0,37.0,.36,true,[1,5,11,14]]
}
const REVISION14:=14
const POLICY14:="v2_perennial_orchard_commodity_extension_v1"
const SPECIES14={
 "PLT-000116":["apple_seed","apple","Cultivated apple",2555,28,54750,4.5,65,[0],[1,2],5.0,30.0,0.28,false,[2,4]],
 "PLT-000117":["pear_seed","pear","Cultivated pear",2920,28,54750,4.5,65,[0],[1,2],5.0,30.0,0.28,false,[2,4]],
 "PLT-000122":["olive_cutting","olive","Olive",4380,28,54750,4.0,80,[0],[2],8.0,35.0,0.22,false,[2,4,5]],
 "PLT-000206":["avocado_seed","avocado","Avocado",3650,28,54750,5.0,90,[0,1],[1,2,3],15.0,35.0,0.34,true,[1,2,5,11,14]],
 "CRP-000175":["pistachio_seed","pistachio_nut","Pistachio",3650,28,54750,4.0,75,[0],[2],8.0,36.0,0.22,false,[4,5]],
 "CRP-000176":["almond_seed","almond_nut","Almond",2190,28,54750,4.0,65,[0],[1,2],6.0,32.0,0.24,false,[2,4,5]],
 "CRP-000183":["oil_palm_seed","oil_palm_fruit","Oil palm",1825,60,25550,5.0,100,[0,1],[1,2,3],19.0,36.0,0.4,true,[1,11,14]],
 "PLT-000132":["cacao_seed","cacao_pod","Cacao",2555,28,54750,4.0,100,[0,1],[1,2,3],18.0,35.0,0.38,true,[1,11,14]],
 "PLT-000133":["coffee_seed","coffee_cherry","Coffee shrub",730,21,7300,2.0,90,[0,1],[1,2],14.0,31.0,0.36,true,[1,2,11,14]]
}
# Raw cacao pods and coffee cherries have a separate bounded commodity
# output; the source biological edible capacity is exactly zero. Neither
# is accepted as ready food. Earlier tree yield semantics are unchanged.
const COMMODITY14={"PLT-000132":12,"PLT-000133":12}
static func harvest_units(asset:String)->int:return int(COMMODITY14.get(asset,YIELD))
static func for_revision(revision:int)->Dictionary:
 var result:Dictionary=SPECIES.duplicate(true) if revision>=REVISION else {}
 if revision>=REVISION14:result.merge(SPECIES14)
 return result
static func is_orchard_asset(asset:String)->bool:return SPECIES.has(asset) or SPECIES14.has(asset)
const YIELD:=36
var world
var stock
var owner
var valid:=false
var species:Dictionary={}
var rows:Dictionary={}
var _weather_cache:Dictionary={}

func _init(w,p,c)->void:
 world=w;stock=p;owner=c
 valid=w!=null and p!=null and c!=null and w.has_method("virtual_contract") and w.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and w.has_method("flora_revision") and int(w.flora_revision())>=REVISION and p.catalog.valid
 if not valid:return
 species=for_revision(int(w.flora_revision()))
 var profiles:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/plant_ecology_profiles.json"))
 if not profiles is Dictionary:valid=false;return
 for a in species:
  var d:Array=species[a];var q:Dictionary=profiles.get(a,{})
  if not p.catalog.has_resource(d[0]) or not p.catalog.has_resource(d[1]) or q.get("growth_ticks")!=d[3] or q.get("germination_days")!=d[4] or q.get("lifespan_days")!=d[5] or q.get("edible_capacity")!=(0 if COMMODITY14.has(a) else YIELD) or q.get("annual",true) or q.get("time_unit")!="simulated_day":valid=false;return

func _whole(v:Variant,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and v>=lo and v<=hi
func _id(n:int)->String:return "ORCHARD-%04d"%n
func _seed(id:String)->String:return "orchard:%s:%s:plant"%[world.world_seed,id]
func _crop(id:String,year:int)->String:return "orchard:%s:%s:fruit:%d"%[world.world_seed,id,year]
func _year(day:int)->int:return int(Calendar.date(day).year)
func _year_start(day:int)->int:return day-posmod(day+Calendar.START_DAY,365)
func _deadline(row:Dictionary)->int:return int(row.planted_day)+int(species[row.asset][3])*3
func _end(row:Dictionary)->int:
 var death:=int(row.planted_day)+int(species[row.asset][5])
 return mini(death,_deadline(row)) if int(row.mature_day)<0 else death
func _active(row:Dictionary,day:int)->bool:return day<_end(row)
func active_count(day:int)->int:
 var n:=0
 for r in rows.values():
  if _active(r,day):n+=1
 return n
func obstruction(lat:float,lon:float,radius:float,day:int)->String:
 if not valid:return ""
 for id in rows:
  var r:Dictionary=rows[id]
  if _active(r,day) and world.distance_m(lat,lon,float(r.lat),float(r.lon))<radius+float(species[r.asset][6])+1.0:return str(id)
 return ""
func _boundary(day:int)->bool:
 return valid and day>=0 and day<=MAX_DAY and owner.current_day()==day and not owner.pending_work() and not stock.is_tick_pending() and stock.clock==day*24 and synchronized(day)
func _allowed(era:String,techs:Array)->bool:return stock.catalog.era_allows(era,"Neolithic") and "research.agriculture_basic" in techs
func _base(lat:float,lon:float)->Dictionary:return world.sample_base(lat,lon,180)
func _weather(row:Dictionary,day:int,b:Dictionary)->Dictionary:return world.environment.climate(world,float(row.lat),float(row.lon),180+day,b)
func _suitable(d:Array,ch:Dictionary,day:int)->bool:
 return float(ch.get("temperature_c",-100))>=float(d[10]) and float(ch.get("temperature_c",100))<=float(d[11]) and float(ch.get("humidity",0))>=float(d[12]) and float(ch.get("daylight_hours",0))>=6 and not ch.get("freeze",true) and not ch.get("storm",true) and not ch.get("drought",true) and (bool(d[13]) or Calendar.season_slot(day)!=3)
func _site(asset:String,lat:float,lon:float,day:int)->String:
 if not species.has(asset) or not is_finite(lat) or not is_finite(lon) or not world.valid_location(lat,lon):return "Invalid orchard tree or map position"
 var d:Array=species[asset];var b:=_base(lat,lon)
 var sampled:Dictionary=world.sample(lat,lon,180)
 if b.get("water","none")!="none" or int(b.get("ocean",0))>0 or int(b.get("biome",-1)) not in d[14] or float(b.get("moisture",0))<float(d[12]) or float(sampled.get("soil_fertility",0))<.30 or sampled.get("salinity","none")!="none":return "Tree needs compatible fertile nonsaline dry habitat"
 var assessment:Dictionary=world.assess_site(lat,lon,float(d[6])*2,180+day)
 if assessment.get("result")!="suitable":return "Tree needs stable accessible unoccupied land"
 if Calendar.season_slot(day) not in d[8] or not _suitable(d,_weather({"lat":lat,"lon":lon},day,b),day):return "Wait for suitable orchard planting season and weather"
 return ""
func _last_year(row:Dictionary)->int:
 var history:Array=row.harvests
 return 0 if history.is_empty() else int(history[-1].year)
func _ready(row:Dictionary,day:int,base:Dictionary)->bool:
 var d:Array=species[row.asset]
 return _active(row,day) and int(row.mature_day)>=0 and int(row.checked_day)==day and int(row.fruit_year)==_year(day) and int(row.fruit_days)>=int(d[7]) and _last_year(row)<_year(day) and Calendar.season_slot(day) in d[9] and _suitable(d,_weather(row,day,base),day)

func plant(asset:String,lat:float,lon:float,day:int,era:String,techs:Array,existing_active:int,clear:Callable)->Dictionary:
 if not _boundary(day) or not _allowed(era,techs):return {"ok":false,"reason":"Requires a completed V2 revision13 day and purchased basic agriculture research"}
 if not species.has(asset):return {"ok":false,"reason":"Unknown exact orchard tree"}
 if existing_active<0 or existing_active>MAX_ACTIVE or rows.size()>=MAX_RECORDS or existing_active+active_count(day)>=MAX_ACTIVE:return {"ok":false,"reason":"Local orchard identity/active limit reached"}
 var d:Array=species[asset]
 if day>MAX_DAY-int(d[5]):return {"ok":false,"reason":"Insufficient supported calendar"}
 if stock.available(str(d[0]))<1:return {"ok":false,"reason":"Gather one owned "+stock.catalog.resource_name(d[0])}
 var reason:=_site(asset,lat,lon,day)
 if not reason.is_empty():return {"ok":false,"reason":reason}
 var occupation:String=owner.vegetation_occupation(lat,lon,float(d[6]))
 var module:=""
 if not occupation.is_empty():
  var record:Dictionary=owner.get_instance(occupation)
  if not Modules.admitted(owner,record,asset,lat,lon,float(d[6])) or "research."+Modules.gate(str(record.get("definition_id",""))) not in techs:return {"ok":false,"reason":"Only the exact completed matching orchard yard may contain its tree crown"}
  module=occupation
 if not obstruction(lat,lon,float(d[6]),day).is_empty() or not clear.is_valid() or not bool(clear.call(lat,lon,float(d[6]),day)):return {"ok":false,"reason":"Orchard tree needs an empty plot clear of natural plants and earlier plantings"}
 var id:=_id(rows.size()+1);var receipt:=_seed(id)
 if not stock.reserve_inputs({str(d[0]):1},receipt):return {"ok":false,"reason":stock.last_error}
 if not stock.consume_reservation(receipt):stock.release_reservation(receipt);return {"ok":false,"reason":"Orchard propagule debit refused"}
 rows[id]={"id":id,"asset":asset,"lat":lat,"lon":lon,"planted_day":day,"checked_day":day,"growth_days":0,"mature_day":-1,"fruit_year":_year(day),"fruit_days":0,"harvests":[]}
 if not module.is_empty():rows[id]["module"]=module
 _weather_cache[id]=_base(lat,lon)
 return {"ok":true,"id":id,"reason":"One owned tree propagule planted; the tree remains and develops through its full suitable-day juvenile period","suitable_days_required":d[3]}
func _tick(row:Dictionary,day:int,b:Dictionary)->void:
 var d:Array=species[row.asset]
 if int(row.fruit_year)!=_year(day):row.fruit_year=_year(day);row.fruit_days=0
 if int(row.mature_day)<0:
  if _suitable(d,_weather(row,day,b),day):
   row.growth_days=int(row.growth_days)+1
   if int(row.growth_days)==int(d[3]):row.mature_day=day
 elif _last_year(row)<_year(day) and int(row.fruit_days)<int(d[7]) and _suitable(d,_weather(row,day,b),day):
  row.fruit_days=int(row.fruit_days)+1
 row.checked_day=day
func synchronized(day:int)->bool:
 if not valid:return rows.is_empty()
 for r in rows.values():
  if int(r.checked_day)<mini(day,_end(r)):return false
 return true
func advance_budget(day:int,budget:int)->Dictionary:
 if day<0 or day>MAX_DAY or budget<0:return {"complete":false,"work":0}
 if not valid:return {"complete":rows.is_empty(),"work":0}
 var work:=0;var ids:=rows.keys();ids.sort()
 for id in ids:
  var r:Dictionary=rows[id]
  if int(r.checked_day)>=mini(day,_end(r)):continue
  if work>=budget or int(r.checked_day)+1!=day:return {"complete":false,"work":work}
  if not _weather_cache.has(id):_weather_cache[id]=_base(r.lat,r.lon)
  _tick(r,day,_weather_cache[id]);work+=1
 return {"complete":synchronized(day),"work":work}
func _land_reach(lat:float,lon:float,row:Dictionary)->bool:
 var dist:float=world.distance_m(lat,lon,float(row.lat),float(row.lon))
 if not is_finite(dist) or dist>REACH:return false
 var a:Array=world.global_meters(lat,lon);var b:Array=world.global_meters(row.lat,row.lon)
 var steps:=maxi(1,ceili(dist/20.0))
 for i in range(steps+1):
  var t:=float(i)/steps
  var p:Array=world.from_global_meters(lerpf(float(a[0]),float(b[0]),t),lerpf(float(a[1]),float(b[1]),t))
  if p.size()!=2 or _base(p[0],p[1]).get("water","none")!="none":return false
 return true
func harvest(id:String,lat:float,lon:float,day:int)->Dictionary:
 if not _boundary(day) or not rows.has(id) or not world.valid_location(lat,lon):return {"ok":false,"reason":"Unknown local tree or pending orchard calendar"}
 var row:Dictionary=rows[id]
 if not _land_reach(lat,lon,row):return {"ok":false,"reason":"Tree outside valid local dry-land gathering reach"}
 if not _weather_cache.has(id):_weather_cache[id]=_base(row.lat,row.lon)
 if not _ready(row,day,_weather_cache[id]) or row.harvests.size()>=MAX_HARVESTS:return {"ok":false,"reason":"Tree is not ready for a new seasonal fruit collection"}
 var year:=_year(day);var receipt:=_crop(id,year);var rid:String=species[row.asset][1]
 var units:=harvest_units(str(row.asset))
 if not stock.can_credit_external(rid,units,receipt) or not stock.credit_external(rid,units,receipt):return {"ok":false,"reason":"Insufficient stock capacity or rejected orchard transaction"}
 row.harvests.append({"year":year,"day":day})
 return {"ok":true,"id":id,"units":units,"resource_id":rid,"reason":"Harvested the mature tree's finite seasonal fruit; the living tree remains"}
func view(lat:float,lon:float,day:int,era:String,techs:Array)->Dictionary:
 var result:Dictionary={"plots":[],"crops":[]}
 if not valid:return result
 for a in species:
  var d:Array=species[a]
  result.crops.append({"asset":a,"name":d[2],"resource":d[0],"input_name":stock.catalog.resource_name(d[0]),"output":d[1],"available":stock.available(d[0]),"growth":d[3],"yield":harvest_units(a),"fruit_required":d[7],"suitable_days":true,"seed_stock":true,"orchard":true,"commodity":a in COMMODITY14,"ingredient_only":a in ["CRP-000175","CRP-000176","CRP-000183","PLT-000122"],"season_allowed":Calendar.season_slot(day) in d[8] and _allowed(era,techs),"sow_season":Calendar.names(d[8]),"harvest_season":Calendar.names(d[9]),"research_allowed":_allowed(era,techs)})
 for id in rows:
  var r:Dictionary=rows[id];var d:Array=species[r.asset];var dist:float=world.distance_m(lat,lon,r.lat,r.lon)
  if dist>REACH:continue
  var phase:="expired"
  if _active(r,day):
   if int(r.mature_day)<0:phase="growing"
   elif _last_year(r)==_year(day):phase="orchard_rest"
   else:
    if not _weather_cache.has(id):_weather_cache[id]=_base(r.lat,r.lon)
    phase="ready" if _ready(r,day,_weather_cache[id]) else "season_wait"
  result.plots.append({"id":id,"asset":r.asset,"name":d[2],"state":phase,"lat":r.lat,"lon":r.lon,"distance_m":dist,"planted_day":r.planted_day,"mature_day":r.mature_day,"growth_days":r.growth_days,"required_days":d[3],"germination_days":d[4],"days_remaining":maxi(0,int(d[3])-int(r.growth_days)),"orchard":true,"fruit_days":r.fruit_days,"fruit_required":d[7],"harvest_count":r.harvests.size(),"harvest_season":Calendar.names(d[9]),"deadline_day":_deadline(r),"end_day":_end(r),"window_end":_year_start(day)+365})
  if r.has("module"):result.plots.back()["module_id"]=r.module
 return result
func expected_external_ids()->Array:
 var ids:Array=[]
 for r in rows.values():
  for h in r.harvests:ids.append(_crop(r.id,int(h.year)))
 return ids
func expected_reservation_ids()->Array:
 var ids:Array=[]
 for id in rows:ids.append(_seed(id))
 return ids
func _bits(v:float)->String:
 var bytes:=PackedByteArray();bytes.resize(8);bytes.encode_double(0,v);return bytes.hex_encode()
func _from_bits(v:Variant)->Variant:
 if not v is String or v.length()!=16:return null
 for c in v:
  if not c in "0123456789abcdef":return null
 var bytes:PackedByteArray=v.hex_decode()
 if bytes.size()!=8:return null
 var f:=bytes.decode_double(0)
 return f if is_finite(f) else null
func snapshot()->Dictionary:
 var out:Dictionary=rows.duplicate(true)
 for row in out.values():
  row["lat_bits"]=_bits(float(row.lat));row["lon_bits"]=_bits(float(row.lon));row.erase("lat");row.erase("lon")
 return {"schema":1,"policy":POLICY,"rows":out}

func _count_fruit(row:Dictionary,base:Dictionary,until:int,year_origin:int)->int:
 var d:Array=species[row.asset];var count:=0
 for day in range(maxi(int(row.mature_day)+1,year_origin),until+1):
  if _suitable(d,_weather(row,day,base),day):count+=1
  if count>=int(d[7]):break
 return count
func _history_valid(row:Dictionary,service:int,production:Dictionary,base:Dictionary)->bool:
 var d:Array=species[row.asset];var planted:=int(row.planted_day);var checked:=int(row.checked_day);var maturity:=int(row.mature_day)
 if not _whole(row.get("growth_days"),0,int(d[3])) or not _whole(row.get("fruit_days"),0,int(d[7])) or not _whole(row.get("fruit_year"),1,_year(service)):return false
 if checked>mini(service,_end(row)) or checked<mini(maxi(planted,service-1),_end(row)) or int(row.fruit_year)!=_year(checked):return false
 var count:=0;var first:=-1
 for day in range(planted+1,mini(checked,planted+int(d[3])*3)+1):
  if _suitable(d,_weather(row,day,base),day):count+=1
  if count==int(d[3]):first=day;break
 if first!=maturity or count!=int(row.growth_days):return false
 if not row.get("harvests") is Array or row.harvests.size()>MAX_HARVESTS:return false
 var prior:=0;var last_harvest_day:=-1
 for h in row.harvests:
  if not h is Dictionary or h.size()!=2 or not _whole(h.get("year"),prior+1,_year(checked)) or not _whole(h.get("day"),maxi(planted+1,maturity+1),checked):return false
  var hd:=int(h.day);var hy:=int(h.year)
  if maturity<0 or hd>=_end(row) or _year(hd)!=hy or Calendar.season_slot(hd) not in d[9] or not _suitable(d,_weather(row,hd,base),hd) or _count_fruit(row,base,hd,_year_start(hd))<int(d[7]):return false
  var receipt:Variant=production.get("external",{}).get(_crop(row.id,hy),{})
  if not receipt is Dictionary or receipt.get("resource")!=d[1] or int(receipt.get("quantity",0))!=harvest_units(row.asset) or int(receipt.get("hour",-1))!=hd*24:return false
  prior=hy;last_harvest_day=hd
 var fruit_end:=last_harvest_day if prior==_year(checked) else checked
 var fruit:=0 if maturity<0 else _count_fruit(row,base,fruit_end,_year_start(checked))
 return fruit==int(row.fruit_days)

func restore(raw:Variant,day:int,service:int,production:Dictionary,clear:Callable)->bool:
 if not _whole(day,0,MAX_DAY) or not _whole(service,maxi(0,day-1),day) or not production.get("external") is Dictionary or not production.get("reservations") is Dictionary:return false
 var parsed:Dictionary={}
 if raw is Dictionary and not raw.is_empty():
  if not valid or raw.size()!=3 or raw.get("schema")!=1 or raw.get("policy")!=POLICY or not raw.get("rows") is Dictionary or raw.rows.is_empty() or raw.rows.size()>MAX_RECORDS:return false
  var last_planted:=0
  for n in range(1,raw.rows.size()+1):
   var id:=_id(n);var row:Variant=raw.rows.get(id)
   if not row is Dictionary or row.size()!=11+int(row.has("module")) or not row.get("harvests") is Array or row.get("id")!=id or not row.get("asset") is String or not species.has(row.asset):return false
   if not _whole(row.get("planted_day"),last_planted,day) or not _whole(row.get("checked_day"),int(row.planted_day),service) or not _whole(row.get("mature_day"),-1,int(row.checked_day)):return false
   var latitude:Variant=_from_bits(row.get("lat_bits"));var longitude:Variant=_from_bits(row.get("lon_bits"))
   if latitude==null or longitude==null:return false
   row=row.duplicate(true);row.erase("lat_bits");row.erase("lon_bits");row["lat"]=latitude;row["lon"]=longitude
   var d:Array=species[row.asset];var planted:=int(row.planted_day);var lat:=float(row.lat);var lon:=float(row.lon)
   if planted>MAX_DAY-int(d[5]) or not _site(row.asset,lat,lon,planted).is_empty():return false
   var debit:Variant=production.get("reservations",{}).get(_seed(id),{})
   if not debit is Dictionary or debit.get("status")!="consumed" or not debit.get("requirements") is Dictionary or debit.requirements.size()!=1 or not _whole(debit.requirements.get(str(d[0])),1,1) or int(debit.get("hour",-1))!=planted*24:return false
   if not _history_valid(row,service,production,_base(lat,lon)):return false
   if not clear.is_valid() or not bool(clear.call(lat,lon,float(d[6]),planted,_end(row))):return false
   var active:=0
   for past in parsed.values():
    if _end(past)<=planted:continue
    active+=1
    if world.distance_m(lat,lon,float(past.lat),float(past.lon))<float(d[6])+float(species[past.asset][6])+1.0:return false
   var occupation:String=owner.vegetation_occupation(lat,lon,float(d[6]))
   if row.has("module"):
    if not row.module is String or row.module.is_empty():return false
    var module:Dictionary=owner.get_instance(row.module)
    if not Modules.admitted(owner,module,row.asset,lat,lon,float(d[6]),false):return false
    var last_stage:int=owner.definition(str(module.definition_id)).stages.size()-1
    var paid:Dictionary=production.reservations.get("build:"+row.module+":stage:"+str(last_stage),{})
    if paid.get("status")!="consumed" or not _whole(paid.get("hour"),0,planted*24) or int(module.created_day)>planted:return false
    if _active(row,day) and occupation!=row.module:return false
   elif _active(row,day) and not occupation.is_empty():return false
   if active>=MAX_ACTIVE:return false
   var copy:Dictionary=row.duplicate(true)
   for k in ["planted_day","checked_day","growth_days","mature_day","fruit_year","fruit_days"]:copy[k]=int(copy[k])
   for h in copy.harvests:h.year=int(h.year);h.day=int(h.day)
   parsed[id]=copy;last_planted=planted
 elif not (raw==null or raw is Dictionary):return false
 var debits:Dictionary={};var credits:Dictionary={}
 for r in parsed.values():
  debits[_seed(r.id)]=true
  for h in r.harvests:credits[_crop(r.id,int(h.year))]=true
 for id in production.get("external",{}):
  if str(id).begins_with("orchard:") and not credits.has(id):return false
 for id in production.get("reservations",{}):
  if str(id).begins_with("orchard:") and not debits.has(id):return false
 rows=parsed;_weather_cache.clear()
 return true


func validate_module_research(purchased:Dictionary)->bool:
 for r in rows.values():
  if not r.has("module"):continue
  var module:Dictionary=owner.get_instance(str(r.module))
  var id:=str(module.get("definition_id",""));var gate:=Modules.gate(id)
  if gate.is_empty() or owner.research_family(id)!=gate or not purchased.has(gate) or int(purchased[gate])>int(module.created_day) or int(module.created_day)>int(r.planted_day):return false
 return true
