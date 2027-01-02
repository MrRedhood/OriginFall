extends RefCounted
## A seeded game spring microfeature, separate from all river/lake stock.
## Wet, sheltered mid-slope terrain supplies a small local replenishing
## water pool. This is NOT a simulation of aquifers, mapped groundwater,
## or a guarantee of real-world potability. Only previously empty V2
## geographic source cells can host this feature.
const RESOURCE:="spring_water"
const POLICY:="virtual_wet_hillside_spring_seep_v1"
const CHANCE:=.025
const MAX_REACH_M:=160.0
const PROBE_M:=48.0
const MIN_SURFACE_DISTANCE_M:=160.0
const MIN_MOISTURE:=.52
const MIN_GRADE_M:=.75
const MAX_GRADE_M:=9.0

static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("sample_base") and world.has_method("valid_location")

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
	if not enabled(world) or not world.valid_location(lat,lon):return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0 or int(base.get("biome",-1)) not in [1,2,3,4,9]:return {}
	if float(base.get("freshwater_distance_m",0.0))<MIN_SURFACE_DISTANCE_M:return {}
	var height:=float(base.get("height",0.0))
	if not is_finite(height) or height<25.0 or height>1800.0 or float(base.get("moisture",0.0))<MIN_MOISTURE:return {}
	# Early independent seeded rejection keeps inactive cells cheap.
	var signature:=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	var climate:Dictionary=world.sample_base(lat,lon,180)
	if float(climate.get("temp",-100.0))<-1.0:return {}
	# Witness an actual continuous local slope with both uphill recharge
	# terrain and downslope drainage; do not call basin or pond water a spring.
	var hillside:=false
	for axis in [Vector2(1,0),Vector2(0,1),Vector2(.70710678,.70710678),Vector2(.70710678,-.70710678)]:
		var a:Array=world.geodesic(lat,lon,PROBE_M*axis.x,PROBE_M*axis.y)
		var b:Array=world.geodesic(lat,lon,-PROBE_M*axis.x,-PROBE_M*axis.y)
		if not world.valid_location(a[0],a[1]) or not world.valid_location(b[0],b[1]):continue
		var f:Dictionary=world.sample_base(a[0],a[1],180)
		var g:Dictionary=world.sample_base(b[0],b[1],180)
		if f.get("water")!="none" or g.get("water")!="none":continue
		var up:Dictionary=f if float(f.height)>float(g.height) else g
		var down:Dictionary=g if up==f else f
		if float(up.get("moisture",0.0))<MIN_MOISTURE:continue
		var rise:=float(up.height)-height
		var fall:=height-float(down.height)
		if rise>=MIN_GRADE_M and fall>=MIN_GRADE_M and rise<=MAX_GRADE_M and fall<=MAX_GRADE_M:hillside=true;break
	if not hillside:return {}
	var capacity:=12+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*9.0),0,8)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"water","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":1,"rate":2,"plant_id":"","evidence":"Seeded V2 wet hillside spring seep. Finite fresh stock replenishes by at most two units per open day; no surface-water conversion or modeled aquifer. "+POLICY}

static func is_spring(d:Dictionary)->bool:
	return d.get("resource_id")==RESOURCE and str(d.get("evidence","")).contains(POLICY)

static func point_accessible(world,lat:float,lon:float,day:int)->bool:
	if not enabled(world) or day<0 or not world.valid_location(lat,lon):return false
	var sample:Dictionary=world.sample(lat,lon,day+180)
	var weather:Dictionary=sample.get("climate",{})
	var cost:=float(sample.get("travel_cost",INF))
	return sample.get("water")=="none" and is_finite(cost) and cost<=4.0 and "steep terrain" not in sample.get("hazards",[]) and not bool(weather.get("storm",true)) and float(weather.get("snow_cover_m",INF))<.25

static func water_open(world,d:Dictionary,day:int)->bool:
	if not is_spring(d) or not point_accessible(world,float(d.lat),float(d.lon),day):return false
	var climate:Dictionary=world.sample(float(d.lat),float(d.lon),day+180).get("climate",{})
	return not bool(climate.get("freeze",true)) and not bool(climate.get("drought",true)) and float(climate.get("humidity",0.0))>=.32

static func route_accessible(world,lat:float,lon:float,d:Dictionary,day:int)->bool:
	if not water_open(world,d,day) or not point_accessible(world,lat,lon,day):return false
	var distance:float=world.distance_m(lat,lon,float(d.lat),float(d.lon))
	if not is_finite(distance) or distance>MAX_REACH_M:return false
	# This helper is used only for the planar V2 encoding. A bounded linear
	# sample checks the actual ground between the observer and the seep.
	var segments:=maxi(1,ceili(distance/10.0))
	for i in range(1,segments):
		var t:=float(i)/float(segments)
		if not point_accessible(world,lerpf(lat,float(d.lat),t),lerpf(lon,float(d.lon),t),day):return false
	return true
