extends RefCounted
## Additive game geology, not mapped real-world geology. Only previously
## empty dry sedimentary margins of an actual V2 freshwater channel/lake.
const POLICY:="virtual_sedimentary_margin_limestone_v1"
const RESOURCE:="limestone"
const CHANCE:=.18
const REACH_M:=96.0

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.has_method("valid_location") or not world.has_method("sample_base") or not world.valid_location(lat,lon):return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1))!=11 or float(base.get("height",0))<=2.0:return {}
	var distance:=float(base.get("freshwater_distance_m",INF))
	if distance<=48.0 or distance>REACH_M:return {}
	var signature:String=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	var freshwater:=false
	for i in 8:
		var angle:=float(i)*PI/4.0
		var point:Array=world.geodesic(lat,lon,REACH_M*cos(angle),REACH_M*sin(angle))
		if not world.valid_location(point[0],point[1]):continue
		var witness:Dictionary=world.sample_base(point[0],point[1],180)
		if witness.get("water") in ["river","freshwater lake"]:
			freshwater=true;break
	if not freshwater:return {}
	var capacity:=6+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*4.0),0,3)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 seeded finite loose limestone fragments at an otherwise-empty dry sedimentary freshwater margin; maximum three units/day, no mapped deposit, quarry or regeneration. "+POLICY}
