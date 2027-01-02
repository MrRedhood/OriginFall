extends RefCounted
## Additive V2 game geology only. A newly eligible, otherwise-unassigned
## source cell may expose a finite loose stock. Terrain adjacency is required
## and no existing stock identity is rerolled, created by a building or mined
## from a generic pebble. No mapped deep deposit or real-world mineral claim.
const POLICY:="virtual_industrial_outcrop_v1"
const RESOURCES:=["gypsum_rock","native_copper","cassiterite","kaolin_clay"]
const Ore=preload("res://game/scripts/ore_weathering_stock.gd")
const NativeRock=preload("res://game/scripts/native_surface_rock_stock.gd")
const ALL_RESOURCES:=RESOURCES+Ore.RESOURCES+NativeRock.RESOURCES
const CHANCE:=.28
const REACH_M:=96.0
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const METAL_MIN_RANK:={"native_copper":2,"cassiterite":3,"chalcopyrite_ore":3,"bornite_ore":3,"chalcocite_ore":3,"malachite_ore":3,"azurite_ore":3,"cassiterite_ore":3,"gypsum_ore":3,"kaolinite_ore":3,"magnetite_ore":3,"hematite_ore":3,"goethite_ore":3}
const DETAILS:={
	"gypsum_rock":"Nearby: finite V2 exposed gypsum fragments in an otherwise-empty dry sedimentary margin adjoining actual existing limestone stock.",
	"native_copper":"Nearby: finite V2 native-copper fragments in an otherwise-empty dry volcanic fringe adjoining actual volcanic terrain.",
	"cassiterite":"Nearby: finite V2 cassiterite fragments in an otherwise-empty dry foothill adjoining actual existing granite stock.",
	"kaolin_clay":"Nearby: finite V2 weathered kaolin-clay pockets in otherwise-empty humid foothill cells adjoining actual earlier granite fragments."
}
static func detail(resource:String)->String:return str(DETAILS.get(resource,"")) if resource in RESOURCES else Ore.detail(resource) if resource in Ore.RESOURCES else NativeRock.detail(resource) if resource in NativeRock.RESOURCES else ""
static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("sample_base") and world.has_method("valid_location")
static func _volcanic_witness(world,lat:float,lon:float)->bool:
	for i in 8:
		var angle:=float(i)*TAU/8.0
		var point:Array=world.geodesic(lat,lon,64.0*cos(angle),64.0*sin(angle))
		if not world.valid_location(point[0],point[1]):continue
		var witness:Dictionary=world.sample_base(point[0],point[1],180)
		if witness.get("water")=="none" and int(witness.get("biome",-1))==10:return true
	return false
