extends RefCounted
## Additive V2 game geology, not a mapped deposit. The caller must have
## exhausted all existing source resolvers before considering these finite
## loose volcanic fragments. No change to terrain or legacy sphere stock.
const POLICY:="virtual_volcanic_margin_pumice_v1"
const RESOURCE:="pumice"
const CHANCE:=.42
const REACH_M:=96.0

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.has_method("valid_location") or not world.valid_location(lat,lon):return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1)) in [0,8,10,14]:return {}
	if float(base.get("height",0))<100.0 or float(base.get("moisture",1))>.70:return {}
	var signature:String=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	var volcanic:=false
	for i in 8:
		var angle:=float(i)*PI/4.0
		var p:Array=world.geodesic(lat,lon,REACH_M*cos(angle),REACH_M*sin(angle))
		if not world.valid_location(p[0],p[1]):continue
		var witness:Dictionary=world.sample_base(p[0],p[1],180)
		if witness.get("water")=="none" and int(witness.get("biome",-1))==10:
			volcanic=true;break
	if not volcanic:return {}
	var capacity:=4+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*5.0),0,4)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 finite procedural loose pumice fragments at a dry volcanic terrain margin, maximum three units/day; no quarry, mapped deposit or regeneration. "+POLICY}
