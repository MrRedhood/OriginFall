extends RefCounted
## Bounded, deterministic interregional land freight for existing player
## depots. This is an abstract freight corridor, not a second settlement,
## road ownership system, full pathfinder or a new source of stock.
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Assets=preload("res://game/scripts/city_haul_catalog.gd")
const MAX_DISTANCE_M:=30000
const MIN_DISTANCE_M:=160
const SAMPLE_STEP_M:=25
const MAX_CORRIDORS:=64
const MAX_CONVOYS_PER_PAIR:=2
const SPEED_M:={Assets.SLEDGE:4000,Assets.BARROW:6000}
const ROUGHNESS:={0:2000,1:1400,2:1100,3:1300,4:1000,5:1100,6:1300,7:1400,8:1800,9:1600,10:1700,11:1500,12:1300,13:1400,14:2000}
const PERISHABLE_DRY:=["dried_fish","smoked_meat","dried_fruit","camp_dried_wild_forage","wheat_flour","barley_flour","milk_powder","corn_starch","pasta"]
const STORABLE_CROPS:=["Grains and crops","Legumes","Nuts and seeds","Crop-specific resources"]

static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in [Coordinates.CONTRACT,Coordinates.PLAY_CONTRACT] and world.has_method("global_meters") and world.has_method("sample_base") and world.side_length_m in [Coordinates.SIDE_M,Coordinates.PLAY_SIDE_M]

static func _region(world,b:Dictionary)->int:
	if not enabled(world) or b.is_empty() or not world.valid_location(float(b.lat),float(b.lon)):return -1
	var m:Array=world.global_meters(float(b.lat),float(b.lon))
	var p:=Coordinates.from_meters(m[0],m[1],world.side_length_m)
	return int(p.get("region_id",-1))

static func endpoints(world,a:Dictionary,b:Dictionary)->Dictionary:
	if not enabled(world) or a.is_empty() or b.is_empty() or a.get("id")==b.get("id"):return {}
	var src:=_region(world,a);var dst:=_region(world,b)
	if src<0 or dst<0 or src==dst:return {}
	var distance:=float(world.distance_m(float(a.lat),float(a.lon),float(b.lat),float(b.lon)))
	if not is_finite(distance) or distance<=MIN_DISTANCE_M or distance>MAX_DISTANCE_M:return {}
	var left:String=str(a.id);var right:String=str(b.id)
	if left>right:
		var temp:=left;left=right;right=temp
	return {"source_region":src,"destination_region":dst,"corridor":"%s:%s"%[left,right],"pair":"%d:%d"%[mini(src,dst),maxi(src,dst)],"distance_m":ceili(distance)}

static func corridor(world,a:Dictionary,b:Dictionary)->Dictionary:
	var result:=endpoints(world,a,b)
	if result.is_empty():return {}
	# Always sample the same orientation for deterministic bidirectional
	# terrain cost. At most 1,201 base-terrain probes; no loaded meshes,
	# region allocation or climate-sized global search.
	var from:Dictionary=a if str(a.id)<str(b.id) else b
	var to:Dictionary=b if from==a else a
	var distance:int=result.distance_m
	var steps:=ceili(float(distance)/SAMPLE_STEP_M)
	var roughness:=0
	var previous_height:=0.0
	for i in range(steps+1):
		var ratio:=float(i)/steps
		var lat:=lerpf(float(from.lat),float(to.lat),ratio)
		var lon:=lerpf(float(from.lon),float(to.lon),ratio)
		var sample:Dictionary=world.sample_base(lat,lon,180)
		if sample.get("water")!="none" or not (sample.get("height") is int or sample.get("height") is float) or not is_finite(float(sample.height)):return {}
		# Conservative dry margin catches narrow water crossings between
		# samples; no bridge/boat is silently inferred. Endpoints must be
		# on dry terrain; a coastal depot may still lie at a real shore.
		if i>0 and i<steps:
			if float(sample.get("freshwater_distance_m",INF))<SAMPLE_STEP_M*.5 or float(sample.get("coast_distance_m",INF))<SAMPLE_STEP_M*.5:return {}
		if i>0 and absf(float(sample.height)-previous_height)>float(distance)/steps*.65:return {}
		previous_height=float(sample.height)
		var biome:=int(sample.get("biome",-1))
		if not ROUGHNESS.has(biome):return {}
		roughness+=int(ROUGHNESS[biome])
	result["roughness_permille"]=ceili(float(roughness)/float(steps+1))
	return result

static func speed(geometry:Dictionary,vehicle:String)->int:
	if geometry.is_empty() or not SPEED_M.has(vehicle):return 0
	return floori(float(SPEED_M[vehicle])*1000.0/float(geometry.roughness_permille))

static func spoilage_rate(catalog,resource:String)->int:
	if not catalog.has_resource(resource):return -1
	if resource in PERISHABLE_DRY:return 25
	var category:String=str(catalog.resource(resource).get("category",""))
	if category in STORABLE_CROPS:return 10
	return 0

static func loss(units:int,rate:int,dispatch_day:int,resolved_day:int)->int:
	if units<=0 or rate<0 or dispatch_day<0 or resolved_day<dispatch_day:return 0
	# Include first travel shift and waiting/return days; use bounded
	# integer math. Spoilage is charged once at physical final receipt.
	return mini(units,units*rate*(resolved_day-dispatch_day+1)/1000)

static func freight_fee(distance_m:int)->int:
	return ceili(float(distance_m)/Coordinates.REGION_M) if distance_m>MIN_DISTANCE_M and distance_m<=MAX_DISTANCE_M else 0

static func weather_open(world,a:Dictionary,b:Dictionary,progress:int,next_progress:int,distance:int,day:int)->bool:
	if distance<=0:return false
	# The immutable dry corridor was surveyed when the route was admitted.
	# Re-evaluate climate at the committed departure/midpoint/arrival of
	# this shift. Storms delay travel; panning or rendering never changes it.
	for moved in [progress,(progress+next_progress)/2.0,next_progress]:
		var t:=clampf(float(moved)/distance,0.0,1.0)
		var sample:Dictionary=world.sample(lerpf(float(a.lat),float(b.lat),t),lerpf(float(a.lon),float(b.lon),t),180+day)
		if sample.get("water")!="none" or bool(sample.get("climate",{}).get("storm",false)) or "storm" in sample.get("hazards",[]):return false
	return true
