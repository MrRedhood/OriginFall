extends RefCounted
## Additive, deterministic game geology. A new otherwise-empty sedimentary
## cell may expose ONE finite silica-nodule stock if the real older loose
## source authority witnesses nearby limestone. Not a mine/bedrock survey.
const POLICY:="virtual_sedimentary_silica_nodule_v1"
const RESOURCES:=["chert","flint"]
const CHANCE:=.31
const REACH_M:=96.0

static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("sample_base") and world.has_method("valid_location")

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary,limestone_witness:Callable)->Dictionary:
	if not enabled(world) or not world.valid_location(lat,lon) or not limestone_witness.is_valid():return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1))!=11:return {}
	var distance:=float(base.get("freshwater_distance_m",INF))
	if distance<=48.0 or distance>REACH_M*2.0 or float(base.get("height",-1))<=2.0:return {}
	var signature:=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	if not bool(limestone_witness.call(world,lat,lon)):return {}
	# One independently positioned stock, not multiple outputs from a
	# generic pebble or the adjacent limestone identity. No conversion.
	var rid:String=RESOURCES[posmod(signature.substr(8,8).hex_to_int(),RESOURCES.size())]
	var cap:=6+posmod(signature.substr(16,8).hex_to_int(),5)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,rid],"kind":"surface_geology","resource_id":rid,"lat":lat,"lon":lon,"capacity":cap,"interval":0,"rate":0,"plant_id":"","evidence":"V2 seeded finite exposed "+rid+" nodules in an otherwise-empty dry sedimentary margin adjoining an actual earlier limestone source. Three units per site/day; no mapped deposit, quarry, conversion or regeneration. "+POLICY}

static func is_nodule(d:Dictionary)->bool:
	return d.get("resource_id") in RESOURCES and str(d.get("evidence","")).ends_with(POLICY)

static func accessible(world,lat:float,lon:float,day:int)->bool:
	if not enabled(world) or day<0 or not world.valid_location(lat,lon):return false
	var sample:Dictionary=world.sample(lat,lon,180+day)
	var cost:=float(sample.get("travel_cost",INF))
	var weather:Dictionary=sample.get("climate",{})
	return sample.get("water")=="none" and is_finite(cost) and cost<=4.0 and "steep terrain" not in sample.get("hazards",[]) and not bool(weather.get("storm",true)) and float(weather.get("snow_cover_m",INF))<.25

static func route_accessible(world,lat:float,lon:float,d:Dictionary,day:int)->bool:
	if not is_nodule(d) or not accessible(world,lat,lon,day) or not accessible(world,float(d.lat),float(d.lon),day):return false
	var distance:float=world.distance_m(lat,lon,float(d.lat),float(d.lon))
	if not is_finite(distance) or distance>160.0:return false
	var intervals:=maxi(1,ceili(distance/10.0))
	for i in range(1,intervals):
		var t:=float(i)/intervals
		if not accessible(world,lerpf(lat,float(d.lat),t),lerpf(lon,float(d.lon),t),day):return false
	return true
