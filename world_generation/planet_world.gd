class_name OriginFallPlanet
extends RefCounted
## Authoritative geography only. No camera-dependent resources or gameplay.
const V3ShoreVisual=preload("res://game/scripts/v3_shoreline_visual.gd")
const WIDTH := 1000
const HEIGHT := 500
const RECORD := 8
const RADIUS_M := 892062058.0763855
const AREA_KM2 := 10000000000000
const CELL_KM2 := 20000000
const CHUNK_M := 128
const GRID := 16
const SEED := 20261227
const AtlasGenerator=preload("res://seeded_atlas.gd")
const Features=preload("res://planet_features.gd")
var features=Features.new()
var world_seed:=SEED
const HabitatRules=preload("res://habitats.gd")
var habitat=HabitatRules.new()
const FLORA_LEGACY:=0
const FLORA_SUPPLEMENTAL:=1 # immutable published revision
const FLORA_WOODLAND:=2
const FLORA_REGIONAL_TREES:=3
const FLORA_WILD_STOCK:=4
const FLORA_FOREST_STOCK:=5
const FLORA_RAW_STOCK:=6
const FLORA_FLOATING_STOCK:=7
const FLORA_SEED_STOCK:=8
const FLORA_WILD_EXPANSION:=9 # opt-in new virtual V2 worlds only
const FLORA_BOTANICAL_CLIPPING:=10 # opt-in new V2 worlds only
const FLORA_VEGETABLE_SEEDS:=11 # new V2 worlds; exact historical geography
const FLORA_SPECIALTY_FIELDS:=12 # new V2 worlds; additional finite propagules
const FLORA_PERENNIAL_ORCHARDS:=13 # new V2 worlds; genuine perennial propagules
const FLORA_WIDER_ORCHARDS:=14 # new V2 worlds; second perennial cohort
const FLORA_INDUSTRIAL_FIELDS:=15 # new finite propagules and real field lanes
const FLORA_CURRENT:=FLORA_SEED_STOCK
const SUPPLEMENTAL_GEOGRAPHY_SCHEMA:=2
var _flora_revision:=FLORA_LEGACY

func flora_revision()->int:return _flora_revision

static func flora_contract(revision:int)->String:
	if revision==FLORA_INDUSTRIAL_FIELDS:
		return JSON.stringify({"revision":15,"parent_contract":flora_contract(14),"seed_cache":preload("res://game/scripts/wild_seed_sites.gd").field15_contract()},"",true,true).sha256_text()
	if revision==FLORA_WIDER_ORCHARDS:
		var orchard=preload("res://game/scripts/city_orchards.gd")
		return JSON.stringify({"revision":14,"parent_contract":flora_contract(13),"seed_cache":preload("res://game/scripts/wild_seed_sites.gd").orchard14_contract(),"orchard_policy":orchard.POLICY14,"species":orchard.SPECIES14,"commodity_yields":orchard.COMMODITY14},"",true,true).sha256_text()
	if revision==FLORA_PERENNIAL_ORCHARDS:
		var orchard=preload("res://game/scripts/city_orchards.gd")
		return JSON.stringify({"revision":13,"parent_contract":flora_contract(12),"seed_cache":preload("res://game/scripts/wild_seed_sites.gd").orchard_contract(),"orchard_policy":orchard.POLICY,"species":orchard.SPECIES},"",true,true).sha256_text()
	if revision==FLORA_SPECIALTY_FIELDS:
		return JSON.stringify({"revision":12,"parent_contract":flora_contract(11),"seed_cache":preload("res://game/scripts/wild_seed_sites.gd").field12_contract()},"",true,true).sha256_text()
	if revision==FLORA_VEGETABLE_SEEDS:
		return JSON.stringify({"revision":11,"parent_contract":HabitatRules.supplemental_contract(10),"seed_cache":preload("res://game/scripts/wild_seed_sites.gd").vegetable_contract()},"",true,true).sha256_text()
	return HabitatRules.supplemental_contract(revision) if revision in [FLORA_SUPPLEMENTAL,FLORA_WOODLAND,FLORA_REGIONAL_TREES,FLORA_WILD_STOCK,FLORA_FOREST_STOCK,FLORA_RAW_STOCK,FLORA_FLOATING_STOCK,FLORA_SEED_STOCK,FLORA_WILD_EXPANSION,FLORA_BOTANICAL_CLIPPING] else ""

## Missing metadata denotes the historical revision 0. New revision metadata
## must be exact; unknown versions/contracts are never silently accepted.
static func saved_flora_revision(data:Dictionary,seed:int)->int:
	if not data.has("flora_revision") and not data.has("flora_contract"):return FLORA_LEGACY
	var value=data.get("flora_revision")
	if typeof(value)!=TYPE_INT and typeof(value)!=TYPE_FLOAT:return -1
	if value!=FLORA_SUPPLEMENTAL and value!=FLORA_WOODLAND and value!=FLORA_REGIONAL_TREES and value!=FLORA_WILD_STOCK and value!=FLORA_FOREST_STOCK and value!=FLORA_RAW_STOCK and value!=FLORA_FLOATING_STOCK and value!=FLORA_SEED_STOCK and value!=FLORA_WILD_EXPANSION and value!=FLORA_BOTANICAL_CLIPPING and value!=FLORA_VEGETABLE_SEEDS and value!=FLORA_SPECIALTY_FIELDS and value!=FLORA_PERENNIAL_ORCHARDS and value!=FLORA_WIDER_ORCHARDS and value!=FLORA_INDUSTRIAL_FIELDS:return -1
	# The archived sphere's special reference seed must remain revision 0.
	# New virtual worlds have their own exact geography contract, even when
	# the user chooses the same numerical RNG seed.
	var virtual_atlas:=("originfall.virtual_square.v1:%s"%str(seed)).sha256_text()
	var virtual_atlas_v2:=("originfall.virtual_square.v2:%s"%str(seed)).sha256_text()
	var virtual_atlas_v3:=("originfall.virtual_square.v3:%s"%str(seed)).sha256_text()
	if value in [FLORA_WILD_EXPANSION,FLORA_BOTANICAL_CLIPPING,FLORA_VEGETABLE_SEEDS,FLORA_SPECIALTY_FIELDS,FLORA_PERENNIAL_ORCHARDS,FLORA_WIDER_ORCHARDS,FLORA_INDUSTRIAL_FIELDS] and data.get("atlas") not in [virtual_atlas_v2,virtual_atlas_v3]:return -1
	if (seed==SEED and data.get("atlas") not in [virtual_atlas,virtual_atlas_v2,virtual_atlas_v3]) or data.get("flora_contract")!=flora_contract(int(value)):return -1
	return int(value)

