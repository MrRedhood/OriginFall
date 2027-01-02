extends RefCounted
## Bounded game geology. Canonical river magnetite sand is a finite
## temperate-river placer stock, not deep ore, a mapped deposit or guaranteed
## mineralogy. Resolve only after every historical loose-source policy.
const POLICY:="virtual_temperate_placer_magnetite_v1"
const RESOURCE:="river_magnetite_sand"
const CHANCE:=.35
const REACH_M:=96.0
static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary,sand_witness:Callable,river_witness:Callable)->Dictionary:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.has_method("sample_base") or not world.valid_location(lat,lon) or not sand_witness.is_valid() or not river_witness.is_valid():return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1))!=11 or float(base.get("height",0))<=2.0:return {}
	var distance:=float(base.get("freshwater_distance_m",INF))
	if distance<=48.0 or distance>REACH_M:return {}
	var annual:Dictionary=world.sample_base(lat,lon,180)
	if float(annual.get("temp",-999))<4.0 or float(annual.get("temp",999))>22.0:return {}
	var signature:String=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	if not river_witness.call(world,lat,lon) or not sand_witness.call(world,lat,lon):return {}
	var capacity:=8+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*5.0),0,4)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 finite dry temperate river-margin placer sand, neighboring original river sand and actual freshwater river; maximum three units/day, not a mapped ore reserve or guaranteed deposit. "+POLICY}
