extends "res://planet_world.gd"
## Planar world authority using legacy angular pairs only as a compatibility
## wire encoding for already-tested independent ecology/construction codecs.
## New worlds never allocate, read or generate the old 10T km² spherical atlas.
const Coordinates = preload("res://game/scripts/virtual_world_coordinates.gd")
const VirtualTerrain = preload("res://game/scripts/virtual_terrain.gd")
const VirtualEnvironment = preload("res://game/scripts/virtual_world_environment.gd")
var side_length_m: int = Coordinates.SIDE_M
var fauna_roster_revision:int=0
const PROFILE_FOR_BIOME := [32,5,6,7,1,4,8,15,14,12,16,24,26,20,40]
var terrain := VirtualTerrain.new()
var origin_chunk := Vector2i.ZERO

static func atlas_identity(seed: int, side_m: int = Coordinates.SIDE_M) -> String:
	return ("%s:%s" % [Coordinates.contract_for(side_m),str(seed)]).sha256_text()

func fauna_revision()->int:return fauna_roster_revision

func virtual_contract() -> String:
	return Coordinates.contract_for(side_length_m)

func climate_scenario()->String:
	return environment.climate_id

func configure_virtual(seed: int, side_m: int = Coordinates.SIDE_M, fauna_revision:int=0,flora_version:int=FLORA_SEED_STOCK,climate_id:String="temperate") -> bool:
	if not VirtualEnvironment.valid_climate(climate_id) or (side_m==Coordinates.LEGACY_SIDE_M and climate_id!="temperate"):return false
	if not Coordinates.supported_side(side_m) or fauna_revision not in [0,1,2,3,4,5,6,7] or flora_version not in [FLORA_SEED_STOCK,FLORA_WILD_EXPANSION,FLORA_BOTANICAL_CLIPPING,FLORA_VEGETABLE_SEEDS,FLORA_SPECIALTY_FIELDS,FLORA_PERENNIAL_ORCHARDS,FLORA_WIDER_ORCHARDS,FLORA_INDUSTRIAL_FIELDS] or (side_m==Coordinates.LEGACY_SIDE_M and (fauna_revision!=0 or flora_version!=FLORA_SEED_STOCK)):return false
	fauna_roster_revision=fauna_revision
	side_length_m=side_m
	world_seed = seed
	reference_mode = false
	_flora_revision = flora_version
	atlas = ("%s:%s" % [virtual_contract(),str(seed)]).to_utf8_buffer()
	features.seasons.assign(["Spring","Summer","Autumn","Winter","Wet season","Dry season"])
	features.oceans.assign([{"id":1,"name":"Coastal water"}])
	environment = VirtualEnvironment.new()
	if not environment.configure_virtual(seed,climate_id):return false
	terrain.configure(seed,side_length_m)
	set_anchor(0.0,0.0)
	return true

func from_global_meters(x: float, z: float) -> Array[float]:
	return Coordinates.to_geo(x,z,side_length_m)

func global_meters(lat: float, lon: float) -> Array[float]:
	return Coordinates.from_geo(lat,lon,side_length_m)

func valid_location(lat: float, lon: float) -> bool:
	var point := Coordinates.from_geo(lat,lon,side_length_m)
	return Coordinates.inside(point[0],point[1],side_length_m)

func cell(lat: float, lon: float) -> Vector2i:
	var point := Coordinates.from_geo(lat,lon,side_length_m)
	return Vector2i(clampi(floori(point[0]/side_length_m*WIDTH),0,WIDTH-1),clampi(floori((side_length_m-point[1])/side_length_m*HEIGHT),0,HEIGHT-1))

func center(c: Vector2i) -> Array[float]:
	return Coordinates.to_geo((c.x+.5)*side_length_m/WIDTH,side_length_m-(c.y+.5)*side_length_m/HEIGHT,side_length_m)

func field(c: Vector2i) -> Dictionary:
	var point := center(c)
	return sample_base(point[0],point[1],180)

func geodesic(lat: float, lon: float, east_m: float, north_m: float) -> Array[float]:
	return [lat+north_m/Coordinates.COMPAT_RADIUS,lon+east_m/Coordinates.COMPAT_RADIUS]

func distance_m(a_lat:float,a_lon:float,b_lat:float,b_lon:float)->float:
	return sqrt(pow((b_lat-a_lat)*Coordinates.COMPAT_RADIUS,2.0)+pow((b_lon-a_lon)*Coordinates.COMPAT_RADIUS,2.0))

func local_xy(lat:float,lon:float)->Array[float]:
	return [(lon-anchor_lon)*Coordinates.COMPAT_RADIUS,(anchor_lat-lat)*Coordinates.COMPAT_RADIUS]

