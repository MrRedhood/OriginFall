extends RefCounted
## Bounded CPU-only survey of the actual seeded 500 km virtual authority.
## Never changes terrain, opens saves, reserves land or spawns residents.
## Landscape filters select a legal proposed starting point, not a new map type.
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Coord=preload("res://game/scripts/virtual_world_coordinates.gd")
const Climate=preload("res://game/scripts/virtual_world_environment.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Starts=preload("res://game/scripts/virtual_start_presets.gd")
const PREFERENCES=["balanced","river","forest","grassland","highland","dry"]
const NAMES={"balanced":"Balanced settlement","river":"Freshwater valley","forest":"Forest terrain","grassland":"Open grassland","highland":"Highland terrain","dry":"Dryland"}
const DETAILS={"balanced":"Looks for suitable dry land, favoring forest/grassland and nearby freshwater.","river":"Requires dry, approved ground within 150 m of actual freshwater.","forest":"Requires an actual rainforest, temperate forest or boreal forest biome.","grassland":"Requires an actual grassland or savanna biome.","highland":"Requires an actual mountain or rocky plateau biome and camp-approved slope.","dry":"Requires an actual desert or savanna biome; nearby freshwater is not guaranteed."}
const OVERVIEW_SIZE:=72
const LOCAL_SIZE:=112
const SITE_SIDE_M:=12000
const MAX_CANDIDATES:=48

var _mutex:=Mutex.new()
var _cancelled:=false

func cancel()->void:
	_mutex.lock();_cancelled=true;_mutex.unlock()

func cancelled()->bool:
	_mutex.lock();var yes:=_cancelled;_mutex.unlock()
	return yes

static func valid_preference(value:Variant)->bool:return value is String and value in PREFERENCES

static func valid_seed(value:String)->bool:
	return value.length()<=20 and value.is_valid_int() and str(value.to_int())==value and value!="0"

static func _whole(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and floorf(float(value))==float(value) and float(value)>=low and float(value)<=high

static func valid_region(value:Variant)->bool:return _whole(value,0,Coord.PLAY_REGION_COUNT*Coord.PLAY_REGION_COUNT-1)

static func preference_matches(row:Dictionary,preference:String)->bool:
	if row.get("water")!="none":return false
	var b:=int(row.get("biome",-1))
	match preference:
		"balanced":return b>=1 and b!=8 and b!=14
		"river":return float(row.get("freshwater_distance_m",INF))<=150.0
		"forest":return b in [1,2,3]
		"grassland":return b in [4,5]
		"highland":return b in [9,13]
		"dry":return b in [5,6]
	return false

static func valid_site_payload(site:Variant,seed:int,climate:String)->bool:
	if not site is Dictionary or site.size()!=8 or site.get("schema")!=2 or site.get("world_km")!=500 or not site.get("seed") is String or site.seed!=str(seed) or seed==0 or not Climate.valid_climate(climate) or site.get("climate")!=climate or not valid_preference(site.get("terrain")):return false
	if not valid_region(site.get("region_id")) or not _whole(site.get("x_m"),0,Coord.PLAY_SIDE_M-1) or not _whole(site.get("z_m"),0,Coord.PLAY_SIDE_M-1):return false
	var address:=Coord.from_meters(float(site.x_m),float(site.z_m),Coord.PLAY_SIDE_M)
	return not address.is_empty() and int(address.region_id)==int(site.region_id)

static func resolve_site(world,site:Variant)->Array:
	if world==null or not world.has_method("climate_scenario") or world.side_length_m!=Coord.PLAY_SIDE_M or not valid_site_payload(site,world.world_seed,world.climate_scenario()):return []
	var p:Array=world.from_global_meters(float(site.x_m),float(site.z_m))
	if p.size()!=2 or not world.valid_location(p[0],p[1]) or not preference_matches(world.sample(p[0],p[1],0),str(site.terrain)) or not Camp.site(world,p[0],p[1]).is_empty():return []
	return p

static func region_at(uv:Vector2)->int:
	if not uv.is_finite() or uv.x<0 or uv.y<0 or uv.x>=1 or uv.y>=1:return -1
	return clampi(floori(uv.y*Coord.PLAY_REGION_COUNT),0,Coord.PLAY_REGION_COUNT-1)*Coord.PLAY_REGION_COUNT+clampi(floori(uv.x*Coord.PLAY_REGION_COUNT),0,Coord.PLAY_REGION_COUNT-1)

static func _bounds(region:int)->Rect2i:
	if region<0:return Rect2i(0,0,Coord.PLAY_SIDE_M,Coord.PLAY_SIDE_M)
	return Rect2i((region%Coord.PLAY_REGION_COUNT)*Coord.REGION_M,floori(float(region)/Coord.PLAY_REGION_COUNT)*Coord.REGION_M,Coord.REGION_M,Coord.REGION_M)

static func _color(world,row:Dictionary)->Color:
	if row.get("water")!="none":return Color("#427f9b")
	return Color(world.environment.profiles[Virtual.PROFILE_FOR_BIOME[int(row.biome)]].color)

static func _rank(row:Dictionary,preference:String)->float:
	var fresh:=minf(200000.0,float(row.get("freshwater_distance_m",INF)))
	var b:=int(row.get("biome",-1));var water:=str(row.get("water",""))
	if preference=="river":
		if water in ["ocean","outside world"]:return INF
		return absf(fresh-80.0)+(180.0 if water!="none" else 0.0)
	if not preference_matches(row,preference):return INF
	if preference=="balanced":return fresh+(0.0 if b in [2,3,4] else 5000.0 if b in [1,5,11] else 30000.0)
	return fresh

static func _ray_point(x:int,z:int)->Vector2i:return Vector2i(x,z)

func _try_site(world,at:Vector2i,preference:String,bounds:Rect2i)->Vector2i:
	if not bounds.has_point(at) or cancelled():return Vector2i(-1,-1)
	var base:Dictionary=world.terrain.sample(at.x,at.y)
	if not preference_matches(base,preference):return Vector2i(-1,-1)
	var p:Array=world.from_global_meters(at.x,at.y)
	if not Camp.site(world,p[0],p[1]).is_empty():return Vector2i(-1,-1)
	return at

func _refine_river(world,at:Vector2i,bounds:Rect2i,regional:bool)->Vector2i:
	# Use only the terrain authority's freshwater distance, not a second
	# equation for river shapes. Seek suitable dry land, not a water cell.
	var best:=at
	var initial:=1024 if regional else 8192
	var step:=initial
	while step>=16:
		if cancelled():return Vector2i(-1,-1)
		var winner:=best;var best_score:=INF
		for dz in [-1,0,1]:
			for dx in [-1,0,1]:
				var p:=best+Vector2i(dx*step,dz*step)
				if not bounds.has_point(p):continue
				var row:Dictionary=world.terrain.sample(p.x,p.y)
				if preference_matches(row,"river"):
					var legal:=_try_site(world,p,"river",bounds)
					if legal.x>=0:return legal
				var score:=_rank(row,"river")
				if score<best_score:
					best_score=score;winner=p
		best=winner;step=step/2
	return _try_site(world,best,"river",bounds)

func _find_site(world,preference:String,region:int,candidates:Array)->Vector2i:
	var bounds:=_bounds(region)
	# Verified authored recommendation is only an optional balanced/river
	# candidate; its actual current terrain and legal site are rechecked.
	if region<0 and preference in ["balanced","river"]:
		var suggested:=Starts.point(world)
		if not suggested.is_empty():
			var xy:Array=world.global_meters(suggested[0],suggested[1])
			var exact:=Vector2i(roundi(xy[0]),roundi(xy[1]))
			var approved:=_try_site(world,exact,preference,bounds)
			if approved.x>=0:return approved
	candidates.sort_custom(func(a,b):return float(a[2])<float(b[2]) if a[2]!=b[2] else (a[0]<b[0] if a[0]!=b[0] else a[1]<b[1]))
	for i in mini(MAX_CANDIDATES,candidates.size()):
		if cancelled():return Vector2i(-1,-1)
		var row:Array=candidates[i]
		var at:=Vector2i(int(row[0]),int(row[1]))
		if preference=="river":
			var refined:=_refine_river(world,at,bounds,region>=0)
			if refined.x>=0:return refined
		else:
			for off in [Vector2i.ZERO,Vector2i(48,0),Vector2i(-48,0),Vector2i(0,48),Vector2i(0,-48),Vector2i(96,96),Vector2i(-96,-96)]:
				var approved:=_try_site(world,at+off,preference,bounds)
				if approved.x>=0:return approved
	return Vector2i(-1,-1)

static func _mark(image:Image,bounds:Rect2i,at:Vector2i)->void:
	if image==null or not bounds.has_point(at):return
	var width:=image.get_width();var height:=image.get_height()
	var x:=clampi(floori(float(at.x-bounds.position.x)*width/bounds.size.x),0,width-1)
	var y:=clampi(floori(float(at.y-bounds.position.y)*height/bounds.size.y),0,height-1)
	# High contrast, small original crosshair; no marker may imply ownership.
	for d in [-3,-2,-1,0,1,2,3]:
		if x+d>=0 and x+d<width:image.set_pixel(x+d,y,Color("#f4e0a5"))
		if y+d>=0 and y+d<height:image.set_pixel(x,y+d,Color("#f4e0a5"))
	image.set_pixel(x,y,Color("#241e1b"))

func _raster(world,bounds:Rect2i,size:int,preference:String,candidates:Array,collect:bool)->Image:
	var pixels:=PackedByteArray();pixels.resize(size*size*3)
	for z in size:
		if cancelled():return null
		var gz:=bounds.position.y+floori((float(z)+.5)*bounds.size.y/size)
		var scanline:PackedFloat64Array=world.terrain.channel_row(gz)
		for x in size:
			var gx:=bounds.position.x+floori((float(x)+.5)*bounds.size.x/size)
			var row:Dictionary=world.terrain.sample(gx,gz,scanline)
			var c:=_color(world,row);var at:=(z*size+x)*3
			pixels[at]=roundi(c.r*255.0);pixels[at+1]=roundi(c.g*255.0);pixels[at+2]=roundi(c.b*255.0)
			if collect:
				var score:=_rank(row,preference)
				if is_finite(score):candidates.append([gx,gz,score])
	return Image.create_from_data(size,size,false,Image.FORMAT_RGB8,pixels)

func generate(seed:int,climate:String,preference:String,region:int=-1)->Dictionary:
	if seed==0 or not Climate.valid_climate(climate) or not valid_preference(preference) or (region!=-1 and not valid_region(region)):return {"ok":false,"reason":"Invalid seed, climate, landscape or region."}
	var world:=Virtual.new()
	if not world.configure_virtual(seed,Coord.PLAY_SIDE_M,7,Virtual.FLORA_INDUSTRIAL_FIELDS,climate):return {"ok":false,"reason":"Seeded terrain could not be prepared."}
	var start_ms:=Time.get_ticks_msec()
	var candidates:Array=[]
	var global_image:=_raster(world,_bounds(-1),OVERVIEW_SIZE,preference,candidates,region<0)
	if global_image==null or cancelled():return {"ok":false,"cancelled":true}
	if region>=0:
		var b:=_bounds(region)
		# 13×13 regional sample grid; only 48 highest-ranked candidates
		# can request precise 18m camp-footprint validation/refinement.
		for z in 13:
			if cancelled():return {"ok":false,"cancelled":true}
			for x in 13:
				var gx:=b.position.x+floori((float(x)+.5)*b.size.x/13.0)
				var gz:=b.position.y+floori((float(z)+.5)*b.size.y/13.0)
				var row:Dictionary=world.terrain.sample(gx,gz)
				var score:=_rank(row,preference)
				if is_finite(score):candidates.append([gx,gz,score])
	var at:=_find_site(world,preference,region,candidates)
	if cancelled():return {"ok":false,"cancelled":true}
	var result:Dictionary={"ok":false,"seed":str(seed),"climate":climate,"terrain":preference,"selected_region":region,"overview":global_image,"reason":"No suitable starting point found in this bounded survey. Change landscape, seed or region."}
	if at.x<0:
		if region>=0:
			var b:=_bounds(region)
			var origin:=Vector2i(clampi(b.get_center().x-SITE_SIDE_M/2,0,Coord.PLAY_SIDE_M-SITE_SIDE_M),clampi(b.get_center().y-SITE_SIDE_M/2,0,Coord.PLAY_SIDE_M-SITE_SIDE_M))
			result["local"]=_raster(world,Rect2i(origin,Vector2i(SITE_SIDE_M,SITE_SIDE_M)),LOCAL_SIZE,preference,[],false)
		result["elapsed_ms"]=Time.get_ticks_msec()-start_ms
		return result
	var address:=Coord.from_meters(at.x,at.y,Coord.PLAY_SIDE_M)
	var site:Dictionary={"schema":2,"world_km":500,"seed":str(seed),"climate":climate,"terrain":preference,"region_id":int(address.region_id),"x_m":at.x,"z_m":at.y}
	var p:=resolve_site(world,site)
	if p.is_empty():return result
	# Live independent settlement weather starts at July model day 180.
	var sample:Dictionary=world.sample(p[0],p[1],180)
	var origin:=Vector2i(clampi(at.x-SITE_SIDE_M/2,0,Coord.PLAY_SIDE_M-SITE_SIDE_M),clampi(at.y-SITE_SIDE_M/2,0,Coord.PLAY_SIDE_M-SITE_SIDE_M))
	var local_bounds:=Rect2i(origin,Vector2i(SITE_SIDE_M,SITE_SIDE_M))
	var image:=_raster(world,local_bounds,LOCAL_SIZE,preference,[],false)
	if image==null or cancelled():return {"ok":false,"cancelled":true}
	_mark(global_image,_bounds(-1),at);_mark(image,local_bounds,at)
	result.merge({"ok":true,"site":site,"local":image,"reason":"","summary":{"biome":Virtual.BIOMES[int(sample.biome)],"height":float(sample.height),"temperature":float(sample.temp),"freshwater_m":float(sample.freshwater_distance_m),"soil":str(sample.get("soil_type",""))},"elapsed_ms":Time.get_ticks_msec()-start_ms},true)
	return result