var generator_revision:=1
const EnvironmentLayer=preload("res://planet_environment.gd")
var environment=EnvironmentLayer.new()
var reference_mode:=true
var environment_revision:=1
const BIOMES := ["Ocean","Rainforest","Temperate forest","Boreal forest","Grassland","Savanna","Desert","Tundra","Polar ice","Mountains","Volcanic land","Wetland","Beach","Rocky plateau","Freshwater lake region"]
const PALETTE := [Color("#246a99"),Color("#276337"),Color("#527c45"),Color("#385e51"),Color("#8d9a4e"),Color("#b8ab6c"),Color("#d6b77b"),Color("#8c9683"),Color("#dbe7ea"),Color("#85827b"),Color("#6b5047"),Color("#467c64"),Color("#d6c49a"),Color("#a18a71"),Color("#5895ae")]
# Natural habitat pool. IDs are sourced from verified PLT exterior assets, never cultivated stock.
const POOLS := {
	1:[20,21,35,52,163,274], 2:[1,26,28,55,147,149,52], 3:[155,156,157,159,66],
	4:[250,251,252,190,216], 5:[17,18,190,252], 6:[25,65,211],
	7:[277,278,270,280], 8:[], 9:[66,155,270], 10:[65,270],
	11:[45,55,171,175,271], 12:[35,195,196,171], 13:[66,216], 14:[45,55,171,175]
}
var atlas: PackedByteArray
var anchor_lat := 0.0
var anchor_lon := 0.0
var anchor_height := 0.0

func load_atlas() -> bool:
	world_seed=SEED;reference_mode=true;_flora_revision=FLORA_LEGACY
	var compressed := FileAccess.get_file_as_bytes("res://data/planet_atlas.bin.gz")
	atlas = compressed.decompress_dynamic(WIDTH * HEIGHT * RECORD, FileAccess.COMPRESSION_GZIP)
	return atlas.size() == WIDTH * HEIGHT * RECORD and features.build(self,world_seed) and environment.build(self,world_seed)

func new_world(seed:int,flora_version:int=FLORA_LEGACY,restore_revision_resolver:Callable=Callable())->bool:
	if flora_version not in [FLORA_LEGACY,FLORA_SUPPLEMENTAL,FLORA_WOODLAND,FLORA_REGIONAL_TREES,FLORA_WILD_STOCK,FLORA_FOREST_STOCK,FLORA_RAW_STOCK,FLORA_FLOATING_STOCK,FLORA_SEED_STOCK] or (flora_version!=FLORA_LEGACY and (seed==SEED or environment_revision<=0)):return false
	world_seed=seed;reference_mode=false;_flora_revision=flora_version
	for attempt in range(4):
		var candidate_seed:=seed+attempt*7919
		atlas=AtlasGenerator.new().generate(candidate_seed)
		if atlas.size()==WIDTH*HEIGHT*RECORD and features.build(self,candidate_seed) and environment.build(self,world_seed):
			# Only a trusted restore worker uses this resolver. Geography does
			# not depend on flora. It receives immutable exact hashes so a
			# different saved world cannot select our plant revision.
			if restore_revision_resolver.is_valid():
				var selected=restore_revision_resolver.call(seed,atlas_hash(),environment_hash())
				if typeof(selected)!=TYPE_INT or selected not in [FLORA_LEGACY,FLORA_SUPPLEMENTAL,FLORA_WOODLAND,FLORA_REGIONAL_TREES,FLORA_WILD_STOCK,FLORA_FOREST_STOCK,FLORA_RAW_STOCK,FLORA_FLOATING_STOCK,FLORA_SEED_STOCK] or (selected!=FLORA_LEGACY and (seed==SEED or environment_revision<=0)):atlas.clear();return false
				_flora_revision=selected
			return true
	atlas.clear()
	return false

func wildlife_candidate(lat:float,lon:float,ordinal:int=0)->Dictionary:
	return habitat.initial_candidate(self,lat,lon,ordinal)

func cell(lat: float, lon: float) -> Vector2i:
	return Vector2i(int(floor(fposmod(lon + PI, TAU) / TAU * WIDTH)) % WIDTH, clampi(int(floor((sin(clampf(lat,-PI/2,PI/2))+1)*0.5*HEIGHT)),0,HEIGHT-1))

func center(c: Vector2i) -> Array[float]:
	return [asin((c.y+0.5)*2.0/HEIGHT-1.0),(c.x+0.5)*TAU/WIDTH-PI]

func offset(c: Vector2i) -> int:
	return (clampi(c.y,0,HEIGHT-1)*WIDTH + posmod(c.x,WIDTH))*RECORD

func field(c: Vector2i) -> Dictionary:
	var i := offset(c)
	return {"ocean":atlas[i],"biome":atlas[i+1],"elevation":atlas.decode_s16(i+2),"temp":atlas.decode_s8(i+4),"moisture":atlas[i+5]/255.0,"flags":atlas[i+6],"drain":atlas[i+7]}

func geodesic(lat: float,lon: float, east_m: float,north_m: float) -> Array[float]:
	var d := sqrt(east_m*east_m+north_m*north_m)/RADIUS_M
	if d==0.0:
		return [lat,lon]
	var b := atan2(east_m,north_m)
	var p := asin(clampf(sin(lat)*cos(d)+cos(lat)*sin(d)*cos(b),-1,1))
	var l := lon+atan2(sin(b)*sin(d)*cos(lat),cos(d)-sin(lat)*sin(p))
	return [p,fposmod(l+PI,TAU)-PI]

func distance_m(a_lat: float,a_lon: float,b_lat: float,b_lon: float) -> float:
	var h := pow(sin((b_lat-a_lat)/2),2)+cos(a_lat)*cos(b_lat)*pow(sin((b_lon-a_lon)/2),2)
	return 2*RADIUS_M*asin(sqrt(clampf(h,0,1)))

func lattice(i: int,j: int,k: int,salt: int) -> float:
	# Integer modulo keeps mixing within signed 64-bit range, including metre-scale cells.
	var n := posmod(i*73856093+j*19349663+k*83492791+salt*7919+posmod(world_seed,2147483647),2147483647)
	n=posmod(n*48271+12345,2147483647)
	n=posmod(n*48271+98765,2147483647)
	return float(n)/2147483647.0

func noise_at(lat: float,lon: float,scale_m: float,salt: int) -> float:
	# Scalar doubles; never send planet-sized float32 vectors to the renderer.
	var x := RADIUS_M*cos(lat)*cos(lon)/scale_m
	var y := RADIUS_M*sin(lat)/scale_m
	var z := RADIUS_M*cos(lat)*sin(lon)/scale_m
	var ix := int(floor(x))
	var iy := int(floor(y))
	var iz := int(floor(z))
	var fx := x-ix
	var fy := y-iy
	var fz := z-iz
	fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy);fz=fz*fz*(3-2*fz)
	var a := lerpf(lerpf(lattice(ix,iy,iz,salt),lattice(ix+1,iy,iz,salt),fx),lerpf(lattice(ix,iy+1,iz,salt),lattice(ix+1,iy+1,iz,salt),fx),fy)
	var b := lerpf(lerpf(lattice(ix,iy,iz+1,salt),lattice(ix+1,iy,iz+1,salt),fx),lerpf(lattice(ix,iy+1,iz+1,salt),lattice(ix+1,iy+1,iz+1,salt),fx),fy)
	return lerpf(a,b,fz)

func sample(lat:float,lon:float,day:int=0)->Dictionary:
	var base:=sample_base(lat,lon,day)
	if environment_revision==0:return base
	return environment.sample(self,lat,lon,day,base)