func set_anchor(lat:float,lon:float)->void:
	var point:=Coordinates.from_geo(lat,lon,side_length_m)
	origin_chunk=Coordinates.anchor_chunk(point[0],point[1],side_length_m)
	var origin:=Coordinates.to_geo(origin_chunk.x*CHUNK_M,origin_chunk.y*CHUNK_M,side_length_m)
	anchor_lat=origin[0];anchor_lon=origin[1]
	# A constant vertical datum avoids rebase-induced elevation changes.
	anchor_height=0.0

func noise_at(lat:float,lon:float,scale_m:float,salt:int)->float:
	var p:=Coordinates.from_geo(lat,lon,side_length_m)
	var x:float=p[0]/scale_m
	var z:float=p[1]/scale_m
	var i:=floori(x)
	var j:=floori(z)
	var fx:=x-i
	var fz:=z-j
	fx=fx*fx*(3.0-2.0*fx)
	fz=fz*fz*(3.0-2.0*fz)
	return lerpf(lerpf(lattice(i,j,0,salt),lattice(i+1,j,0,salt),fx),lerpf(lattice(i,j+1,0,salt),lattice(i+1,j+1,0,salt),fx),fz)

func sample_base(lat:float,lon:float,_day:int=0)->Dictionary:
	var point:=Coordinates.from_geo(lat,lon,side_length_m)
	return terrain.sample(point[0],point[1])

func sample(lat:float,lon:float,day:int=0)->Dictionary:
	var base:=sample_base(lat,lon,day)
	var point:=Coordinates.from_geo(lat,lon,side_length_m)
	var profile_id:int=PROFILE_FOR_BIOME[int(base.biome)]
	if base.water=="river":profile_id=21
	if base.water == "none" and float(base.freshwater_distance_m)<100.0:profile_id=23
	var profile:Dictionary=environment.profiles.get(profile_id,environment.profiles[1])
	var ch:Dictionary=environment.climate(self,lat,lon,day,base)
	var water:String=base.water
	var hazards:Array[String]=[]
	if ch.storm:hazards.append("storm")
	if ch.drought:hazards.append("drought")
	if water=="outside world":hazards.append("world boundary")
	var soil:float=clampf(float(base.moisture)*.65+.22+(0.15 if str(profile.soil).contains("loam") else 0.0),0.0,1.0)
	var salinity: String = "marine" if water=="ocean" else "fresh" if water in ["river","freshwater lake"] else "none"
	var color:Color=Color(profile.color)
	color=color.lerp(Color("#e5edf0"),clampf(float(ch.snow_cover_m)/2.0,0.0,.8)) if water=="none" else Color("#427f9b")
	var vegetation_pool:Array=profile.flora if Coordinates.inside(point[0],point[1],side_length_m) else []
	base.merge({"landmass_id":0 if base.ocean>0 else 1,"water_feature":water,"water_depth_m":maxf(0.0,float(base.water_height)-float(base.height)) if water!="none" else 0.0,"temp":ch.temperature_c,"season":ch.season,"climate":ch,"province_id":profile_id,"landform_id":profile_id,"landform":profile.name,"fictional_terrain":profile.fictional,"surface_color":color,"soil_type":profile.soil,"soil_fertility":soil,"soil_moisture":ch.humidity,"salinity":salinity,"travel_cost":maxf(2.2,float(profile.travel_cost)) if water!="none" else float(profile.travel_cost),"hazards":hazards,"vegetation_pool":vegetation_pool},true)
	if side_length_m==Coordinates.PLAY_SIDE_M:base["virtual_side_m"]=side_length_m
	return base

# Render-only coarse vertex data. Exactly the same scalar metre adapter,
# terrain and winter color as the public sample, but don't allocate a full
# ecology/service/hazard profile for an opaque distant mesh vertex.
func coarse_render_sample(x:float,z:float,day:int,scanline:PackedFloat64Array)->Dictionary:
	var ll:=Coordinates.to_geo(x,z,side_length_m)
	var point:=Coordinates.from_geo(ll[0],ll[1],side_length_m)
	var base:=terrain.sample(point[0],point[1],scanline)
	if base.water!="none":
		return {"height":maxf(float(base.height),float(base.water_height)),"color":Color("#477e9b")}
	var profile_id:int=23 if float(base.freshwater_distance_m)<100.0 else PROFILE_FOR_BIOME[int(base.biome)]
	var profile:Dictionary=environment.profiles.get(profile_id,environment.profiles[1])
	var ch:Dictionary=environment.climate(self,ll[0],ll[1],day,base)
	return {"height":base.height,"color":Color(profile.color).lerp(Color("#e5edf0"),clampf(float(ch.snow_cover_m)/2.0,0.0,.8))}