static func candidate(world,row:int,col:int,lat:float,lon:float,base:Dictionary,limestone_witness:Callable,granite_witness:Callable)->Dictionary:
	if not enabled(world) or not world.valid_location(lat,lon) or not limestone_witness.is_valid() or not granite_witness.is_valid():return {}
	if base.get("water")!="none" or int(base.get("ocean",0))!=0:return {}
	var biome:=int(base.get("biome",-1))
	var height:=float(base.get("height",0))
	var moisture:=float(base.get("moisture",1))
	var distance:=float(base.get("freshwater_distance_m",INF))
	var sedimentary:=biome==11 and height>2.0 and distance>48.0 and distance<=192.0
	var volcanic:=biome not in [0,8,10,14] and height>=150.0 and moisture<=.66
	var foothill:=biome in [2,3,4,5,7] and height>=300.0 and moisture<=.7
	var signature:=("%s:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
	var resource:=""
	# Earlier three outcrop policies retain first selection and unchanged
	# deterministic signature; only a previously empty cell may add clay.
	if (sedimentary or volcanic or foothill) and float(signature.left(8).hex_to_int())/4294967296.0<CHANCE:
		if sedimentary and bool(limestone_witness.call(world,lat,lon)):resource="gypsum_rock"
		elif volcanic and _volcanic_witness(world,lat,lon):resource="native_copper"
		elif foothill and bool(granite_witness.call(world,lat,lon)):resource="cassiterite"
	if resource.is_empty() and biome in [2,3,4,5,7] and height>=150.0 and moisture>=.50 and distance>48.0:
		var clay_signature:=("%s:kaolin:%s:%d:%d"%[POLICY,str(world.world_seed),row,col]).sha256_text()
		if float(clay_signature.left(8).hex_to_int())/4294967296.0<.28 and bool(granite_witness.call(world,lat,lon)):
			resource="kaolin_clay";signature=clay_signature
	if resource.is_empty():return {}
	var capacity:=6+posmod(signature.substr(8,8).hex_to_int(),5)
	return {"id":"SITE:%s:%d:%d:%s"%[str(world.world_seed),row,col,resource],"kind":"surface_geology","resource_id":resource,"lat":lat,"lon":lon,"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":str(DETAILS[resource])+" Max three units per site/day; no deep deposit, quarry, guaranteed spawn or regeneration. "+POLICY}
static func is_outcrop(d:Dictionary)->bool:
	return (d.get("resource_id") in RESOURCES and str(d.get("evidence","")).ends_with(POLICY)) or Ore.is_ore(d) or NativeRock.is_rock(d)
static func accessible(world,lat:float,lon:float,day:int)->bool:
	if not enabled(world) or day<0 or not world.valid_location(lat,lon):return false
	var sample:Dictionary=world.sample(lat,lon,180+day)
	var travel:=float(sample.get("travel_cost",INF))
	var weather:Dictionary=sample.get("climate",{})
	return sample.get("water")=="none" and is_finite(travel) and travel<=4.0 and "steep terrain" not in sample.get("hazards",[]) and not bool(weather.get("storm",true)) and float(weather.get("snow_cover_m",INF))<.25
static func route_accessible(world,lat:float,lon:float,d:Dictionary,day:int)->bool:
	if not is_outcrop(d) or not accessible(world,lat,lon,day) or not accessible(world,float(d.lat),float(d.lon),day):return false
	var distance:float=world.distance_m(lat,lon,float(d.lat),float(d.lon))
	if not is_finite(distance) or distance>160.0:return false
	var intervals:=maxi(1,ceili(distance/10.0))
	for i in range(1,intervals):
		var t:=float(i)/intervals
		if not accessible(world,lerpf(lat,float(d.lat),t),lerpf(lon,float(d.lon),t),day):return false
	return true

## No advanced metal receipt before the actual elapsed milestone AND paid
## buildings. Rebuild a bounded sorted completion-hour proof once per
## restore, not once per source. Historical demolished structures can count
## because their original paid stages remain; paths never count as ordinary
## currently completed structures. Prior saves without outcrop receipts skip.
static func validate_era_history(receipts:Dictionary,construction,stock,settler,days:Array,targets:Array)->bool:
	var first:Dictionary={}
	for r in receipts.values():
		var resource:=str(r.get("resource_id",""))
		if not METAL_MIN_RANK.has(resource):continue
		var rank:int=METAL_MIN_RANK[resource]
		if settler==null or rank>=days.size() or rank>=targets.size() or int(r.day)<int(days[rank]):return false
		var hour:int=int(r.production_hour)
		first[rank]=mini(int(first.get(rank,hour)),hour)
	if first.is_empty():return true
	var completions:Array[int]=[]
	for row in construction.list_instances(true):
		var demolished:bool=row.has("demolition")
		if not demolished and (row.status not in ["complete","repairing"] or Footpath.is_route(str(row.definition_id))):continue
		var d:Dictionary=construction.definition(str(row.definition_id))
		if d.is_empty() or d.stages.is_empty():continue
		var receipt:Dictionary=stock.reservation("build:"+str(row.id)+":stage:"+str(d.stages.size()-1))
		if receipt.get("status")!="consumed":continue
		# For historical receipts that explicitly lack a timestamp, the
		# validated record's last_day is a conservative upper bound. It
		# never grants a pre-placement completion.
		var hour:int=int(receipt.get("hour",-1))
		if hour<0:hour=int(row.last_day)*24
		completions.append(hour)
	completions.sort()
	for rank in first:
		var count:int=int(targets[rank])
		if count>0 and (count>completions.size() or completions[count-1]>int(first[rank])):return false
	return true
