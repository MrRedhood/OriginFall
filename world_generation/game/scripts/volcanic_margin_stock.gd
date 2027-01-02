extends RefCounted
## Optional additive surface stock in V2 virtual terrain. The caller must
## first establish that the exact old loose-source cell has no stock. No
## existing rock pool is reclassified, and no geological deposit is inferred.
const POLICY:="virtual_volcanic_margin_obsidian_v1"
const RESOURCE:="obsidian"
const ASSET:="PRS-000131"
const CHANCE:=.28
const REACH_M:=64.0

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.has_method("valid_location") or not world.valid_location(lat,lon):return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1))==10:return {}
	# Dry, rocky volcanic fringe, never water, ice, grassland of arbitrary
	# composition, mountain ore or sediment deposit. The modeled volcanic
	# terrain has a true neighboring witness in the V2 base terrain.
	if float(base.get("height",0))<150.0 or float(base.get("moisture",1))>.66 or int(base.get("biome",-1)) in [0,8,14]:return {}
	var signature:String=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	var volcanic:=false
	# Eight short probes with actual terrain samples, no region scan.
	for i in 8:
		var angle:=float(i)*PI/4.0
		var point:Array=world.geodesic(lat,lon,REACH_M*cos(angle),REACH_M*sin(angle))
		if not world.valid_location(point[0],point[1]):continue
		var witness:Dictionary=world.sample_base(point[0],point[1],180)
		if witness.get("water")=="none" and int(witness.get("biome",-1))==10:
			volcanic=true;break
	if not volcanic:return {}
	var capacity:=2+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*5.0),0,4)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 seeded loose obsidian fragments at an actual dry volcanic terrain margin; finite hand collection (maximum three units/day), no ore deposit, no quarry or regeneration. "+POLICY}