func render_snapshot():
	# Shared immutable seed fields; only anchor data varies. Every threaded
	# terrain preparation receives its own anchor object.
	var copy=load("res://game/scripts/virtual_world.gd").new()
	copy.world_seed=world_seed;copy.reference_mode=false;copy._flora_revision=_flora_revision
	copy.side_length_m=side_length_m;copy.fauna_roster_revision=fauna_roster_revision;copy.atlas=atlas;copy.terrain=terrain;copy.features=features;copy.environment=environment
	copy.origin_chunk=origin_chunk;copy.anchor_lat=anchor_lat;copy.anchor_lon=anchor_lon;copy.anchor_height=0.0
	return copy

func atlas_hash()->String:
	return atlas_identity(world_seed,side_length_m)

func environment_hash()->String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%s:%s:%s" % [virtual_contract(),str(world_seed),"terrain3" if side_length_m==Coordinates.PLAY_SIDE_M else "terrain1" if side_length_m==Coordinates.LEGACY_SIDE_M else "terrain2"]).to_utf8_buffer())
	ctx.update(environment.profile_source_bytes)
	if climate_scenario()!="temperate":ctx.update((":climate-scenario-v1:"+climate_scenario()).to_utf8_buffer())
	return ctx.finish().hex_encode()

func floating_shore_witness(lat:float,lon:float,source:Dictionary)->Array:
	# Inspect actual virtual lake geometry rather than old named-lake metadata.
	# A candidate must be shallow, completely afloat, and reachable from a
	# valid dry shore. This preserves the existing finite aquatic stock rules.
	if source.water!="freshwater lake" or source.water_depth_m>HabitatRules.FLOATING_MAX_DEPTH_M:return []
	for angle in range(8):
		var p:=geodesic(lat,lon,HabitatRules.FLOATING_MARGIN_M*cos(angle*PI/4.0),HabitatRules.FLOATING_MARGIN_M*sin(angle*PI/4.0))
		var s:=sample(p[0],p[1],180)
		if s.water!="freshwater lake" or absf(float(s.water_height)-float(source.water_height))>.1:return []
	for angle in range(16):
		var r:=HabitatRules.FLOATING_SHORE_REACH_M-.1
		var p:=geodesic(lat,lon,r*cos(angle*PI/8.0),r*sin(angle*PI/8.0))
		if _floating_shore_geometry(lat,lon,source,p[0],p[1]):return p
	return []

func natural_instances(chunk:Vector2i,day:int=0,only_floating:bool=false)->Array[Dictionary]:
	var absolute:=origin_chunk+chunk
	if absolute.x<0 or absolute.y<0 or absolute.x*CHUNK_M>=side_length_m or absolute.y*CHUNK_M>=side_length_m:return []
	var width:=mini(CHUNK_M,side_length_m-absolute.x*CHUNK_M)
	var depth:=mini(CHUNK_M,side_length_m-absolute.y*CHUNK_M)
	var rows:Array[Dictionary]=super.natural_instances(chunk,day,only_floating)
	if width==CHUNK_M and depth==CHUNK_M:return rows
	var result:Array[Dictionary]=[]
	for row in rows:
		if row.position.x>=0.0 and row.position.x<width and row.position.z>=0.0 and row.position.z<depth:result.append(row)
	return result

func shoreline_visual_enabled()->bool:return side_length_m==Coordinates.PLAY_SIDE_M