func sample_base(lat: float,lon: float,day: int=0) -> Dictionary:
	var c:=cell(lat,lon)
	var f:=field(c)
	var b:int=f.biome
	var feature:=features.feature_at(self,lat,lon)
	var ci:=c.y*WIDTH+c.x
	var is_river:bool=not features.route_cells.is_empty() and features.route_cells[ci]>0
	var ocean:int=f.ocean
	var temp:float=f.temp+cos(TAU*(day%365)/365.0)*sin(lat)*-15.0
	var n:=noise_at(lat,lon,160000.0,1)
	var m:=noise_at(lat,lon,4500.0,2)
	var micro:=noise_at(lat,lon,240.0,3)
	var detail:=noise_at(lat,lon,28.0,4)
	# Regional variety inside atlas cells, with locally coherent climate transition.
	if b==2 and n<0.32: b=4
	elif b==4 and n>0.68 and f.moisture>0.45: b=2
	elif b==5 and n<0.25: b=6
	elif b==9 and temp< -10: b=8
	var amplitude:=25.0
	var stable_b:int=f.biome if environment_revision>0 else b
	if stable_b in [9,10,13]: amplitude=240.0
	elif stable_b in [6,7]: amplitude=60.0
	elif stable_b in [11,12,14]: amplitude=8.0
	# Smooth base elevation on wrapped equal-area lattice.
	var gx:=fposmod(lon+PI,TAU)/TAU*WIDTH-0.5
	var gy:=(sin(lat)+1)*0.5*HEIGHT-0.5
	var ix:=int(floor(gx));var iy:=int(floor(gy))
	var ax:=gx-ix;var ay:=gy-iy
	var h00:=float(field(Vector2i(ix,iy)).elevation)
	var h10:=float(field(Vector2i(ix+1,iy)).elevation)
	var h01:=float(field(Vector2i(ix,iy+1)).elevation)
	var h11:=float(field(Vector2i(ix+1,iy+1)).elevation)
	var base:=lerpf(lerpf(h00,h10,ax),lerpf(h01,h11,ax),ay)
	var h:=base+amplitude*(n-0.5+0.55*(m-0.5))+7*(micro-0.5)+1.0*(detail-0.5)
	var water:="none"
	var water_h:=0.0
	var freshwater_distance:=INF
	var lake_distance:=INF
	var coast_distance:=INF
	var c_lat:=center(c)[0]
	var frac_x:=fposmod(lon+PI,TAU)/TAU*WIDTH-c.x
	var frac_y:=((sin(lat)+1)*.5*HEIGHT)-c.y
	for d in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]:
		var nei:Vector2i=c+d
		if nei.y<0 or nei.y>=HEIGHT:continue
		if field(nei).ocean>0 and ocean==0:
			var dist:float=0.0
			if d.x!=0:dist=(frac_x if d.x<0 else 1-frac_x)*TAU/WIDTH*RADIUS_M*cos(c_lat)
			else:dist=(frac_y if d.y<0 else 1-frac_y)*2.0/HEIGHT*RADIUS_M/maxf(.01,cos(c_lat))
			coast_distance=minf(coast_distance,dist)
	if coast_distance>5000 and ocean==0 and b==12:b=5 if temp>20 else 4
	if ocean>0:
		h=minf(-1.0,h);water="ocean"
	else:
		h=maxf(0.35,h)
		var p:=center(c)
		var local_x:=fposmod(lon-p[1]+PI,TAU)-PI
		local_x*=RADIUS_M*cos(p[0])
		var local_y:=(lat-p[0])*RADIUS_M
		# One reproducible lake within a qualifying regional basin. Radius varies.
		for dy in range(-1,2):
			for dx in range(-1,2):
				if c.y+dy<0 or c.y+dy>=HEIGHT:continue
				var li:=(c.y+dy)*WIDTH+posmod(c.x+dx,WIDTH)
				if features.lakes_by_cell.has(li):
					var lk:Dictionary=features.lakes_by_cell[li]
					var d:float=maxf(0.0,(features.lake_edge(self,lat,lon,lk)-1.0)*lk.radius_m)
					lake_distance=minf(lake_distance,d)
					if lk.freshwater:freshwater_distance=minf(freshwater_distance,d)
		if not feature.lake.is_empty():
			var lake:Dictionary=feature.lake
			water="freshwater lake" if lake.freshwater else "saline lake"
			water_h=lake.surface_m
			var edge:float=features.lake_edge(self,lat,lon,lake)
			h=water_h-1.0-18.0*(1-edge)
		# Continuous regional drainage routes: center-to-shared-edge links, with
		# incoming links drawn from neighbors. Directions are atlas flood-tree edges.
		var dirs:=[Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]
		var channel_distance:=INF
		var channel_width:float=maxf(8.0,features.river_width[ci] if not features.river_width.is_empty() else 8.0)
		if is_river:
			var d:int=f.drain
			if d>0:
				channel_distance=minf(channel_distance,_segment_distance(c,dirs[d-1],local_x,local_y,p[0]))
		for j in range(4):
			var near:Vector2i=c+dirs[j]
			if near.y<0 or near.y>=HEIGHT: continue
			var nf:=field(near)
			if not features.route_cells.is_empty() and features.route_cells[near.y*WIDTH+posmod(near.x,WIDTH)] and nf.drain==([2,1,4,3][j]):
				channel_distance=minf(channel_distance,_segment_distance(c,dirs[j],local_x,local_y,p[0]))
				channel_width=maxf(channel_width,features.river_width[near.y*WIDTH+posmod(near.x,WIDTH)])
		freshwater_distance=minf(freshwater_distance,maxf(0.0,channel_distance-channel_width))
		if channel_distance<channel_width and water=="none":
			water="river";water_h=h-0.4;h-=2.6*(1-channel_distance/channel_width)+0.5
	if ocean==0 and water=="none":
		h+=float(feature.rock_height)
	if ocean==0 and feature.peak_height>h and feature.peak_height>4500:
		h=feature.peak_height; b=8;water="none"
	elif ocean==0 and water=="none" and feature.peak_height>h:
		h=feature.peak_height;b=9
	if water=="none" and b==14:b=11 if f.moisture>0.6 else 4
	if water in ["freshwater lake","saline lake"]:b=14
	h=minf(h,230000.0)
	return {"lake_distance_m":lake_distance,"freshwater_distance_m":freshwater_distance,"coast_distance_m":coast_distance,"season":features.seasons[posmod(day,365)/92],"forest_id":feature.forest,"height":h,"water":water,"water_height":water_h,"ocean":ocean,"biome":b,"temp":temp,"moisture":f.moisture,"flags":f.flags}

func _segment_distance(c: Vector2i,d: Vector2i,x: float,y: float,lat:float)->float:
	var length:=0.0
	if d.x!=0:
		length=TAU/WIDTH*RADIUS_M*cos(lat)*0.5
	else:
		var boundary_y:=c.y+(1 if d.y>0 else 0)
		length=absf(asin(clampf(2.0*boundary_y/HEIGHT-1,-1,1))-lat)*RADIUS_M
	var along:=x*d.x+y*d.y
	var cross:=x*d.y-y*d.x
	# Ends remain exactly at the shared boundary and center. Seeded bends do not break joins.
	if length>0 and along>0 and along<length:
		var envelope:=clampf(minf(along,length-along)/500.0,0,1)
		cross-=envelope*(60*sin(along/220.0)+110*sin(along/1800.0))
	return sqrt(pow(along-clampf(along,0,length),2)+cross*cross)

func local_xy(lat:float,lon:float)->Array[float]:
	var dl:=fposmod(lon-anchor_lon+PI,TAU)-PI
	var b:=atan2(sin(dl)*cos(lat),cos(anchor_lat)*sin(lat)-sin(anchor_lat)*cos(lat)*cos(dl))
	var d:=distance_m(anchor_lat,anchor_lon,lat,lon)
	return [d*sin(b),-d*cos(b)]

