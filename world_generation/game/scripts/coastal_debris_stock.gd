extends RefCounted
## Exact finite dry-shore debris on distinct seeded cells. Neither river
## pebbles nor river driftwood can satisfy this physical source. The marine
## witness is sampled terrain, not a coastal map label or water conversion.
const PEBBLE:="coastal_beach_pebble"
const DRIFTWOOD:="coastal_driftwood"
const RESOURCES:=[PEBBLE,DRIFTWOOD]
const POLICY:="virtual_finite_dry_marine_beach_debris_v1"
const COAST_REACH_M:=96.0
const MIN_FRESHWATER_DISTANCE_M:=128.0
const CHANCE:=0.36
const DETAILS:={PEBBLE:"Nearby: distinct rounded beach pebble stock of a verified dry marine shore, never river pebble or general cobble.",DRIFTWOOD:"Nearby: distinct detached woody debris of a verified dry marine shore, not river driftwood or a harvested living tree."}
static func enabled(world)->bool:
 return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("sample_base") and world.has_method("valid_location")
static func shore_access(world,lat:float,lon:float,reach:float=COAST_REACH_M)->bool:
 if not enabled(world) or not world.valid_location(lat,lon):return false
 var origin:Dictionary=world.sample_base(lat,lon,180)
 var height:=float(origin.get("height",INF))
 if origin.get("water")!="none" or int(origin.get("ocean",0))!=0 or not is_finite(height) or height<0.0 or height>12.0 or float(origin.get("freshwater_distance_m",0.0))<MIN_FRESHWATER_DISTANCE_M:return false
 # Synthetic coast_distance is only a cheap conservative prefilter. Actual
 # ocean and a continuous low-relief dry approach must independently exist.
 if float(origin.get("coast_distance_m",INF))>reach*10.0:return false
 for ray in 8:
  var angle:=TAU*float(ray)/8.0
  var prior:=height
  for distance in range(8,int(reach)+1,8):
   var pt:Array=world.geodesic(lat,lon,float(distance)*cos(angle),float(distance)*sin(angle))
   if pt.size()!=2 or not world.valid_location(pt[0],pt[1]):break
   var sample:Dictionary=world.sample_base(pt[0],pt[1],180)
   if sample.get("water")=="ocean" and int(sample.get("ocean",0))!=0:return true
   var h:=float(sample.get("height",INF))
   if sample.get("water")!="none" or not is_finite(h) or absf(h-prior)>1.6:break
   prior=h
 return false
static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
 if not enabled(world) or not world.valid_location(lat,lon):return {}
 if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1))!=12:return {}
 var h:=float(base.get("height",INF))
 if not is_finite(h) or h<=0.0 or h>2.0 or float(base.get("freshwater_distance_m",0.0))<MIN_FRESHWATER_DISTANCE_M:return {}
 var roll:=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
 if float(roll.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
 if not shore_access(world,lat,lon):return {}
 var resource:String=RESOURCES[roll.substr(8,8).hex_to_int()%RESOURCES.size()]
 var capacity:=4+roll.substr(16,8).hex_to_int()%5 if resource==DRIFTWOOD else 6+roll.substr(16,8).hex_to_int()%5
 return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,resource],"kind":"coastal_debris","resource_id":resource,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":str(DETAILS[resource])+" Finite seeded otherwise-empty dry beach cell; maximum three units/day, no regeneration, felling, mining or guaranteed stock. "+POLICY}
static func is_debris(d:Dictionary)->bool:return d.get("kind")=="coastal_debris" and d.get("resource_id") in RESOURCES and str(d.get("evidence","")).contains(POLICY)
static func accessible(world,lat:float,lon:float,day:int)->bool:
 if not enabled(world) or day<0 or not world.valid_location(lat,lon):return false
 var sample:Dictionary=world.sample(lat,lon,day+180)
 var climate:Dictionary=sample.get("climate",{})
 var cost:=float(sample.get("travel_cost",INF))
 return sample.get("water")=="none" and is_finite(cost) and cost<=4.0 and "steep terrain" not in sample.get("hazards",[]) and not bool(climate.get("storm",true)) and not bool(climate.get("freeze",true)) and float(climate.get("snow_cover_m",INF))<.25
static func route_accessible(world,lat:float,lon:float,d:Dictionary,day:int)->bool:
 if not is_debris(d) or not accessible(world,lat,lon,day) or not accessible(world,float(d.lat),float(d.lon),day):return false
 var distance:float=world.distance_m(lat,lon,float(d.lat),float(d.lon))
 if not is_finite(distance) or distance>160.0:return false
 var segments:=maxi(1,ceili(distance/10.0))
 for i in range(1,segments):
  var t:=float(i)/segments
  if not accessible(world,lerpf(lat,float(d.lat),t),lerpf(lon,float(d.lon),t),day):return false
 return true