func prepare_chunk_data(c:Vector2i,day:int=0,include_water:bool=true,include_natural:bool=true)->Dictionary:
	# The side is not rounded to 128m. The final positive row/column
	# are 32m in v3, 96m in v2 (64m in v1), clipped without degenerate
	# triangles or making the valid final metres inaccessible.
	var absolute:=origin_chunk+c
	var width:=mini(CHUNK_M,side_length_m-absolute.x*CHUNK_M)
	var depth:=mini(CHUNK_M,side_length_m-absolute.y*CHUNK_M)
	var data:Dictionary=super.prepare_chunk_data(c,day,include_water,include_natural)
	if width==CHUNK_M and depth==CHUNK_M:return data
	if absolute.x<0 or absolute.y<0 or width<=0 or depth<=0:return {}
	var cols:=floori(width/(float(CHUNK_M)/GRID))
	var rows:=floori(depth/(float(CHUNK_M)/GRID))
	var vs:=PackedVector3Array()
	var cs:=PackedColorArray()
	var conditions:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for z in range(rows+1):
		for x in range(cols+1):
			var i:=z*(GRID+1)+x
			vs.append(data.ground_vertices[i]);cs.append(data.ground_colors[i]);conditions.append(data.ground_conditions[i])
	for z in range(rows):
		for x in range(cols):
			var a:=z*(cols+1)+x
			var b:=a+1
			var d:=a+cols+1
			indices.append_array(PackedInt32Array([a,b,d,b,d+1,d]))
	var waters:=PackedVector3Array()
	var water_colors:=PackedColorArray()
	var water_conditions:=PackedVector2Array()
	for i in range(0,data.water_vertices.size(),3):
		var keep:=true
		for j in range(3):
			var v:Vector3=data.water_vertices[i+j]
			if v.x>width or v.z>depth:keep=false
		if keep:
			for j in range(3):
				waters.append(data.water_vertices[i+j]);water_colors.append(data.water_colors[i+j]);water_conditions.append(data.water_conditions[i+j])
	data.ground_vertices=vs;data.ground_colors=cs;data.ground_conditions=conditions;data.ground_indices=indices
	data.water_vertices=waters;data.water_colors=water_colors;data.water_conditions=water_conditions
	# The exact playable positive edge is already clipped. Keep that mesh
	# unchanged instead of remapping render-only fragments at that border.
	data.erase("water_render_patches")
	data["partial_edge"]=true;data["edge_cols"]=cols;data["edge_rows"]=rows
	return data

## Stateless regional geography/weather equation query. Unvisited regions
## require no terrain meshes, actors, or persisted records. These five
## deterministic samples summarize terrain/climate, NOT invented stock or
## population. Existing authoritative economic region stock stays separate.
func region_summary(region_id:int,day:int)->Dictionary:
	var count:int=side_length_m/Coordinates.REGION_M
	if region_id<0 or region_id>=count*count or day<0:return {}
	var rx:int=region_id%count
	var rz:int=region_id/count
	var bounds:Array=[rx*Coordinates.REGION_M,rz*Coordinates.REGION_M,(rx+1)*Coordinates.REGION_M,(rz+1)*Coordinates.REGION_M]
	var biome_counts:Dictionary={}
	var wet_count:=0
	var mean_temperature:=0.0
	var mean_rain:=0.0
	var mean_height:=0.0
	var storms:=0
	var droughts:=0
	for uv in [Vector2(.5,.5),Vector2(.2,.2),Vector2(.8,.2),Vector2(.2,.8),Vector2(.8,.8)]:
		var x:float=bounds[0]+uv.x*Coordinates.REGION_M
		var z:float=bounds[1]+uv.y*Coordinates.REGION_M
		var geo:=from_global_meters(x,z)
		var row:=sample(geo[0],geo[1],day)
		var key:int=int(row.biome)
		biome_counts[key]=int(biome_counts.get(key,0))+1
		wet_count+=1 if row.water!="none" else 0
		mean_temperature+=float(row.climate.temperature_c)
		mean_rain+=float(row.climate.precipitation_mm_day)
		mean_height+=float(row.height)
		storms+=1 if row.climate.storm else 0
		droughts+=1 if row.climate.drought else 0
	var dominant:=0
	var best:=0
	var keys:=biome_counts.keys();keys.sort()
	for k in keys:
		if int(biome_counts[k])>best:
			dominant=int(k);best=int(biome_counts[k])
	return {"region_id":region_id,"region_x":rx,"region_z":rz,"bounds_m":bounds,"day":day,"sample_count":5,"dominant_biome":BIOMES[dominant],"water_samples":wet_count,"mean_temperature_c":mean_temperature/5.0,"mean_rain_mm_day":mean_rain/5.0,"mean_elevation_m":mean_height/5.0,"storm_samples":storms,"drought_samples":droughts}

func map_image()->Image:
	return environment_map_image()

func environment_map_image()->Image:
	# An optional bounded square overview, not the old 1000x500 planet.
	const SIZE:=256
	var pixels:=PackedByteArray()
	pixels.resize(SIZE*SIZE*3)
	for z in range(SIZE):
		var gz:float=(z+.5)*side_length_m/SIZE
		var scanline:PackedFloat64Array=terrain.channel_row(gz)
		for x in range(SIZE):
			var row:Dictionary=terrain.sample((x+.5)*side_length_m/SIZE,gz,scanline)
			var color:Color=Color(environment.profiles[PROFILE_FOR_BIOME[int(row.biome)]].color)
			if row.water!="none":color=Color("#427f9b")
			var i:=(z*SIZE+x)*3
			pixels[i]=roundi(color.r*255.0);pixels[i+1]=roundi(color.g*255.0);pixels[i+2]=roundi(color.b*255.0)
	return Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RGB8,pixels)
