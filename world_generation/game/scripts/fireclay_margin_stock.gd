extends RefCounted
## Additive V2 game geology. Finite loose sedimentary fragments near an
## existing verified clay bank; no excavation, mapped deposit or regeneration.
const POLICY:="virtual_sedimentary_margin_fireclay_v1"
const RESOURCE:="fireclay"
const CHANCE:=.42
const REACH_M:=96.0

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary,clay_witness:Callable)->Dictionary:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.has_method("valid_location") or not world.valid_location(lat,lon):return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1))!=11 or float(base.get("height",0))<=2.0:return {}
	var distance:=float(base.get("freshwater_distance_m",INF))
	if distance<=48.0 or distance>REACH_M:return {}
	var signature:String=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	if not clay_witness.is_valid() or not bool(clay_witness.call(world,lat,lon)):return {}
	var capacity:=6+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*4.0),0,3)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 finite loose fireclay fragments at an otherwise-empty dry sedimentary margin adjoining verified existing alluvial clay stock; maximum three units/site/day. No quarry or regeneration. "+POLICY}
