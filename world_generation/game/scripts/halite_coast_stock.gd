extends RefCounted
## Seeded finite dry salt-crust microfeature at an evaporative marine
## margin. A real sampled ocean shore is required; no freshwater, lake
## salt assumption, extraction machine, or sea-water conversion.
const RESOURCE:="halite"
const POLICY:="virtual_arid_marine_salt_crust_v1"
const CHANCE:=.20
const MAX_MOISTURE:=.42
const MIN_TEMP:=18.0
const COAST_REACH_M:=96.0

static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("sample_base") and world.has_method("valid_location")

static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary)->Dictionary:
	if not enabled(world) or not world.valid_location(lat,lon):return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0:return {}
	var h:=float(base.get("height",-1.0))
	if not is_finite(h) or h<=0.0 or h>5.0 or float(base.get("freshwater_distance_m",0.0))<160.0 or float(base.get("moisture",1.0))>MAX_MOISTURE:return {}
	var signature:=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	if float(signature.left(8).hex_to_int())/4294967296.0>=CHANCE:return {}
	var annual:Dictionary=world.sample_base(lat,lon,180)
	if float(annual.get("temp",-100.0))<MIN_TEMP:return {}
	# Independently witness actual marine water and low-relief margins.
	# The procedural game crust is finite, never assumed from a coastal label.
	var marine:=false
	var land_flats:=0
	for i in 8:
		var angle:=float(i)*PI/4.0
		var near:Array=world.geodesic(lat,lon,32.0*cos(angle),32.0*sin(angle))
		if world.valid_location(near[0],near[1]):
			var s:Dictionary=world.sample_base(near[0],near[1],180)
			if s.get("water")=="none" and absf(float(s.height)-h)<=1.0:land_flats+=1
			if s.get("water")=="ocean" and int(s.get("ocean",0))!=0:marine=true
		if not marine:
			var far:Array=world.geodesic(lat,lon,COAST_REACH_M*cos(angle),COAST_REACH_M*sin(angle))
			if world.valid_location(far[0],far[1]):
				var s:Dictionary=world.sample_base(far[0],far[1],180)
				if s.get("water")=="ocean" and int(s.get("ocean",0))!=0:marine=true
	if not marine or land_flats<3:return {}
	var capacity:=6+clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*5.0),0,4)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,RESOURCE],"kind":"surface_geology","resource_id":RESOURCE,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"V2 seeded finite evaporite salt crust on an otherwise-empty dry warm low-relief marine margin with sampled sea nearby; maximum three units/day, no ocean-water conversion, mine or regeneration. "+POLICY}

static func is_crust(d:Dictionary)->bool:
	return d.get("resource_id")==RESOURCE and str(d.get("evidence","")).contains(POLICY)

static func accessible(world,lat:float,lon:float,day:int)->bool:
	if not enabled(world) or day<0 or not world.valid_location(lat,lon):return false
	var sample:Dictionary=world.sample(lat,lon,day+180)
	var weather:Dictionary=sample.get("climate",{})
	var cost:=float(sample.get("travel_cost",INF))
	return sample.get("water")=="none" and is_finite(cost) and cost<=4.0 and "steep terrain" not in sample.get("hazards",[]) and not bool(weather.get("storm",true)) and not bool(weather.get("freeze",true)) and float(weather.get("snow_cover_m",INF))<.25

static func route_accessible(world,lat:float,lon:float,d:Dictionary,day:int)->bool:
	if not is_crust(d) or not accessible(world,lat,lon,day) or not accessible(world,float(d.lat),float(d.lon),day):return false
	var distance:float=world.distance_m(lat,lon,float(d.lat),float(d.lon))
	if not is_finite(distance) or distance>160.0:return false
	var segments:=maxi(1,ceili(distance/10.0))
	for i in range(1,segments):
		var t:=float(i)/float(segments)
		if not accessible(world,lerpf(lat,float(d.lat),t),lerpf(lon,float(d.lon),t),day):return false
	return true
