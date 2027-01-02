extends RefCounted
## Finite V2 game stock associated with the canonical soil/wetland source.
## The original riverbank and every earlier surface resolver must win first.
## No actual mapped mineral deposit, excavation or regeneration.
const POLICY:="virtual_wetland_margin_ball_clay_v1"
const RESOURCE:="ball_clay"
const CHANCE:=.65
const REACH_M:=96.0

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary,clay_witness:Callable)->Dictionary:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.has_method("valid_location") or not world.valid_location(lat,lon):return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1))!=11 or float(base.get("height",0))<=2.0 or float(base.get("moisture",0))<.44:return {}
	var distance:=float(base.get("freshwater_distance_m",INF))
	if distance<=48.0 or distance>REACH_M:return {}
	var signature:String=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	if not clay_witness.is_valid() or not bool(clay_witness.call(world,lat,lon)):return {}
	var capacity:=5+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*5.0),0,4)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 finite ball clay at otherwise-empty moist wetland soil margin adjoining verified original alluvial clay stock; safe dry-footed access, maximum three units/site/day, no excavation or regeneration. "+POLICY}
