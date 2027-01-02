extends RefCounted
## Additive game geology: finite hand-accessible granite fragments on eligible
## previously-empty dry V2 foothill cells adjacent to actual alpine terrain.
## This procedural placement is not a mapped mineral deposit, quarry, or
## assertion of real bedrock composition. Existing source identities win.
const POLICY:="virtual_mountain_margin_granite_v1"
const RESOURCE:="granite"
const ASSET:="PRS-000129"
const CHANCE:=.35
const REACH_M:=64.0

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.has_method("valid_location") or not world.valid_location(lat,lon):return {}
	# V2 mountain cells have older cobble sources and must never be replaced.
	# Only a dry, relatively high, non-alpine foothill cell is considered.
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1)) not in [2,3,4,5,7] or float(base.get("height",0))<300.0 or float(base.get("moisture",1))>.70:return {}
	var signature:String=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	var mountain:=false
	for i in 8:
		var angle:=float(i)*PI/4.0
		var point:Array=world.geodesic(lat,lon,REACH_M*cos(angle),REACH_M*sin(angle))
		if not world.valid_location(point[0],point[1]):continue
		var witness:Dictionary=world.sample_base(point[0],point[1],180)
		if witness.get("water")=="none" and int(witness.get("biome",-1))==9:
			mountain=true;break
	if not mountain:return {}
	var capacity:=5+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*5.0),0,4)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 procedurally placed finite loose granite fragments in a dry foothill cell adjacent to actual alpine terrain; maximum three units/day, no mapped deposit, quarry or regeneration. "+POLICY}