func set_anchor(lat:float,lon:float)->void:
	anchor_lat=lat;anchor_lon=lon
	anchor_height=sample(lat,lon).height

func local_sample(x:float,z:float,day:int=0)->Dictionary:
	var coord:=geodesic(anchor_lat,anchor_lon,x,-z)
	return sample(coord[0],coord[1],day)

func plant_noise(row:int,col:int,k:int,salt:int)->float:
	if environment_revision==0:return lattice(row,col,k,salt)
	# Nonlinear coordinate mix: suppress lattice-aligned vegetation stripes,
	# while retaining stable globally addressed identities and seed replay.
	var n:=posmod(row*73856093+col*19349663+k*83492791+salt*2971215073+posmod(world_seed,2147483647),2147483647)
	n=posmod((n^(n>>16))*1103515245+12345,2147483647)
	n=posmod((n^(n>>13))*1597334677+1013904223,2147483647)
	n=n^(n>>16)
	return float(n)/2147483647.0

## Pure candidate resolver used by both rendering and persisted identity
## verification. Positive legacy results are never replaced; supplemental
## candidates may appear only in cells where that exact legacy algorithm
## produced no plant. Revision 0 and the packaged reference world stay exact.
## Floating mat access is a bounded game-world shore interaction, not a
## real-world collection instruction. Every path endpoint is authoritative
## dry terrain and the actual short segment terminates in shallow fresh lake.
func _floating_shore_geometry(lat:float,lon:float,source:Dictionary,actor_lat:float,actor_lon:float)->bool:
	if not is_finite(actor_lat) or not is_finite(actor_lon) or absf(actor_lat)>PI/2 or absf(actor_lon)>PI:return false
	if source.water!="freshwater lake" or source.get("salinity","")!="fresh" or float(source.get("water_depth_m",INF))>HabitatRules.FLOATING_MAX_DEPTH_M:return false
	var distance:float=distance_m(actor_lat,actor_lon,lat,lon)
	if distance<=.05 or distance>HabitatRules.FLOATING_SHORE_REACH_M:return false
	var actor:Dictionary=sample(actor_lat,actor_lon,180)
	var surface:float=source.water_height
	if actor.water!="none" or absf(float(actor.height)-surface)>HabitatRules.FLOATING_BANK_HEIGHT_M:return false
	var dl:=fposmod(lon-actor_lon+PI,TAU)-PI
	var bearing:=atan2(sin(dl)*cos(lat),cos(actor_lat)*sin(lat)-sin(actor_lat)*cos(lat)*cos(dl))
	var entered:=false
	for fraction in [.25,.5,.75]:
		var ll:Array=geodesic(actor_lat,actor_lon,distance*fraction*sin(bearing),distance*fraction*cos(bearing))
		var point:Dictionary=sample(ll[0],ll[1],180)
		if point.water=="none":
			if entered or absf(float(point.height)-surface)>HabitatRules.FLOATING_BANK_HEIGHT_M:return false
		elif point.water=="freshwater lake":
			if absf(float(point.water_height)-surface)>.1 or float(point.get("water_depth_m",INF))>HabitatRules.FLOATING_MAX_DEPTH_M:return false
			entered=true
		else:return false
	return true

func floating_shore_witness(lat:float,lon:float,source:Dictionary)->Array:
	# Called only after the sparse source/noise/habitat gates. The cheap
	# radial deficit prefilter excludes far-interior water before path checks.
	var feature:Dictionary=features.feature_at(self,lat,lon)
	if feature.lake.is_empty() or not feature.lake.freshwater:return []
	var edge:float=features.lake_edge(self,lat,lon,feature.lake)
	if maxf(0.0,1.0-edge)*float(feature.lake.radius_m)>8.0:return []
	# Maintain room for the small actual floating cluster, never put fronds
	# on dry shore; coordinates remain independent of camera/chunks.
	for angle in range(8):
		var p:Array=geodesic(lat,lon,HabitatRules.FLOATING_MARGIN_M*cos(angle*PI/4),HabitatRules.FLOATING_MARGIN_M*sin(angle*PI/4))
		var s:Dictionary=sample(p[0],p[1],180)
		if s.water!="freshwater lake" or absf(float(s.water_height)-float(source.water_height))>.1:return []
	for angle in range(16):
		var r:float=HabitatRules.FLOATING_SHORE_REACH_M-.1
		var p:Array=geodesic(lat,lon,r*cos(angle*PI/8),r*sin(angle*PI/8))
		if _floating_shore_geometry(lat,lon,source,p[0],p[1]):return p
	return []

func aquatic_shore_access(lat:float,lon:float,actor_lat:float,actor_lon:float,game_day:int)->bool:
	if _flora_revision<FLORA_FLOATING_STOCK or game_day<0:return false
	var source:Dictionary=sample(lat,lon,180)
	if habitat.floating_stock_flora_eligible(source).is_empty() or not _floating_shore_geometry(lat,lon,source,actor_lat,actor_lon):return false
	var current:Dictionary=sample(lat,lon,180+game_day)
	var climate:Dictionary=current.climate
	return current.water=="freshwater lake" and not bool(climate.get("freeze",false)) and not bool(climate.get("storm",false))

