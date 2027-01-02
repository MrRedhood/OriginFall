extends RefCounted
## Authored V2 virtual geology. One new finite loose ore identity may
## occupy a previously empty cell next to an actual earlier mineral source.
## These modeled pockets are not mapped real-world deposits, conversion of
## existing resource stock, deep mining, guaranteed spawn, or infinite ore.
const POLICY:="virtual_weathered_ore_pockets_v1"
const RESOURCES:=["chalcopyrite_ore","bornite_ore","chalcocite_ore","malachite_ore","azurite_ore","cassiterite_ore","gypsum_ore","kaolinite_ore","magnetite_ore","hematite_ore","goethite_ore"]
const PRECURSOR:={"chalcopyrite_ore":"native_copper","bornite_ore":"native_copper","chalcocite_ore":"native_copper","malachite_ore":"native_copper","azurite_ore":"native_copper","cassiterite_ore":"cassiterite","gypsum_ore":"gypsum_rock","kaolinite_ore":"kaolin_clay","magnetite_ore":"river_magnetite_sand","hematite_ore":"river_magnetite_sand","goethite_ore":"river_magnetite_sand"}
const MAX_WITNESS_REACH:=96.0
const CHANCE:=.30
static func enabled(world)->bool:
 return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("sample_base") and world.has_method("valid_location")
static func title(id:String)->String:return id.replace("_"," ").capitalize()
static func detail(id:String)->String:
 return "Nearby: modeled finite V2 weathered "+id.replace("_"," ")+" fragments in an otherwise-empty cell adjoining an actual earlier "+str(PRECURSOR[id]).replace("_"," ")+" physical source. Independent ore identity, not a conversion of that source."
static func candidates(base:Dictionary)->Array[String]:
 var result:Array[String]=[]
 if base.get("water")!="none" or int(base.get("ocean",0))!=0:return result
 var biome:=int(base.get("biome",-1));var height:=float(base.get("height",0));var moisture:=float(base.get("moisture",1));var distance:=float(base.get("freshwater_distance_m",INF))
 if biome==11 and height>2 and distance>48 and distance<=192:
  result.append_array(["gypsum_ore","magnetite_ore","hematite_ore"])
  if moisture>=.25:result.append("goethite_ore")
 if biome not in [0,8,10,14] and height>=150 and moisture<=.66:
  result.append_array(["chalcopyrite_ore","bornite_ore","chalcocite_ore"])
  if moisture>=.10:result.append_array(["malachite_ore","azurite_ore"])
 if biome in [2,3,4,5,7]:
  if height>=300 and moisture<=.70:result.append("cassiterite_ore")
  if height>=150 and moisture>=.50 and distance>48:result.append("kaolinite_ore")
 return result
static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary,earlier_source_witness:Callable)->Dictionary:
 if not enabled(world) or not world.valid_location(lat,lon) or not earlier_source_witness.is_valid():return {}
 var choices:=candidates(base)
 if choices.is_empty():return {}
 var signature:=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
 if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
 var resource:String=choices[posmod(signature.substr(8,8).hex_to_int(),choices.size())]
 # Exactly one candidate and one bounded prior-source lookup per new cell.
 if not bool(earlier_source_witness.call(world,row,col,lat,lon,PRECURSOR[resource])):return {}
 var capacity:=8+posmod(signature.substr(16,8).hex_to_int(),5)
 return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,resource],"kind":"surface_geology","resource_id":resource,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":detail(resource)+" Max three units per site/day; no deep deposit, conversion, guaranteed spawn or regeneration. "+POLICY}
static func is_ore(d:Dictionary)->bool:return d.get("resource_id") in RESOURCES and str(d.get("evidence","")).ends_with(POLICY)
