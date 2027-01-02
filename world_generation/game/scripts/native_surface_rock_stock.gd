extends RefCounted
## V3 500km local outcrops: finite detached rock pieces only. The old loose
## source precedence chain is evaluated first; no original identity changes.
const POLICY:="virtual_surface_rock_v3"
const RESOURCES:=["soapstone","serpentinite","schist","quartzite","laterite","gneiss","gabbro","dolomite_rock","diorite","conglomerate"]
const DETAILS:={
 "soapstone":"Metamorphic foothill fragments near actual mountain terrain",
 "serpentinite":"Metamorphic foothill fragments near actual mountain terrain",
 "schist":"Metamorphic foothill fragments near actual mountain terrain",
 "quartzite":"Metamorphic foothill fragments near actual mountain terrain",
 "gneiss":"Metamorphic foothill fragments near actual mountain terrain",
 "gabbro":"Dense igneous hillside fragments near elevated rocky terrain",
 "diorite":"Dense igneous hillside fragments near elevated rocky terrain",
 "laterite":"Weathered iron-rich surface earth in moist, warm uplands",
 "dolomite_rock":"Sedimentary hillside fragments near valley or drainage margins",
 "conglomerate":"Cemented gravel fragments near valley or drainage margins"}
static func enabled(world)->bool:
 return world!=null and world.has_method("virtual_contract") and world.virtual_contract()=="originfall.virtual_square.v3" and world.has_method("sample_base") and world.has_method("valid_location")
static func detail(id:String)->String:
 return "Nearby: modeled V3 "+str(DETAILS.get(id,"surface rock"))+" in an otherwise-empty dry surface cell. Finite loose pieces, not mapped bedrock or a quarry."
static func choices(base:Dictionary)->Array[String]:
 var out:Array[String]=[]
 if base.get("water")!="none" or int(base.get("ocean",0))!=0:return out
 var biome:=int(base.get("biome",-1));var height:=float(base.get("height",0));var humidity:=float(base.get("moisture",1));var distance:=float(base.get("freshwater_distance_m",INF))
 if biome in [2,3,4,5,7,9] and height>=100.0 and humidity<=.83:
  out.append_array(["soapstone","serpentinite","schist","quartzite","gneiss","gabbro","diorite"])
 if biome in [1,2,3,4,5,6,7,11,12,13] and height>=12 and height<650 and humidity>=.45 and distance>48:
  out.append("laterite")
 if biome in [1,2,3,4,5,7,11,12,13] and height>=2 and distance>=48 and distance<=280:
  out.append_array(["dolomite_rock","conglomerate"])
 return out
static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
 if not enabled(world) or not world.valid_location(lat,lon):return {}
 var options:=choices(base)
 if options.is_empty():return {}
 var signature:=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
 if float(signature.left(8).hex_to_int())/4294967296.0>=.38:return {}
 var resource:=options[posmod(signature.substr(8,8).hex_to_int(),options.size())]
 if resource in ["soapstone","serpentinite","schist","quartzite","gneiss","gabbro","diorite"]:
  var witness:=false
  for i in 8:
   var angle:=float(i)*TAU/8
   var pt:Array=world.geodesic(lat,lon,96.0*cos(angle),96.0*sin(angle))
   if not world.valid_location(pt[0],pt[1]):continue
   var sample:Dictionary=world.sample_base(pt[0],pt[1],180)
   if sample.get("water")=="none" and int(sample.get("biome",-1)) in [9,10] or sample.get("water")=="none" and float(sample.get("height",0))>=float(base.get("height",0))+12:
    witness=true;break
  if not witness:return {}
 elif resource=="laterite":
  # Moisture and climate filter, not a chemical conversion of existing soil.
  if float(base.get("temp",-100))<8:return {}
 var capacity:=8+posmod(signature.substr(16,8).hex_to_int(),7)
 return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,resource],"kind":"surface_geology","resource_id":resource,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":detail(resource)+" Maximum three units per site/day; no guaranteed spawn or regeneration. "+POLICY}
static func is_rock(d:Dictionary)->bool:
 return d.get("resource_id") in RESOURCES and str(d.get("evidence","")).ends_with(POLICY)