func natural_plant_number(row:int,col:int,f:Dictionary,lat:float)->int:
	# Positive = historical primary, negative = supplemental, 0 = empty.
	# Scalar return avoids allocating a transient record for every grid slot.
	if f.water!="none":
		if _flora_revision<FLORA_FLOATING_STOCK or reference_mode or environment_revision<=0:return 0
		if plant_noise(row,col,0,HabitatRules.FLOATING_STOCK_DENSITY_SALT)>HabitatRules.FLOATING_STOCK_DENSITY:return 0
		var aquatic:Array[int]=habitat.floating_stock_flora_eligible(f)
		if aquatic.is_empty():return 0
		# Reconstruct the exact stable grid source rather than take arbitrary
		# caller-provided source coordinates. Same formula as natural_instances.
		var step:=16.0/RADIUS_M
		var center_lat:float=-PI/2+(row+.5)*step
		var columns:=maxi(1,roundi(TAU*RADIUS_M*maxf(0.0,cos(center_lat))/16.0))
		var lon:float=(col+.15+.7*plant_noise(row,col,0,32))*TAU/columns-PI
		if floating_shore_witness(lat,lon,f).is_empty():return 0
		var pick:=mini(aquatic.size()-1,int(plant_noise(row,col,0,HabitatRules.FLOATING_STOCK_PICK_SALT)*aquatic.size()))
		return -aquatic[pick]
	if f.biome==8 and f.get("landform_id",0)!=46:return 0
	var pool:Array=f.get("vegetation_pool",POOLS.get(f.biome,[]))
	if environment_revision>0:pool=habitat.flora_eligible(pool,f,lat)
	var density:float=.22
	if f.biome in [1,2,3,11]:density=.88 if f.forest_id>0 else .38
	if f.biome in [6,9,10,13]:density=.10
	if not pool.is_empty() and plant_noise(row,col,0,33)<=density:
		var pick:=int(plant_noise(row,col,0,34)*pool.size())
		return int(pool[pick])
	if _flora_revision==FLORA_LEGACY or reference_mode or environment_revision<=0:return 0
	# The complete revision-2 candidate choice is evaluated unchanged before
	# adding anything. Rev3 is not a new draw from the old supplemental pool.
	var prior_revision:=mini(_flora_revision,FLORA_WOODLAND)
	if plant_noise(row,col,0,HabitatRules.SUPPLEMENTAL_DENSITY_SALT)<=HabitatRules.SUPPLEMENTAL_DENSITY:
		var alternate:Array[int]=habitat.supplemental_flora_eligible(f,lat,prior_revision)
		if not alternate.is_empty():
			var pick:=mini(alternate.size()-1,int(plant_noise(row,col,0,HabitatRules.SUPPLEMENTAL_PICK_SALT)*alternate.size()))
			return -alternate[pick]
	if _flora_revision>=FLORA_REGIONAL_TREES and plant_noise(row,col,0,HabitatRules.REGIONAL_TREE_DENSITY_SALT)<=HabitatRules.REGIONAL_TREE_DENSITY:
		var regional:Array[int]=habitat.regional_flora_eligible(f,lat)
		if not regional.is_empty():
			var pick:=mini(regional.size()-1,int(plant_noise(row,col,0,HabitatRules.REGIONAL_TREE_PICK_SALT)*regional.size()))
			return -regional[pick]
	# The complete revision-3 choice, including its independent draw, has
	# now been evaluated unchanged. Only previously empty slots reach rev4.
	if _flora_revision>=FLORA_WILD_STOCK and plant_noise(row,col,0,HabitatRules.WILD_STOCK_DENSITY_SALT)<=HabitatRules.WILD_STOCK_DENSITY:
		var wild:Array[int]=habitat.wild_stock_flora_eligible(f,lat)
		if not wild.is_empty():
			var pick:=mini(wild.size()-1,int(plant_noise(row,col,0,HabitatRules.WILD_STOCK_PICK_SALT)*wild.size()))
			return -wild[pick]
	# Rev5 never changes the previously selected primary or rev0–4 plant.
	if _flora_revision>=FLORA_FOREST_STOCK and plant_noise(row,col,0,HabitatRules.FOREST_STOCK_DENSITY_SALT)<=HabitatRules.FOREST_STOCK_DENSITY:
		var forest:Array[int]=habitat.forest_stock_flora_eligible(f,lat)
		if not forest.is_empty():
			var pick:=mini(forest.size()-1,int(plant_noise(row,col,0,HabitatRules.FOREST_STOCK_PICK_SALT)*forest.size()))
			return -forest[pick]
	# Rev6 never replaces any earlier actual source identity.
	if _flora_revision>=FLORA_RAW_STOCK and plant_noise(row,col,0,HabitatRules.RAW_STOCK_DENSITY_SALT)<=HabitatRules.RAW_STOCK_DENSITY:
		var raw:Array[int]=habitat.raw_stock_flora_eligible(f,lat)
		if not raw.is_empty():
			var pick:=mini(raw.size()-1,int(plant_noise(row,col,0,HabitatRules.RAW_STOCK_PICK_SALT)*raw.size()))
			return -raw[pick]
	if _flora_revision>=FLORA_WILD_EXPANSION and plant_noise(row,col,0,HabitatRules.EXPANSION_DENSITY_SALT)<=HabitatRules.EXPANSION_DENSITY:
		var extra:Array[int]=habitat.expansion_flora_eligible(f,lat)
		if not extra.is_empty():
			var pick:=mini(extra.size()-1,int(plant_noise(row,col,0,HabitatRules.EXPANSION_PICK_SALT)*extra.size()))
			return -extra[pick]
	if _flora_revision>=FLORA_BOTANICAL_CLIPPING and plant_noise(row,col,0,HabitatRules.BOTANICAL_DENSITY_SALT)<=HabitatRules.BOTANICAL_DENSITY:
		var addition:Array[int]=habitat.botanical_flora_eligible(f,lat)
		if not addition.is_empty():
			var pick:=mini(addition.size()-1,int(plant_noise(row,col,0,HabitatRules.BOTANICAL_PICK_SALT)*addition.size()))
			return -addition[pick]
	return 0

func natural_instances(chunk:Vector2i,day:int=0,only_floating:bool=false)->Array[Dictionary]:
	# Globally stable 16m latitude-row grid, longitude spacing adjusted by
	# latitude. A chunk emits only features whose inverse geodesic is inside it.
	var result:Array[Dictionary]=[]
	var mid:=geodesic(anchor_lat,anchor_lon,chunk.x*CHUNK_M+64,-chunk.y*CHUNK_M-64)
	var step:=16.0/RADIUS_M
	var row0:=maxi(0,floori((mid[0]+PI/2-110.0/RADIUS_M)/step)-1)
	var row1:=mini(floori(PI/step),ceili((mid[0]+PI/2+110.0/RADIUS_M)/step)+1)
	for row in range(row0,row1+1):
		var center_lat:float=-PI/2+(row+0.5)*step
		var circumference:=TAU*RADIUS_M*maxf(0.0,cos(center_lat))
		if circumference<2000:continue # polar ice, no flora
		var ncols:=maxi(1,roundi(circumference/16.0))
		var half:=ceili(110.0/(circumference/ncols))+2
		var middle:=floori(fposmod(mid[1]+PI,TAU)/TAU*ncols)
		for ci in range(middle-half,middle+half+1):
			var col:=posmod(ci,ncols)
			var lat:float=clampf(-PI/2+(row+0.15+0.7*plant_noise(row,col,0,31))*step,-PI/2,PI/2)
			var lon:float=(col+0.15+0.7*plant_noise(row,col,0,32))*TAU/ncols-PI
			var pos:=local_xy(lat,lon)
			if floori(pos[0]/CHUNK_M)!=chunk.x or floori(pos[1]/CHUNK_M)!=chunk.y:continue
			if only_floating and (_flora_revision<FLORA_FLOATING_STOCK or plant_noise(row,col,0,HabitatRules.FLOATING_STOCK_DENSITY_SALT)>HabitatRules.FLOATING_STOCK_DENSITY):continue
			var f:=sample(lat,lon,180) # initial distribution is independent of season
			if only_floating and f.water!="freshwater lake":continue
			if f.water=="none" and environment_revision>0 and row%2==0 and col%2==0:
				var props:=[130,131] if f.landform_id in [16,17,47] else [12,104] if f.landform_id in [43,54] else [103] if f.landform_id==53 else [163] if f.landform_id==10 else [122,158] if f.landform_id==19 else []
				if not props.is_empty() and plant_noise(row,col,0,423)<.35:
					var detail_pick:=mini(props.size()-1,int(plant_noise(row,col,0,424)*props.size()))
					result.append({"id":"DETAIL:%s:%s:%s"%[world_seed,row,col],"asset":"PRS-%06d"%props[detail_pick],"position":Vector3(pos[0]-chunk.x*CHUNK_M,f.height-anchor_height,pos[1]-chunk.y*CHUNK_M),"rotation":plant_noise(row,col,0,425)*TAU,"scale":(5.0+18.0*plant_noise(row,col,0,426) if f.landform_id in [43,54] else 1.5+plant_noise(row,col,0,426)*(7.5 if f.fictional_terrain else 2.5)),"visual_only":true})
			var choice:=natural_plant_number(row,col,f,lat)
			if choice==0:continue
			var plant:Dictionary={"id":"PLANT:%s:%s:%s"%[world_seed,row,col],"lat":lat,"lon":lon,"asset":"PLT-%06d"%absi(choice),"position":Vector3(pos[0]-chunk.x*CHUNK_M,f.height-anchor_height,pos[1]-chunk.y*CHUNK_M),"rotation":plant_noise(row,col,0,35)*TAU,"scale":0.7+plant_noise(row,col,0,36)*0.6}
			if choice<0:
				plant["supplemental"]=true
				if _flora_revision>=FLORA_REGIONAL_TREES and HabitatRules.regional_tree_number(absi(choice)):plant["supplemental_revision"]=FLORA_REGIONAL_TREES
				if _flora_revision>=FLORA_WILD_STOCK and HabitatRules.wild_stock_number(absi(choice)):plant["supplemental_revision"]=FLORA_WILD_STOCK
				if _flora_revision>=FLORA_FOREST_STOCK and HabitatRules.forest_stock_number(absi(choice)):plant["supplemental_revision"]=FLORA_FOREST_STOCK
				if _flora_revision>=FLORA_RAW_STOCK and HabitatRules.raw_stock_number(absi(choice)):plant["supplemental_revision"]=FLORA_RAW_STOCK
				if _flora_revision>=FLORA_WILD_EXPANSION and HabitatRules.expansion_number(absi(choice)):plant["supplemental_revision"]=FLORA_WILD_EXPANSION
				if _flora_revision>=FLORA_BOTANICAL_CLIPPING and HabitatRules.botanical_number(absi(choice)):plant["supplemental_revision"]=FLORA_BOTANICAL_CLIPPING
				if _flora_revision>=FLORA_FLOATING_STOCK and HabitatRules.floating_stock_number(absi(choice)):
					plant["supplemental_revision"]=FLORA_FLOATING_STOCK
					plant["floating_stock"]=true
					# Physical surface, never place a floating fern on the bed.
					plant.position.y=float(f.water_height)-anchor_height+HabitatRules.FLOATING_VISUAL_HEIGHT_M
			result.append(plant)
	# Catalogued geological objects: one stable global identity per source.
	var midpoint:=geodesic(anchor_lat,anchor_lon,chunk.x*CHUNK_M+64,-chunk.y*CHUNK_M-64)
	var c:=cell(midpoint[0],midpoint[1])
	for dy in range(-1,2):
		for dx in range(-1,2):
			if c.y+dy<0 or c.y+dy>=HEIGHT:continue
			var idx:=(c.y+dy)*WIDTH+posmod(c.x+dx,WIDTH)
			for row in features.geology_by_cell.get(idx,[]):
				if str(row.id).begins_with("RCK"):continue # rock relief is part of terrain
				var point:=local_xy(row.lat,row.lon)
				if floori(point[0]/CHUNK_M)!=chunk.x or floori(point[1]/CHUNK_M)!=chunk.y:continue
				var site:=sample(row.lat,row.lon,day)
				if site.water!="none":continue
				result.append({"id":row.id,"asset":row.asset,"position":Vector3(point[0]-chunk.x*CHUNK_M,site.height-anchor_height,point[1]-chunk.y*CHUNK_M),"rotation":row.get("bearing",0.0),"scale":1.0})
	return result

func render_snapshot():
	# Read-only atlas, feature and environment resources are shared; local
	# anchor scalars are copied so map jumps cannot race an in-flight job.
	var copy=load("res://planet_world.gd").new()
	copy.atlas=atlas;copy.features=features;copy.environment=environment
	copy.world_seed=world_seed;copy.environment_revision=environment_revision;copy.reference_mode=reference_mode;copy._flora_revision=_flora_revision
	copy.anchor_lat=anchor_lat;copy.anchor_lon=anchor_lon;copy.anchor_height=anchor_height
	return copy

func _triangle_surface_y(p:Vector2,a:Vector3,b:Vector3,c:Vector3)->float:
	var v0:=Vector2(b.x-a.x,b.z-a.z);var v1:=Vector2(c.x-a.x,c.z-a.z);var q:=p-Vector2(a.x,a.z)
	var det:=v0.cross(v1)
	if absf(det)<.000001:return INF
	var u:=q.cross(v1)/det;var v:=v0.cross(q)/det
	if u<-.000001 or v<-.000001 or u+v>1.000001:return INF
	return a.y+u*(b.y-a.y)+v*(c.y-a.y)

func _floating_render_rows(rows:Array[Dictionary],ground:PackedVector3Array,water:PackedVector3Array,step:float)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for original in rows:
		if not original.get("floating_stock",false):out.append(original);continue
		var item:=original.duplicate(true)
		var positions:Array[Vector3]=[]
		# Five existing-model visual instances at most, sharing one logical
		# source ID and lifecycle. Every visual sits on the actual water face,
		# not on the bed, dry land, or above a steep bank.
		for offset in [Vector2.ZERO,Vector2(.25,0),Vector2(-.25,0),Vector2(0,.25),Vector2(0,-.25)]:
			var p:Vector2=Vector2(item.position.x,item.position.z)+offset
			if p.x<0.0 or p.y<0.0 or p.x>=CHUNK_M or p.y>=CHUNK_M:continue
			var surface:=INF
			for i in range(0,water.size(),3):
				var h:=_triangle_surface_y(p,water[i],water[i+1],water[i+2])
				if is_finite(h):surface=h;break
			if not is_finite(surface) or absf(surface-(item.position.y-HabitatRules.FLOATING_VISUAL_HEIGHT_M))>HabitatRules.FLOATING_MAX_RENDER_DEVIATION_M:continue
			var ix:=mini(GRID-1,int(floor(p.x/step)));var iz:=mini(GRID-1,int(floor(p.y/step)))
			var a:=iz*(GRID+1)+ix;var b:=a+1;var d:=a+GRID+1;var e:=d+1
			var g:=_triangle_surface_y(p,ground[a],ground[b],ground[d])
			if not is_finite(g):g=_triangle_surface_y(p,ground[b],ground[e],ground[d])
			if not is_finite(g) or g>surface-.1:continue
			positions.append(Vector3(p.x,surface+HabitatRules.FLOATING_VISUAL_HEIGHT_M,p.y))
		# An unsupported mixed shoreline triangle never produces a fake
		# selectable visual. Ecology remains at the same physical identity.
		if positions.is_empty():continue
		item.position=positions[0]
		item["floating_visual_positions"]=positions
		out.append(item)
	return out

func prepare_chunk_data(c:Vector2i,day:int=0,include_water:bool=true,include_natural:bool=true)->Dictionary:
	# Pure data preparation: no scene nodes, rendering resources, or GPU calls.
	var step:=float(CHUNK_M)/GRID
	var samples:Array[Dictionary]=[]
	var ground_vertices:=PackedVector3Array()
	var ground_colors:=PackedColorArray()
	var ground_conditions:=PackedVector2Array()
	var ground_indices:=PackedInt32Array()
	var water_vertices:=PackedVector3Array()
	var water_colors:=PackedColorArray()
	var water_conditions:=PackedVector2Array()
	var water_render_patches:Array=[]
	var smooth_shore:bool=has_method("shoreline_visual_enabled") and bool(call("shoreline_visual_enabled"))
	var has_wet_samples:=false
	for z in range(GRID+1):
		for x in range(GRID+1):
			var f:=local_sample(c.x*CHUNK_M+x*step,c.y*CHUNK_M+z*step,day)
			samples.append(f)
			has_wet_samples=has_wet_samples or f.water!="none"
			var color:Color=f.get("surface_color",PALETTE[f.biome])
			if environment_revision==0:
				if f.water!="none":color=Color("#397f9d")
				elif f.temp<-5:color=color.lerp(Color("#e1e8eb"),clampf(-f.temp/30.0,0,0.85))
			ground_colors.append(color)
			# Render-only packed UV2, from this exact already-sampled terrain vertex.
			var climate:Dictionary=f.get("climate",{})
			ground_conditions.append(Vector2(clampf(float(climate.get("snow_cover_m",0.0))/2.0,0.0,1.0),clampf(float(f.get("soil_moisture",f.get("moisture",0.4))),0.0,1.0)))
			ground_vertices.append(Vector3(x*step,f.height-anchor_height,z*step))
	for z in range(GRID):
		for x in range(GRID):
			var a:=z*(GRID+1)+x;var b:=a+1;var d:=a+GRID+1;var e:=d+1
			for i in [a,b,d,b,e,d]:ground_indices.append(i)
			if not include_water:continue
			# Only sample the water-cell center where wet corners or nearby water
			# are plausible. Narrow channels retain the center sample.
			var possible:=false
			for i in [a,b,d,e]:
				var corner:Dictionary=samples[i]
				if corner.water!="none" or corner.get("freshwater_distance_m",INF)<step*2 or corner.get("lake_distance_m",INF)<step*2 or corner.get("landform_id",0) in [11,18]:possible=true;break
			if not possible:continue
			var center:=local_sample(c.x*CHUNK_M+(x+.5)*step,c.y*CHUNK_M+(z+.5)*step,day)
			if smooth_shore:
				var patch:=V3ShoreVisual.patch(samples,ground_vertices,[a,b,d,e],center,anchor_height,water_vertices.size(),0 if center.water=="none" else 6)
				if not patch.is_empty():water_render_patches.append(patch)
			if center.water=="none":continue
			for i in [a,b,d,b,e,d]:
				var corner:Dictionary=samples[i]
				var h:float=corner.water_height if corner.water!="none" else corner.height-.15
				var wc:Color=corner.get("surface_color",Color("#397a98")) if corner.water!="none" else center.get("surface_color",Color("#397a98"))
				water_vertices.append(Vector3(ground_vertices[i].x,h-anchor_height,ground_vertices[i].z));water_colors.append(wc)
				# Render-only UV2: normalized six-metre depth and the original
				# exact corner wetness. No shore geometry or simulation changes.
				var wet:bool=corner.water!="none"
				water_conditions.append(Vector2(clampf((h-float(corner.height))/6.0,0.0,1.0) if wet else 0.0,1.0 if wet else 0.0))
	var natural:Array[Dictionary]=[]
	if include_natural:natural=natural_instances(c,day)
	if _flora_revision>=FLORA_FLOATING_STOCK and include_natural:natural=_floating_render_rows(natural,ground_vertices,water_vertices,step)
	var result:Dictionary={"chunk":c,"ground_vertices":ground_vertices,"ground_colors":ground_colors,"ground_conditions":ground_conditions,"ground_indices":ground_indices,"sample_day":day,"has_wet_samples":has_wet_samples,"water_vertices":water_vertices,"water_colors":water_colors,"water_conditions":water_conditions,"natural":natural}
	if not water_render_patches.is_empty():result["water_render_patches"]=water_render_patches
	return result

## High graphics, dry near-chunk rendering only. The coarse lattice and
## its edge interpolation are exact, preventing gaps beside 8 m chunks.
## This never generates extra natural instances or water, and never updates
## a simulation owner. The caller retains the original coarse mesh.
func prepare_ground_detail(base:Dictionary)->Dictionary:
	var c:Vector2i=base.chunk
	var day:int=base.sample_day
	var grid:=GRID*2
	var step:=float(CHUNK_M)/grid
	var vs:=PackedVector3Array()
	var cs:=PackedColorArray()
	var us:=PackedVector2Array()
	var indices:=PackedInt32Array()
	if base.get("has_wet_samples",false) or not base.water_vertices.is_empty():return {}
	for z in range(grid+1):
		for x in range(grid+1):
			var coarse_x:=x>>1;var coarse_z:=z>>1
			var i:=coarse_z*(GRID+1)+coarse_x
			if x%2==0 and z%2==0:
				vs.append(base.ground_vertices[i]);cs.append(base.ground_colors[i]);us.append(base.ground_conditions[i])
			elif x==0 or x==grid or z==0 or z==grid:
				# Odd edge sample lies exactly on the neighbor's original edge.
				var next:=i+1 if x%2 else i+GRID+1
				var a:Vector3=base.ground_vertices[i];var b:Vector3=base.ground_vertices[next]
				var ac:Color=base.ground_colors[i];var bc:Color=base.ground_colors[next]
				var au:Vector2=base.ground_conditions[i];var bu:Vector2=base.ground_conditions[next]
				vs.append(a.lerp(b,.5));cs.append(ac.lerp(bc,.5));us.append(au.lerp(bu,.5))
			else:
				var f:Dictionary=local_sample(c.x*CHUNK_M+x*step,c.y*CHUNK_M+z*step,day)
				# A newly sampled water cell needs a correspondingly detailed
				# surface and shoreline. Keep the exact coarse mesh instead.
				if f.water!="none":return {}
				var color:Color=f.get("surface_color",PALETTE[f.biome])
				if environment_revision==0 and f.temp<-5:color=color.lerp(Color("#e1e8eb"),clampf(-f.temp/30.0,0,0.85))
				var climate:Dictionary=f.get("climate",{})
				vs.append(Vector3(x*step,f.height-anchor_height,z*step));cs.append(color)
				us.append(Vector2(clampf(float(climate.get("snow_cover_m",0.0))/2.0,0.0,1.0),clampf(float(f.get("soil_moisture",f.get("moisture",0.4))),0.0,1.0)))
	for z in range(grid):
		for x in range(grid):
			var a:=z*(grid+1)+x;var b:=a+1;var d:=a+grid+1;var e:=d+1
			for i in [a,b,d,b,e,d]:indices.append(i)
	var result:={"ground_vertices":vs,"ground_colors":cs,"ground_conditions":us,"ground_indices":indices}
	if base.has("ground_coarse_normals"):result["ground_coarse_normals"]=base.ground_coarse_normals
	return result

func coarse_ground_normals(mesh:ArrayMesh)->PackedVector3Array:
	# SurfaceTool reindexes. Map original coarse normals by exact lattice site,
	# so the fine border matches the retained coarse mesh shading.
	var arrays:=mesh.surface_get_arrays(0)
	var result:=PackedVector3Array();result.resize((GRID+1)*(GRID+1))
	var step:=float(CHUNK_M)/GRID
	for i in range(arrays[Mesh.ARRAY_VERTEX].size()):
		var p:Vector3=arrays[Mesh.ARRAY_VERTEX][i]
		result[roundi(p.z/step)*(GRID+1)+roundi(p.x/step)]=arrays[Mesh.ARRAY_NORMAL][i]
	return result

func water_visual_mesh(data:Dictionary)->ArrayMesh:
	if data.has("water_render_patches"):
		var visual:=V3ShoreVisual.build(data)
		if visual!=null:return visual
	return mesh_from_prepared(data,true)

func mesh_from_prepared(data:Dictionary,water:bool=false)->ArrayMesh:
	# Main/render thread only: small bounded mesh construction.
	var vs:PackedVector3Array=data.water_vertices if water else data.ground_vertices
	var cs:PackedColorArray=data.water_colors if water else data.ground_colors
	if vs.is_empty():return ArrayMesh.new()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(vs.size()):
		st.set_color(cs[i])
		if not water:st.set_uv2(data.ground_conditions[i])
		elif data.has("water_conditions") and data.water_conditions.size()==vs.size():st.set_uv2(data.water_conditions[i])
		st.add_vertex(vs[i])
	if not water:
		for i in data.ground_indices:st.add_index(i)
	st.generate_normals()
	var mesh:=st.commit()
	if not water and data.has("ground_coarse_normals"):
		var arrays:=mesh.surface_get_arrays(0)
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var coarse:PackedVector3Array=data.ground_coarse_normals
		var grid:=GRID*2;var step:=float(CHUNK_M)/grid
		for j in range(normals.size()):
			var v:Vector3=arrays[Mesh.ARRAY_VERTEX][j]
			var x:=roundi(v.x/step);var z:=roundi(v.z/step)
			if not (x==0 or x==grid or z==0 or z==grid):continue
			var i:=(z>>1)*(GRID+1)+(x>>1)
			var normal:=coarse[i]
			if x%2:normal=normal.lerp(coarse[i+1],.5).normalized()
			elif z%2:normal=normal.lerp(coarse[i+GRID+1],.5).normalized()
			normals[j]=normal
		arrays[Mesh.ARRAY_NORMAL]=normals
		var refined:=ArrayMesh.new();refined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return refined
	return mesh

func build_chunk(c:Vector2i,day:int=0)->ArrayMesh:
	return mesh_from_prepared(prepare_chunk_data(c,day,false,false),false)

func build_water(c:Vector2i,day:int=0)->ArrayMesh:
	return mesh_from_prepared(prepare_chunk_data(c,day,true,false),true)

func map_image()->Image:
	var pixels:=PackedByteArray();pixels.resize(WIDTH*HEIGHT*3)
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var i:=(y*WIDTH+x)*RECORD
			var b:int=atlas[i+1]
			var color:Color=PALETTE[b]
			if atlas[i]>0:color=[Color("#2c6391"),Color("#1b4e7c"),Color("#103b66")][atlas[i]-1]
			elif not features.route_cells.is_empty() and features.route_cells[y*WIDTH+x]:color=Color("#4386a6")
			var j:=((HEIGHT-1-y)*WIDTH+x)*3
			pixels[j]=roundi(color.r*255);pixels[j+1]=roundi(color.g*255);pixels[j+2]=roundi(color.b*255)
	return Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_RGB8,pixels)

func atlas_hash()->String:
	if atlas.is_empty():return ""
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256);ctx.update(atlas)
	return ctx.finish().hex_encode()

func save_geography(path:String,_reference:bool=false)->Error:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:return FileAccess.get_open_error()
	var descriptor:Dictionary={"version":generator_revision,"environment_revision":environment_revision,"seed":str(world_seed),"reference":reference_mode,"atlas_sha256":atlas_hash(),"environment_sha256":environment_hash() if environment_revision>0 else ""}
	if _flora_revision!=FLORA_LEGACY:
		descriptor["version"]=SUPPLEMENTAL_GEOGRAPHY_SCHEMA;descriptor["generator_revision"]=generator_revision;descriptor["flora_revision"]=_flora_revision;descriptor["flora_contract"]=flora_contract(_flora_revision)
	file.store_string(JSON.stringify(descriptor))
	return file.get_error()

func load_geography(path:String)->bool:
	var p=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not p is Dictionary or (p.get("version",0)!=generator_revision and p.get("version",0)!=SUPPLEMENTAL_GEOGRAPHY_SCHEMA):return false
	if not p.get("seed","").is_valid_int():return false
	var env_version:int=p.get("environment_revision",0)
	if env_version<0 or env_version>1:return false
	var seed:int=int(p.seed)
	var flora:=saved_flora_revision(p,seed)
	if flora<0:return false
	if flora!=FLORA_LEGACY:
		if p.get("version")!=SUPPLEMENTAL_GEOGRAPHY_SCHEMA or p.get("generator_revision")!=generator_revision or p.get("reference",false) or env_version==0:return false
	elif p.get("version")!=generator_revision or p.has("generator_revision"):return false
	var candidate=load("res://planet_world.gd").new()
	var valid:bool=candidate.load_atlas() if p.get("reference",false) else candidate.new_world(seed,int(flora))
	if not valid or candidate.atlas_hash()!=p.get("atlas_sha256",""):return false
	if env_version>0 and candidate.environment_hash()!=p.get("environment_sha256",""):return false
	world_seed=candidate.world_seed;atlas=candidate.atlas;features=candidate.features
	environment=candidate.environment;environment_revision=env_version;reference_mode=candidate.reference_mode;_flora_revision=candidate._flora_revision
	return true

func environment_hash()->String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256);ctx.update(environment.provinces)
	ctx.update(environment.landmass_cells.to_byte_array())
	ctx.update(environment.profile_source_bytes)
	return ctx.finish().hex_encode()

func environment_map_image()->Image:
	return environment.image()

func assess_site(lat:float,lon:float,footprint_m:float,day:int=0)->Dictionary:
	# Geography-side footprint assessment only. Construction and ownership
	# remain in future game systems. Measurement is spherical metres.
	var half:=clampf(footprint_m,2.0,2000.0)/2
	var center:Dictionary=sample(lat,lon,day)
	var heights:Array[float]=[center.height]
	var submerged:bool=center.water!="none"
	for d in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		var geo:=geodesic(lat,lon,d.x*half,d.y*half)
		var corner:=sample(geo[0],geo[1],day)
		heights.append(corner.height)
		submerged=submerged or corner.water!="none"
	var slope:=rad_to_deg(atan2(float(heights.max())-float(heights.min()),sqrt(2.0)*2*half))
	var hazard:Array=center.get("hazards",[])
	var status:="prohibited" if submerged or slope>38 else "conditional" if slope>12 or center.get("soil_moisture",0.0)>.8 or not hazard.is_empty() else "suitable"
	return {"result":status,"slope_degrees":slope,"submerged":submerged,"landform":center.get("landform","terrain"),"soil":center.get("soil_type","unknown"),"water_distance_m":center.get("freshwater_distance_m",INF),"hazards":hazard}

func aquatic_vegetation_candidate(lat:float,lon:float,ordinal:int=0)->Dictionary:
	# Initial stable candidate, never increases biological stocks.
	var f:=sample(lat,lon,180)
	var d:float=f.get("water_depth_m",INF)
	if f.water!="ocean" or d<.2 or d>30:return {}
	var pool:Array=f.get("vegetation_pool",[])
	var marine:Array=[]
	for id in pool:
		if id in [256,288]:marine.append(id)
	if marine.is_empty():return {}
	var u:=roundi(lat*1e8);var v:=roundi(lon*1e8)
	var i:=mini(marine.size()-1,int(lattice(u,v,ordinal,432)*marine.size()))
	return {"id":"MARINE_PLANT:%s:%s:%s:%s"%[world_seed,u,v,ordinal],"asset":"PLT-%06d"%marine[i],"lat":lat,"lon":lon,"depth_m":d}
