class_name OriginFallLooseSources
extends RefCounted
## Sparse finite accessible surface material, raw freshwater and detached
## branch litter. Not ore reserves, whole river volume or actual hydrology.
const SCHEMA:=4
const WILD_SEED_SCHEMA:=5
const BOTANICAL_SCHEMA:=6
const Botanical=preload("res://game/scripts/botanical_clipping.gd")
const WildSeedSites=preload("res://game/scripts/wild_seed_sites.gd")
const VolcanicMargin=preload("res://game/scripts/volcanic_margin_stock.gd")
const GraniteMargin=preload("res://game/scripts/granite_margin_stock.gd")
const LimestoneMargin=preload("res://game/scripts/limestone_margin_stock.gd")
const BallClayMargin=preload("res://game/scripts/ball_clay_margin_stock.gd")
const FireclayMargin=preload("res://game/scripts/fireclay_margin_stock.gd")
const MagnetiteMargin=preload("res://game/scripts/river_magnetite_margin_stock.gd")
const PumiceMargin=preload("res://game/scripts/pumice_margin_stock.gd")
const SpringSeep=preload("res://game/scripts/spring_seep_stock.gd")
const CoastalDebris=preload("res://game/scripts/coastal_debris_stock.gd")
const HaliteCoast=preload("res://game/scripts/halite_coast_stock.gd")
const MineralOutcrop=preload("res://game/scripts/mineral_outcrop_stock.gd")
const SilicaNodule=preload("res://game/scripts/silica_nodule_stock.gd")
const BAMBOO_SCHEMA:=3
const REED_POOL_SCHEMA:=2
const LEGACY_SCHEMA:=1
const REED_CHOICES=["common_reed_fiber","common_reed_culm","common_reed"]
const CALDERA_CHOICES=["andesite","pumice","rhyolite","scoria","tuff"]
const CALDERA_DAILY_LIMIT:=3
const EXACT_SOURCE_WORKER_MAX:=6
const API_VERSION:=1
const CELL_M:=32.0
const REACH_M:=160.0
const MAX_SITES:=10000
const MAX_RECEIPTS:=50000
const MAX_WORK:=4096
var world
var ecology
var production
var sites:Dictionary={}
var receipts:Dictionary={}
var renewable_ids:Array[String]=[]
var clock:int=0
var pending:bool=false
var cursor:int=0
var valid:=false
var _coastal_sources_enabled:=true # Derived from authenticated source catalog; never persisted.
const Catalog=preload("res://production_catalog.gd")
var _wild_seed_occupation_guard:Callable
# Derived current-day per-worker exact source receipt guard; never a second stock authority.
var _named_source_day:=-1
var _named_source_workers:Dictionary={}
func _init(source_ecology,stock_backend)->void:
	ecology=source_ecology;production=stock_backend
	if ecology==null or production==null:return
	world=ecology.world
	if world==null or not production.catalog.valid:return
	for id in ["cobble","river_pebble","river_gravel","river_sand","alluvial_clay","basalt","limestone","river_freshwater","lake_freshwater","oak_branch","oak_leaf","willow_branch","willow_twig","common_reed_fiber","common_reed_culm","common_reed","bamboo_culm"]:
		if not production.catalog.has_resource(id):return
	for id in CALDERA_CHOICES:
		if not production.catalog.has_resource(id):return
	if not production.catalog.has_resource(VolcanicMargin.RESOURCE):return
	if WildSeedSites.enabled(world) and not production.catalog.has_resource(GraniteMargin.RESOURCE):return
	if SpringSeep.enabled(world) and not production.catalog.has_resource(SpringSeep.RESOURCE):return
	if HaliteCoast.enabled(world) and not production.catalog.has_resource(HaliteCoast.RESOURCE):return
	if CoastalDebris.enabled(world):
		var missing:Array[String]=[]
		for id in CoastalDebris.RESOURCES:
			if not production.catalog.has_resource(id):missing.append(id)
		if not missing.is_empty():
			# Historical replay catalogs may predate this additive source family.
			# Only an exact, pinned predecessor of the current catalog that
			# predates every coastal resource can omit it. Current catalog or
			# arbitrary/partially deficient catalogs still fail closed.
			if missing.size()!=CoastalDebris.RESOURCES.size():return
			var current=Catalog.new()
			if not current.valid or not current.compatibility_errors.is_empty() or current.digest==production.catalog.digest or not current.accepts_save_digest(production.catalog.digest):return
			for id in missing:
				if not current.has_resource(id) or current.save_resource_allowed(production.catalog.digest,id):return
			_coastal_sources_enabled=false
	if SilicaNodule.enabled(world):
		for id in SilicaNodule.RESOURCES:
			if not production.catalog.has_resource(id):return
	if MineralOutcrop.enabled(world):
		for id in MineralOutcrop.RESOURCES+MineralOutcrop.Ore.RESOURCES:
			if not production.catalog.has_resource(id):return
	if MineralOutcrop.NativeRock.enabled(world):
		for id in MineralOutcrop.NativeRock.RESOURCES:
			if not production.catalog.has_resource(id):return
	if Botanical.enabled(world):
		var products:=Botanical.products_for_revision(int(world.flora_revision()))
		for asset in products:
			if not production.catalog.has_resource(str(products[asset][0])):return
	clock=int(ecology.tick)/int(ecology.DAY_TICKS);valid=true

func _whole(x:Variant,lo:int,hi:int)->bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(x)) and float(x)==floorf(float(x)) and float(x)>=lo and float(x)<=hi

func _pos_ok(lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI

func _request_ok(id:String)->bool:
	if id.is_empty() or id.length()>80:return false
	for c in id:
		if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-:":return false
	return true

func _boundary()->bool:
	return valid and not pending and ecology.pending.is_empty() and ecology.fast_day==0 and (ecology.plants==null or not ecology.plants.pending) and not production.is_tick_pending() and clock==int(ecology.tick)/int(ecology.DAY_TICKS)

static func source_point(world,row:int,col:int)->Array[float]:
	var rows:=ceili(PI*world.RADIUS_M/CELL_M)
	if row<0 or row>=rows:return []
	var lat:=clampf(-PI/2+(float(row)+.5)*CELL_M/world.RADIUS_M,-PI/2,PI/2)
	var columns:=maxi(1,roundi(TAU*world.RADIUS_M*maxf(0.0,cos(lat))/CELL_M))
	if col<0 or col>=columns:return []
	return [lat,(float(col)+.5)*TAU/columns-PI]

static func source_indices(world,lat:float,lon:float)->Array[int]:
	var row:=floori((lat+PI/2)*world.RADIUS_M/CELL_M)
	var center_lat:=clampf(-PI/2+(float(row)+.5)*CELL_M/world.RADIUS_M,-PI/2,PI/2)
	var columns:=maxi(1,roundi(TAU*world.RADIUS_M*maxf(0.0,cos(center_lat))/CELL_M))
	return [row,clampi(floori(fposmod(lon+PI,TAU)/TAU*columns),0,columns-1)]

static func source_near_river(world,lat:float,lon:float)->bool:
	# Verify actual river water nearby, not merely a blue map or wet soil.
	for offset in [Vector2(32,0),Vector2(-32,0),Vector2(0,32),Vector2(0,-32),Vector2(32,32),Vector2(-32,32),Vector2(32,-32),Vector2(-32,-32)]:
		var pt:Array=world.geodesic(lat,lon,offset.x,offset.y)
		var s:Dictionary=world.sample(pt[0],pt[1],180)
		if s.water=="river" and s.get("salinity","")=="fresh":return true
	return false

# Witness the original seeded bank material classification without
# recursively resolving newly introduced margin resources.
static func has_nearby_original_clay(world,lat:float,lon:float)->bool:
	for direction in 8:
		var angle:=TAU*float(direction)/8.0
		for reach in [32.0,64.0,96.0]:
			var p:Array=world.geodesic(lat,lon,reach*cos(angle),reach*sin(angle))
			if not world.valid_location(p[0],p[1]):continue
			var ix:=source_indices(world,p[0],p[1])
			if float(world.lattice(ix[0],ix[1],0,681))<.75:continue
			var center:=source_point(world,ix[0],ix[1])
			if center.is_empty() or float(world.distance_m(lat,lon,center[0],center[1]))>96.0:continue
			var s:Dictionary=world.sample(center[0],center[1],180)
			if s.water=="none" and int(s.get("ocean",0))==0 and int(s.get("landform_id",0)) in [21,22,23,39] and float(s.get("freshwater_distance_m",INF))<=48.0 and source_near_river(world,center[0],center[1]):return true
	return false

# Exact original river-sand classification, not a recursive call to
# additive geology. Witnesses the same historical seeded source identity.
static func has_nearby_original_sand(world,lat:float,lon:float)->bool:
	for direction in 8:
		var angle:=TAU*float(direction)/8.0
		for reach in [32.0,64.0,96.0]:
			var p:Array=world.geodesic(lat,lon,reach*cos(angle),reach*sin(angle))
			if not world.valid_location(p[0],p[1]):continue
			var ix:=source_indices(world,p[0],p[1])
			var n:float=world.lattice(ix[0],ix[1],0,681)
			if n<.5 or n>=.75:continue
			var center:=source_point(world,ix[0],ix[1])
			if center.is_empty() or world.distance_m(lat,lon,center[0],center[1])>96.0:continue
			var s:Dictionary=world.sample(center[0],center[1],180)
			if s.water=="none" and int(s.get("ocean",0))==0 and int(s.get("landform_id",0)) in [21,22,23,39] and float(s.get("freshwater_distance_m",INF))<=48.0 and source_near_river(world,center[0],center[1]):return true
	return false

# Resolve the pre-existing authoritative source for a neighboring cell;
# never a recursive call into the newly added silica policy itself.
static func has_nearby_limestone(world,lat:float,lon:float)->bool:
	var visited:Dictionary={}
	for i in 8:
		var angle:=float(i)*PI/4.0
		for reach in [32.0,64.0,96.0]:
			var p:Array=world.geodesic(lat,lon,reach*cos(angle),reach*sin(angle))
			if not world.valid_location(p[0],p[1]):continue
			var ix:=source_indices(world,p[0],p[1])
			if visited.has(ix):continue
			visited[ix]=true
			var center:=source_point(world,ix[0],ix[1])
			if center.is_empty() or world.distance_m(lat,lon,center[0],center[1])>SilicaNodule.REACH_M:continue
			var prior:=geographic_source(world,ix[0],ix[1],false)
			if prior.get("resource_id")=="limestone":return true
	return false

# Verify actual granite already selected by an earlier source policy, not
# a hypothetical deposit. The pre-silica lookup cannot recurse here.
static func has_nearby_granite(world,lat:float,lon:float)->bool:
	var visited:Dictionary={}
	for i in 8:
		var angle:=float(i)*TAU/8.0
		for reach in [32.0,64.0,96.0]:
			var p:Array=world.geodesic(lat,lon,reach*cos(angle),reach*sin(angle))
			if not world.valid_location(p[0],p[1]):continue
			var ix:=source_indices(world,p[0],p[1])
			if visited.has(ix):continue
			visited[ix]=true
			var center:=source_point(world,ix[0],ix[1])
			if center.is_empty() or world.distance_m(lat,lon,center[0],center[1])>MineralOutcrop.REACH_M:continue
			# Only dry high foothills can contain this earlier source.
			var prior:Dictionary=geographic_source(world,ix[0],ix[1],false)
			if prior.get("resource_id")=="granite":return true
	return false

## Prior immutable geological stock beside this cell; never consult the new
## ore resolver while witnessing it. At most twelve exact source centers.
static func earlier_ore_witness(world,row:int,col:int,lat:float,lon:float,resource:String)->bool:
	for offset in [Vector2i(-1,-1),Vector2i(0,-1),Vector2i(1,-1),Vector2i(-1,0),Vector2i(1,0),Vector2i(-1,1),Vector2i(0,1),Vector2i(1,1),Vector2i(-2,0),Vector2i(2,0),Vector2i(0,-2),Vector2i(0,2)]:
		var rr:int=row+offset.y;var cc:int=col+offset.x
		# Reject the exact earlier source's deterministic selection before
		# sampling terrain or walking nested adjacency policies.
		var signature:=("%s:%s:%d:%d"%[MagnetiteMargin.POLICY if resource=="river_magnetite_sand" else MineralOutcrop.POLICY,str(world.world_seed),rr,cc]).sha256_text()
		if resource=="kaolin_clay":signature=("%s:kaolin:%s:%d:%d"%[MineralOutcrop.POLICY,str(world.world_seed),rr,cc]).sha256_text()
		var chance:float=MagnetiteMargin.CHANCE if resource=="river_magnetite_sand" else MineralOutcrop.CHANCE
		if float(signature.left(8).hex_to_int())/4294967296.0>=chance:continue
		var pt:=source_point(world,rr,cc)
		if pt.is_empty() or world.distance_m(lat,lon,pt[0],pt[1])>MineralOutcrop.Ore.MAX_WITNESS_REACH:continue
		var base:Dictionary=world.sample_base(pt[0],pt[1],180)
		# Cheap group-specific prior-source rejection.
		var biome:=int(base.get("biome",-1));var height:=float(base.get("height",0));var moisture:=float(base.get("moisture",1));var distance:=float(base.get("freshwater_distance_m",INF))
		if base.get("water")!="none":continue
		if resource in ["gypsum_rock","river_magnetite_sand"] and (biome!=11 or height<=2 or distance<=48 or distance>192):continue
		if resource=="native_copper" and (biome in [0,8,10,14] or height<150 or moisture>.66):continue
		if resource=="cassiterite" and (biome not in [2,3,4,5,7] or height<300 or moisture>.70):continue
		if resource=="kaolin_clay" and (biome not in [2,3,4,5,7] or height<150 or moisture<.50 or distance<=48):continue
		var candidate:Dictionary={}
		if resource=="river_magnetite_sand":
			candidate=MagnetiteMargin.candidate(world,rr,cc,pt[0],pt[1],base,has_nearby_original_sand,source_near_river)
		else:
			candidate=MineralOutcrop.candidate(world,rr,cc,pt[0],pt[1],base,has_nearby_limestone,has_nearby_granite)
		if candidate.get("resource_id")!=resource:continue
		# Verify precedence of every prior occupied source; candidate alone
		# is not evidence of the actual selected geography.
		var old:=geographic_source(world,rr,cc,true,false,false)
		if resource=="river_magnetite_sand" and old==candidate:return true
		if resource!="river_magnetite_sand" and old.is_empty():return true
	return false

static func geographic_source(world,row:int,col:int,allow_silica:bool=true,allow_outcrop:bool=true,allow_weathered_ore:bool=true,allow_coastal:bool=true,allow_native_rock:bool=true)->Dictionary:
	var pt:=source_point(world,row,col)
	if pt.is_empty():return {}
	var lat:float=pt[0];var lon:float=pt[1]
	var s:Dictionary=world.sample(lat,lon,180)
	var resource:="";var kind:="stone";var interval:=0;var rate:=0
	var n:float=world.lattice(row,col,0,681)
	if s.get("salinity","")=="fresh" and s.water in ["river","freshwater lake"] and float(s.get("water_depth_m",INF))<=3.0:
		resource="river_freshwater" if s.water=="river" else "lake_freshwater"
		kind="water";interval=1;rate=4 if s.water=="river" else 2
	elif s.water=="none" and int(s.get("ocean",0))==0:
		var shape:int=int(s.get("landform_id",0))
		if shape in [21,22,23,39] and float(s.get("freshwater_distance_m",INF))<=48.0 and source_near_river(world,lat,lon):
			resource=["river_pebble","river_gravel","river_sand","alluvial_clay"][mini(3,floori(n*4))]
		elif shape==16:resource="basalt"
		# A previously unassigned terrestrial caldera cell contains one
		# seeded loose volcanic material. Never mint multiple resources
		# from the same physical surface or from a visual deposit marker.
		elif shape==17:
			resource=CALDERA_CHOICES[mini(CALDERA_CHOICES.size()-1,floori(n*CALDERA_CHOICES.size()))]
			kind="surface_geology"
		elif shape==19:resource="limestone"
		elif shape in [3,9,12,20,27]:resource="cobble"
	if resource.is_empty():
		# Explicitly additive to the original source identity resolver. No
		# original occupied source is rerolled; accepted historical sites and
		# receipts remain exact. Negative queries were never persisted.
		var volcanic:=VolcanicMargin.candidate(world,row,col,lat,lon,s)
		if not volcanic.is_empty():return volcanic
		var granite:=GraniteMargin.candidate(world,row,col,lat,lon,s)
		if not granite.is_empty():return granite
		var limestone:=LimestoneMargin.candidate(world,row,col,lat,lon,s)
		if not limestone.is_empty():return limestone
		var pumice:=PumiceMargin.candidate(world,row,col,lat,lon,s)
		if not pumice.is_empty():return pumice
		var fireclay:=FireclayMargin.candidate(world,row,col,lat,lon,s,has_nearby_original_clay)
		if not fireclay.is_empty():return fireclay
		var ball_clay:=BallClayMargin.candidate(world,row,col,lat,lon,s,has_nearby_original_clay)
		if not ball_clay.is_empty():return ball_clay
		var magnetite:=MagnetiteMargin.candidate(world,row,col,lat,lon,s,has_nearby_original_sand,source_near_river)
		if not magnetite.is_empty():return magnetite
		var spring:=SpringSeep.candidate(world,row,col,lat,lon,s)
		if not spring.is_empty():return spring
		var salt:=HaliteCoast.candidate(world,row,col,lat,lon,s)
		if not salt.is_empty():return salt
		if not allow_silica:return {}
		var silica:=SilicaNodule.candidate(world,row,col,lat,lon,s,has_nearby_limestone)
		if not silica.is_empty() or not allow_outcrop:return silica
		var prior_outcrop:=MineralOutcrop.candidate(world,row,col,lat,lon,s,has_nearby_limestone,has_nearby_granite)
		if not prior_outcrop.is_empty() or not allow_weathered_ore:return prior_outcrop
		var prior_ore:=MineralOutcrop.Ore.candidate(world,row,col,lat,lon,s,earlier_ore_witness)
		if not prior_ore.is_empty() or not allow_coastal:return prior_ore
		var coastal:=CoastalDebris.candidate(world,row,col,lat,lon,s)
		if not coastal.is_empty() or not allow_native_rock:return coastal
		return MineralOutcrop.NativeRock.candidate(world,row,col,lat,lon,world.sample_base(lat,lon,180)) if MineralOutcrop.NativeRock.enabled(world) else {}
	var capacity:=20+floori(n*17) if kind=="water" else 10+floori(n*13)
	var source_id:="SITE:%s:%s:%s:%s"%[world.world_seed,row,col,resource]
	var evidence:="Actual freshwater sampled point" if kind=="water" else "Actual eligible terrestrial landform; finite loose surface material only"
	if kind=="surface_geology":
		evidence="Actual volcanic caldera ground; hand-accessible game stock only. Maximum three units per site per game day; no regeneration, excavation or ore reserves."
	return {"id":source_id,"kind":kind,"resource_id":resource,"lat":lat,"lon":lon,"capacity":capacity,"interval":interval,"rate":rate,"plant_id":"","evidence":evidence}

func _site_point(row:int,col:int)->Array[float]:return source_point(world,row,col)
func _site_indices(lat:float,lon:float)->Array[int]:return source_indices(world,lat,lon)
func _near_river(lat:float,lon:float)->bool:return source_near_river(world,lat,lon)
func _site_definition(row:int,col:int)->Dictionary:return geographic_source(world,row,col,true,true,true,_coastal_sources_enabled)

## Read-only site assessment helper: a nearby naturally finite loose pebble
## source is geographic evidence, not an inventory, reserve or stock grant.
## Reuse the exact original procedural source definition. Cheap seeded class
## rejection first, at most 25 geographically local candidate cells.
static func nearby_river_pebble(world,lat:float,lon:float,day:int=180)->Dictionary:
	if world==null or not world.has_method("geodesic") or not world.has_method("lattice") or not world.has_method("distance_m"):return {}
	if not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI:return {}
	var seen:Dictionary={}
	for offset in [Vector2.ZERO,Vector2(32,0),Vector2(-32,0),Vector2(0,32),Vector2(0,-32),Vector2(32,32),Vector2(-32,32),Vector2(32,-32),Vector2(-32,-32),Vector2(64,0),Vector2(-64,0),Vector2(0,64),Vector2(0,-64),Vector2(64,32),Vector2(64,-32),Vector2(-64,32),Vector2(-64,-32),Vector2(32,64),Vector2(-32,64),Vector2(32,-64),Vector2(-32,-64),Vector2(64,64),Vector2(-64,64),Vector2(64,-64),Vector2(-64,-64)]:
		var point:Array=world.geodesic(lat,lon,offset.x,offset.y)
		var ix:=source_indices(world,float(point[0]),float(point[1]))
		var key:="[%s,%s]"%[ix[0],ix[1]]
		if seen.has(key):continue
		seen[key]=true
		# River pebble is the first quarter of the existing seeded bank
		# material selector; do not alter the original source assignment.
		if float(world.lattice(ix[0],ix[1],0,681))>=.25:continue
		var center:=source_point(world,ix[0],ix[1])
		if center.is_empty() or float(world.distance_m(lat,lon,center[0],center[1]))>96.0:continue
		var row:=geographic_source(world,ix[0],ix[1])
		if row.get("resource_id")=="river_pebble" and dry_pebble_route(world,lat,lon,row,day):return row
	return {}

## Short bounded terrain check, not an NPC pathfinder or logistics grant.
static func dry_pebble_route(world,lat:float,lon:float,row:Dictionary,day:int)->bool:
	var distance:float=world.distance_m(lat,lon,float(row.lat),float(row.lon))
	if not is_finite(distance) or distance>96.0:return false
	var target_lat:=float(row.lat);var delta_lon:=fposmod(float(row.lon)-lon+PI,TAU)-PI
	var bearing:=atan2(sin(delta_lon)*cos(target_lat),cos(lat)*sin(target_lat)-sin(lat)*cos(target_lat)*cos(delta_lon))
	var segments:=maxi(1,ceili(distance/10.0))
	for i in range(segments+1):
		var offset:=distance*float(i)/segments
		var point:Array=world.geodesic(lat,lon,offset*sin(bearing),offset*cos(bearing))
		var sample:Dictionary=world.sample(point[0],point[1],day)
		var cost:=float(sample.get("travel_cost",INF))
		if sample.get("water","unknown")!="none" or not is_finite(cost) or cost>4.0 or "steep terrain" in sample.get("hazards",[]):return false
	return true

static func plant_resource_ids(asset:String,revision:int=Botanical.MIN_REVISION)->Array[String]:
	match asset:
		"PLT-000026":return ["oak_branch","oak_leaf"]
		"PLT-000055":return ["willow_branch","willow_twig"]
		"PLT-000171":return ["common_reed_fiber","common_reed_culm","common_reed"]
		"PLT-000163":return ["bamboo_culm"]
	return Botanical.resources_for(asset,revision)

func _plant_litter_resources(asset:String)->Array[String]:
	return plant_resource_ids(asset,int(world.flora_revision()) if world.has_method("flora_revision") else 0)

func _branch_definition(plant_id:String,resource:String,locations:Dictionary)->Dictionary:
	if not locations.has(plant_id):return {}
	var loc:Dictionary=locations[plant_id]
	if resource not in _plant_litter_resources(str(loc.get("asset",""))):return {}
	if not plant_id.begins_with("PLANT:"+str(world.world_seed)+":"):return {}
	if Botanical.enabled(world) and not Botanical.product(str(loc.asset),int(world.flora_revision())).is_empty():
		return Botanical.definition(world,plant_id,str(loc.asset),resource,float(loc.lat),float(loc.lon))
	if resource=="bamboo_culm":
		# A bounded clump of accessible mature culms, never the whole root,
		# tree wood lane, edible stock or a fictional duplicate resource.
		return {"id":"LITTER:"+plant_id+":"+resource,"kind":"plant_cutting","resource_id":resource,"lat":float(loc.lat),"lon":float(loc.lon),"capacity":4+posmod((plant_id+resource).hash(),5),"interval":60,"rate":1,"plant_id":plant_id,"evidence":"Finite mature bamboo culms from actual named clump; growth-limited partial harvest"}
	var leaf:=resource=="oak_leaf";var reed:bool=resource in REED_CHOICES
	# Keep the exact previous fiber pool identity and capacity, regardless of
	# the selected canonical aboveground product. Old receipts remain valid.
	var pool_resource:="common_reed_fiber" if reed else resource
	var capacity:=(5 if leaf else 3 if reed else 4)+posmod((plant_id+pool_resource).hash(),5)
	return {"id":"LITTER:"+plant_id+":"+resource,"kind":"reed_fiber" if reed else "litter","resource_id":resource,"lat":float(loc.lat),"lon":float(loc.lon),"capacity":capacity,"interval":14 if reed else 7,"rate":1,"plant_id":plant_id,"evidence":("Finite aboveground fiber stock from actual mature common reed" if resource=="common_reed_fiber" else "Alternative canonical aboveground reed material from the same finite mature reed pool") if reed else "Detached leaf or branch-size litter of actual named tree; separate from live trunk"}

func wild_seed_search_id(lat:float,lon:float)->String:
	return WildSeedSites.cell_id(world,lat,lon)

func set_wild_seed_occupation_guard(guard:Callable=Callable())->void:
	_wild_seed_occupation_guard=guard

# One renewable supply per eligible search cell. Different tasks never create
# extra copies of the same source. Regeneration runs on the ecology clock.
func _area_source(id:String)->Dictionary:
	if not WildSeedSites.enabled(world) or id.length()>96:return {}
	var parts:=id.split(":")
	if parts.size()!=5 or parts[1]!="SEED" or parts[2]!=str(world.world_seed) or not parts[3].is_valid_int() or not parts[4].is_valid_int():return {}
	var task:=parts[0]
	if task not in ["wood","stone","herbs","crops"]:return {}
	var x:=int(parts[3]);var z:=int(parts[4])
	var edge:=float(world.side_length_m)-0.5
	if x<0 or z<0 or x*32>edge or z*32>edge:return {}
	var pt:Array=world.from_global_meters(minf(x*32+16,edge),minf(z*32+16,edge))
	if pt.size()!=2 or id!=task+":"+WildSeedSites.cell_id(world,pt[0],pt[1]):return {}
	var base:Dictionary=world.sample_base(pt[0],pt[1],180)
	if base.get("water","")!="none":return {}
	var resource:="oak_branch" if task=="wood" else "cobble"
	var interval:=1
	var cap:=8
	if task in ["herbs","crops"]:
		var roll:=id.sha256_text()
		if roll.substr(0,8).hex_to_int()%100>=22 or float(base.temp)<2 or float(base.moisture)<0.2:return {}
		var options:Array=["peppermint_leaf","sage_leaf"] if task=="herbs" else ["carrot","potato","turnip","barley"]
		resource=options[roll.substr(8,8).hex_to_int()%options.size()]
		interval=30;cap=2
	if not production.catalog.has_resource(resource):return {}
	return {"id":id,"kind":"area_forage","resource_id":resource,"lat":pt[0],"lon":pt[1],"capacity":cap,"rate":cap,"interval":interval,"plant_id":"","evidence":"Wilderness crew search"}

func _definition(id:String,locations:Dictionary)->Dictionary:
	if id.contains(":SEED:"):return _area_source(id)
	if id.begins_with("SEED:"):
		var seed_site:=WildSeedSites.definition(world,id)
		return seed_site if not seed_site.is_empty() and production.catalog.has_resource(seed_site.resource_id) else {}
	if id.begins_with("LITTER:"):
		var separator:=id.rfind(":")
		if separator<=7:return {}
		return _branch_definition(id.substr(7,separator-7),id.substr(separator+1),locations)
	var s:=id.split(":")
	if s.size()!=5 or s[0]!="SITE" or s[1]!=str(world.world_seed) or not s[2].is_valid_int() or not s[3].is_valid_int():return {}
	var d:=_site_definition(int(s[2]),int(s[3]))
	if d.get("id","")!=id:return {}
	return d

func _pool_id(id:String)->String:
	# UI option identities are not independent stock sites. A legacy fiber
	# source is the only authoritative pool for every aboveground reed choice.
	if id.begins_with("LITTER:"):
		var k:=id.rfind(":")
		if k>7 and id.substr(k+1) in REED_CHOICES:return id.substr(0,k+1)+"common_reed_fiber"
	return id

func _new_allowed(d:Dictionary)->bool:
	if d.kind not in ["litter","reed_fiber","plant_cutting"]:return true
	var plant:Dictionary=ecology.plants.view(d.plant_id) if ecology.plants!=null else {}
	return not plant.is_empty() and plant.stage=="mature"

## Exact selected area cell, not an adjacent, duplicate or invented source.
## The planar area grid and historical loose-source grid have different origins:
## resolve the at-most-nine nearby centers, then verify actual membership.
func exact_area_source(resource:String,lat:float,lon:float)->Dictionary:
	if resource not in [SpringSeep.RESOURCE,HaliteCoast.RESOURCE]+MineralOutcrop.ALL_RESOURCES+CoastalDebris.RESOURCES or not production.catalog.has_resource(resource) or not WildSeedSites.enabled(world) or not world.valid_location(lat,lon):return {}
	var point:Array=world.global_meters(lat,lon)
	var cell:=Vector2i(floori(float(point[0])/CELL_M),floori(float(point[1])/CELL_M))
	var ij:=_site_indices(lat,lon)
	var best:Dictionary={}
	var nearest:=INF
	for z in range(-1,2):
		for x in range(-1,2):
			var row:int=ij[0]+z
			var col:int=ij[1]+x
			var p:=_site_point(row,col)
			if p.is_empty() or not world.valid_location(p[0],p[1]):continue
			var meters:Array=world.global_meters(p[0],p[1])
			if Vector2i(floori(float(meters[0])/CELL_M),floori(float(meters[1])/CELL_M))!=cell:continue
			# Cheap actual terrain candidate rejection before resolving the
			# full original-source precedence chain.
			var base:Dictionary=world.sample_base(p[0],p[1],180)
			var proposed:Dictionary={}
			if resource==SpringSeep.RESOURCE:proposed=SpringSeep.candidate(world,row,col,p[0],p[1],base)
			elif resource==HaliteCoast.RESOURCE:proposed=HaliteCoast.candidate(world,row,col,p[0],p[1],base)
			elif resource in CoastalDebris.RESOURCES:proposed=CoastalDebris.candidate(world,row,col,p[0],p[1],base)
			elif resource in MineralOutcrop.NativeRock.RESOURCES:proposed=MineralOutcrop.NativeRock.candidate(world,row,col,p[0],p[1],base)
			elif resource in MineralOutcrop.Ore.RESOURCES:proposed=MineralOutcrop.Ore.candidate(world,row,col,p[0],p[1],base,earlier_ore_witness)
			else:proposed=MineralOutcrop.candidate(world,row,col,p[0],p[1],base,has_nearby_limestone,has_nearby_granite)
			if not proposed.is_empty() and proposed.resource_id!=resource:continue
			if proposed.is_empty():continue
			var actual:=_site_definition(row,col)
			if actual!=proposed:continue
			var distance:float=world.distance_m(lat,lon,float(actual.lat),float(actual.lon))
			if is_finite(distance) and (distance<nearest or (distance==nearest and str(actual.id)<str(best.get("id","")))):best=actual;nearest=distance
	return best

func discover(lat:float,lon:float,era:String,permitted:bool=false)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if not permitted or not _boundary() or not _pos_ok(lat,lon):return out
	var candidates:Dictionary={}
	for z in range(-2,3):
		for x in range(-2,3):
			var pt:Array=world.geodesic(lat,lon,x*CELL_M,z*CELL_M)
			var ij:=_site_indices(pt[0],pt[1]);var d:=_site_definition(ij[0],ij[1])
			if not d.is_empty():candidates[d.id]=true
	# Bounded patch-spatial lookup, not global scan of all plants.
	var tile:Vector2i=ecology.tile(lat,lon)
	for z in range(-1,2):
		for x in range(-1,2):
			var patch:Dictionary=ecology.patches.get(ecology.key(tile+Vector2i(x,z)),{})
			for id in patch.get("plant_ids",[]):
				var loc:Dictionary=ecology.plant_locations.get(id,{})
				for material in _plant_litter_resources(str(loc.get("asset",""))):
					var d:=_branch_definition(id,material,ecology.plant_locations)
					if not d.is_empty():candidates[d.id]=true
	var ids:=candidates.keys();ids.sort()
	for id in ids:
		var q:=quote(id,lat,lon,era,true)
		if q.ready:out.append(q)
	out.sort_custom(func(a,b):return a.distance_m<b.distance_m if a.distance_m!=b.distance_m else a.id<b.id)
	return out

func quote(id:String,lat:float,lon:float,era:String,permitted:bool=false,crew:bool=false)->Dictionary:
	if not permitted or not _boundary() or not _pos_ok(lat,lon):return {"ready":false,"reason":"Explicit access and completed ecology day required"}
	var pool_id:=_pool_id(id)
	var d:Dictionary=sites[pool_id].definition if id==pool_id and sites.has(pool_id) else _definition(id,ecology.plant_locations)
	if d.is_empty():
		return {"ready":false,"reason":"No crop seeds found in this wilderness search cell" if id.begins_with("SEED:") else "No verified loose source at this identity"}
	if d.kind=="area_forage":
		if not crew or not WildSeedSites.accessible(world,d.lat,d.lon,clock) or (_wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(d.lat,d.lon,0.0)).is_empty()):return {"ready":false,"reason":"Requires a crew on open ground"}
	if d.kind=="wild_seed":
		# Explicit search of the caller's current cell, not automatic map
		# discovery or an arbitrary ID guessed up to gathering range away.
		if id!=wild_seed_search_id(lat,lon):return {"ready":false,"reason":"Search for seeds in your current wilderness cell"}
		if _wild_seed_occupation_guard.is_valid() and (not str(_wild_seed_occupation_guard.call(lat,lon,0.0)).is_empty() or not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty()):return {"ready":false,"reason":"This search cell is occupied by construction"}
		if not WildSeedSites.accessible(world,lat,lon,clock) or not WildSeedSites.accessible(world,float(d.lat),float(d.lon),clock):return {"ready":false,"reason":"Wilderness seed search requires dry accessible ground without deep snow or storm"}
	if d.resource_id==VolcanicMargin.RESOURCE and d.evidence.contains(VolcanicMargin.POLICY) and _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():
		return {"ready":false,"reason":"Volcanic surface fragment is covered by construction"}
	if d.resource_id==GraniteMargin.RESOURCE and d.evidence.contains(GraniteMargin.POLICY):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Granite surface fragment is covered by construction"}
		if not WildSeedSites.accessible(world,lat,lon,clock) or not WildSeedSites.accessible(world,float(d.lat),float(d.lon),clock):return {"ready":false,"reason":"Granite fragments require accessible dry ground without deep snow or storm"}
	if d.resource_id==LimestoneMargin.RESOURCE and d.evidence.contains(LimestoneMargin.POLICY):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Limestone surface fragment is covered by construction"}
		if not WildSeedSites.accessible(world,lat,lon,clock) or not WildSeedSites.accessible(world,float(d.lat),float(d.lon),clock):return {"ready":false,"reason":"Limestone fragments require accessible dry ground without deep snow or storm"}
	if d.resource_id==PumiceMargin.RESOURCE and d.evidence.contains(PumiceMargin.POLICY):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Pumice surface fragment is covered by construction"}
		if not WildSeedSites.accessible(world,lat,lon,clock) or not WildSeedSites.accessible(world,float(d.lat),float(d.lon),clock):return {"ready":false,"reason":"Pumice fragments require accessible dry ground without deep snow or storm"}
	if d.resource_id==FireclayMargin.RESOURCE and d.evidence.contains(FireclayMargin.POLICY):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Fireclay surface fragment is covered by construction"}
		if not WildSeedSites.accessible(world,lat,lon,clock) or not WildSeedSites.accessible(world,float(d.lat),float(d.lon),clock):return {"ready":false,"reason":"Fireclay fragments require accessible dry ground without deep snow or storm"}
	if d.resource_id==BallClayMargin.RESOURCE and d.evidence.contains(BallClayMargin.POLICY):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Ball clay surface fragment is covered by construction"}
		if not WildSeedSites.accessible(world,lat,lon,clock) or not WildSeedSites.accessible(world,float(d.lat),float(d.lon),clock):return {"ready":false,"reason":"Ball clay fragments require accessible dry ground without deep snow or storm"}
	if CoastalDebris.is_debris(d):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Coastal debris is covered by construction"}
		if not CoastalDebris.route_accessible(world,lat,lon,d,clock):return {"ready":false,"reason":"Coastal debris requires safe dry local access"}
	if HaliteCoast.is_crust(d):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Salt crust is covered by construction"}
		if not HaliteCoast.route_accessible(world,lat,lon,d,clock):return {"ready":false,"reason":"Salt crust requires safe dry unfrozen access"}
	if SilicaNodule.is_nodule(d):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Silica nodule is covered by construction"}
		if not SilicaNodule.route_accessible(world,lat,lon,d,clock):return {"ready":false,"reason":"Silica nodules require safe dry local access"}
	if MineralOutcrop.is_outcrop(d):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Mineral outcrop is covered by construction"}
		if not MineralOutcrop.route_accessible(world,lat,lon,d,clock):return {"ready":false,"reason":"Mineral outcrop requires safe dry local access"}
	if SpringSeep.is_spring(d):
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Spring seep is covered by construction"}
		if not SpringSeep.route_accessible(world,lat,lon,d,clock):return {"ready":false,"reason":"Spring seep requires an open, unfrozen source and safe dry access"}
	if not sites.has(pool_id) and not _new_allowed(d):return {"ready":false,"reason":"No mature named tree for initial detached litter"}
	var dist:float=world.distance_m(lat,lon,float(d.lat),float(d.lon))
	if not is_finite(dist) or dist>REACH_M:return {"ready":false,"reason":"Loose material outside gathering reach"}
	var meta:Dictionary=production.resource(d.resource_id)
	# Raw wild propagules exist in nature independently of technological
	# knowledge; crop cultivation and processing remain separately gated.
	if not production.catalog.era_allows(era,era) or (d.kind not in ["wild_seed","area_forage"] and not production.catalog.era_allows(era,meta.get("era",""))):return {"ready":false,"reason":"Resource era not yet available"}
	if Botanical.is_clipping(d):
		if ecology.plants==null or not Botanical.healthy(ecology.plants.view(d.plant_id)):return {"ready":false,"reason":"Raw clipping requires actual healthy mature active-growth plant"}
		if _wild_seed_occupation_guard.is_valid() and not str(_wild_seed_occupation_guard.call(float(d.lat),float(d.lon),0.0)).is_empty():return {"ready":false,"reason":"Raw clipping source is covered by construction"}
		var actual:Dictionary=world.sample(float(d.lat),float(d.lon),180+clock)
		if actual.get("water")!="none" or bool(actual.get("climate",{}).get("storm",true)):return {"ready":false,"reason":"Raw clipping requires safe dry access without storm"}
	if d.kind in ["reed_fiber","plant_cutting"] and (ecology.plants==null or ecology.plants.view(d.plant_id).get("stage","")!="mature"):return {"ready":false,"reason":"Reed fiber requires mature living plant" if d.kind=="reed_fiber" else "Bamboo culm requires a mature living clump"}
	var count:int=int(sites[pool_id].remaining) if sites.has(pool_id) else int(d.capacity)
	# A water site can retain recorded stock during a season but cannot be
	# accessed when its actual local water disappears or freezes.
	if d.kind=="water" and not _water_open(d,clock):return {"ready":false,"reason":"Freshwater unavailable at current local conditions"}
	var room:int=production.MAX_STOCK-production.available(d.resource_id)
	if count<=0:return {"ready":false,"reason":"This wilderness seed cache has already been collected" if d.kind=="wild_seed" else "Source exhausted or destination full"}
	if room<=0 or (d.kind=="wild_seed" and room<count):return {"ready":false,"reason":"Insufficient destination storage" if d.kind=="wild_seed" else "Source exhausted or destination full"}
	var available:=mini(count,room)
	if d.kind in ["surface_geology","coastal_debris"]:
		var row:Dictionary=sites.get(pool_id,{})
		var taken:int=int(row.get("daily_taken",0)) if int(row.get("last_day",-1))==clock else 0
		available=mini(available,CALDERA_DAILY_LIMIT-taken)
		if available<=0:return {"ready":false,"reason":"Today's site collection limit reached; wait for next game day"}
	var q:=d.duplicate(true);q.ready=true;q.reason="";q.available=available;q.stock=count;q.resource_name=meta.name;q.distance_m=dist;q.pool_id=pool_id
	return q

func _water_open(d:Dictionary,day:int)->bool:
	if SpringSeep.is_spring(d):return SpringSeep.water_open(world,d,day)
	var s:Dictionary=world.sample(float(d.lat),float(d.lon),180+day)
	var target:="river" if d.resource_id=="river_freshwater" else "freshwater lake"
	return s.water==target and s.get("salinity","")=="fresh" and float(s.get("water_depth_m",INF))<=3.0 and not bool(s.get("climate",{}).get("freeze",false))

func _receipt_id(id:String)->String:return "loose:"+str(world.world_seed)+":"+id
func _fail(reason:String)->Dictionary:return {"ok":false,"error":reason,"units":0}

func gather(cmd:Dictionary,lat:float,lon:float,era:String,permitted:bool=false,crew:bool=false)->Dictionary:
	if not permitted:return _fail("Gathering access required")
	if cmd.get("api")!=API_VERSION or cmd.get("action")!="gather_loose" or not cmd.get("request_id") is String or not _request_ok(cmd.request_id) or not cmd.get("source_id") is String or not _whole(cmd.get("quantity"),1,1000000):return _fail("Invalid loose-gather command")
	var request_id:String=cmd.request_id;var id:String=cmd.source_id;var qty:=int(cmd.quantity)
	var worker:Variant=cmd.get("worker_id","")
	if cmd.has("worker_id") and (not crew or clock<=0 or not worker is String or not _request_ok(worker) or qty>EXACT_SOURCE_WORKER_MAX):return _fail("Invalid named exact-source shift")
	if receipts.has(request_id):
		var prior:Dictionary=receipts[request_id]
		if prior.source_id!=id or prior.units!=qty or prior.get("worker_id","")!=worker:return _fail("Conflicting replay request")
		var replay:=prior.duplicate(true);replay.ok=true;replay.replayed=true;return replay
	if receipts.size()>=MAX_RECEIPTS:return _fail("Receipt cap reached")
	var q:=quote(id,lat,lon,era,true,crew)
	if not q.ready:return _fail(q.reason)
	if cmd.has("worker_id"):
		if not SpringSeep.is_spring(q) and not HaliteCoast.is_crust(q) and not MineralOutcrop.is_outcrop(q) and not CoastalDebris.is_debris(q):return _fail("Named exact-source shift requires a verified exact source")
		if _named_source_day==clock and _named_source_workers.has(worker):return _fail("This named worker has already collected a source today")
	if qty>q.available:return _fail("Insufficient finite source or destination capacity")
	if q.kind=="wild_seed" and qty!=q.stock:return _fail("A wilderness seed cache must be collected once as a whole")
	var receipt_id:=_receipt_id(request_id)
	if not production.can_credit_external(q.resource_id,qty,receipt_id):return _fail("Duplicate or unavailable destination receipt")
	var pool_id:String=q.pool_id
	var created:=not sites.has(pool_id)
	if created:
		if sites.size()>=MAX_SITES:return _fail("Source registry cap reached")
		var d:=_definition(pool_id,ecology.plant_locations)
		sites[pool_id]={"definition":d,"initial":int(d.capacity),"remaining":int(d.capacity),"regenerated":0,"consumed":0,"registered_day":clock,"last_day":clock}
		if d.interval>0:renewable_ids.insert(renewable_ids.bsearch(pool_id),pool_id)
	var row:Dictionary=sites[pool_id]
	row.remaining=int(row.remaining)-qty;row.consumed=int(row.consumed)+qty
	if not production.credit_external(q.resource_id,qty,receipt_id):
		if created:sites.erase(pool_id);renewable_ids.erase(pool_id)
		else:row.remaining=int(row.remaining)+qty;row.consumed=int(row.consumed)-qty
		return _fail("Destination declined; source unchanged")
	if q.kind in ["surface_geology","coastal_debris"]:
		# Commit the daily counter only after the destination accepted stock.
		row.daily_taken=(int(row.get("daily_taken",0)) if int(row.last_day)==clock else 0)+qty
		row.last_day=clock
	var rec:Dictionary={"request_id":request_id,"receipt_id":receipt_id,"source_id":id,"pool_id":pool_id,"resource_id":q.resource_id,"units":qty,"day":clock,"production_hour":int(production.clock)}
	if cmd.has("worker_id"):
		if _named_source_day!=clock:_named_source_day=clock;_named_source_workers.clear()
		_named_source_workers[worker]=true;rec["worker_id"]=worker
	receipts[request_id]=rec
	var result:=rec.duplicate(true);result.ok=true;result.replayed=false
	return result

func _step(id:String,day:int)->void:
	var row:Dictionary=sites[id];var d:Dictionary=row.definition
	row.last_day=day
	if day<=int(row.registered_day) or posmod(day-int(row.registered_day),int(d.interval))!=0:return
	if row.remaining>=d.capacity:return
	if d.kind=="water":
		if not _water_open(d,day):return
		var s:Dictionary=world.sample(float(d.lat),float(d.lon),180+day)
		if bool(s.get("climate",{}).get("drought",false)):return
	elif d.kind in ["litter","reed_fiber","plant_cutting"]:
		var plant:Dictionary=ecology.plants.view(d.plant_id) if ecology.plants!=null else {}
		if plant.is_empty() or plant.stage!="mature":return
		if Botanical.is_clipping(d) and not Botanical.healthy(plant):return
		if d.kind=="plant_cutting" and (int(plant.get("stress",1))!=0 or not bool(plant.get("habitat",{}).get("growth_active",false))):return
	elif d.kind!="area_forage":return
	var amount:=mini(int(d.rate),int(d.capacity)-int(row.remaining))
	row.remaining=int(row.remaining)+amount;row.regenerated=int(row.regenerated)+amount

func advance_budget(target_day:int,budget:int)->Dictionary:
	# Caller advances after ecology has completed each authoritative day, so leaf
	# regeneration observes the tree's actual state on that day, not future.
	var today:int=int(ecology.tick)/int(ecology.DAY_TICKS)
	if valid and renewable_ids.is_empty() and not pending and target_day>=clock and target_day<=today and budget>0:
		clock=target_day;return {"day":clock,"work":0,"complete":true}
	if not valid or target_day<clock or target_day>today or target_day>clock+1 or budget<=0 or not ecology.pending.is_empty() or ecology.fast_day!=0 or (ecology.plants!=null and ecology.plants.pending):
		return {"day":clock,"work":0,"complete":target_day==clock and not pending}
	var work:=0;var cap:=mini(budget,MAX_WORK)
	while work<cap and clock<target_day:
		if not pending:pending=true;cursor=0
		if cursor<renewable_ids.size():
			_step(renewable_ids[cursor],clock+1);cursor+=1;work+=1
		else:clock+=1;pending=false;cursor=0;work+=1
	if pending and cursor==renewable_ids.size():clock+=1;pending=false;cursor=0
	return {"day":clock,"work":work,"complete":clock==target_day and not pending}

func snapshot()->Dictionary:
	var version:=SCHEMA
	for id in sites:
		if Botanical.is_clipping(sites[id].definition):version=BOTANICAL_SCHEMA;break
		if str(id).begins_with("SEED:"):version=WILD_SEED_SCHEMA
	return {"schema":version,"api":API_VERSION,"world_seed":str(world.world_seed) if world!=null else "","clock":clock,"pending":pending,"cursor":cursor,"sites":sites.duplicate(true),"receipts":receipts.duplicate(true)}

## Upper-bound chronological availability, without pretending to know every
## prior weather/plant condition. Earliest possible refill on each scheduled
## day maximizes remaining stock; clipped capacity cannot accumulate while
## full. Every actual historical state is therefore <= this bound. Grouping
## accepted receipts by day avoids relying on dictionary or request-ID order.
func _possible_renewable_history(row:Dictionary,day_consumed:Dictionary)->bool:
	var capacity:int=int(row.definition.capacity)
	var interval:int=int(row.definition.interval)
	var rate:int=int(row.definition.rate)
	var registered:int=int(row.registered_day)
	var remaining:=capacity
	var prev_intervals:=0
	# A source can gain at most capacity units between real receipt days;
	# cap interval counts before multiplication even for extreme timestamps.
	var days:Array=day_consumed.keys();days.sort()
	for day in days:
		var intervals:int=(int(day)-registered)/interval
		remaining=mini(capacity,remaining+mini(capacity,intervals-prev_intervals)*rate)
		if int(day_consumed[day])>remaining:return false
		remaining-=int(day_consumed[day]);prev_intervals=intervals
	var final_intervals:int=(int(row.last_day)-registered)/interval
	if final_intervals<prev_intervals:return false
	remaining=mini(capacity,remaining+mini(capacity,final_intervals-prev_intervals)*rate)
	return int(row.remaining)<=remaining

func validate_snapshot(s:Dictionary,stock_save:Dictionary,life_save:Dictionary)->bool:
	if not valid or (s.get("schema")!=SCHEMA and s.get("schema")!=BAMBOO_SCHEMA and s.get("schema")!=REED_POOL_SCHEMA and s.get("schema")!=LEGACY_SCHEMA and s.get("schema")!=WILD_SEED_SCHEMA and s.get("schema")!=BOTANICAL_SCHEMA) or s.get("api")!=API_VERSION or s.get("world_seed")!=str(world.world_seed) or not s.get("sites") is Dictionary or not s.get("receipts") is Dictionary or not stock_save.get("external") is Dictionary or not life_save.get("plant_locations") is Dictionary:return false
	var life_day:int=int(life_save.get("tick",-1))/int(ecology.DAY_TICKS)
	if not _whole(s.get("clock"),0,life_day) or typeof(s.get("pending"))!=TYPE_BOOL or s.sites.size()>MAX_SITES or s.receipts.size()>MAX_RECEIPTS:return false
	var renewable:Array[String]=[];var totals:Dictionary={};var seen:Dictionary={};var consumed_by_day:Dictionary={};var has_clipping:=false;var named_workers:Dictionary={}
	for id in s.sites:
		if not id is String or _pool_id(id)!=id:return false
		var row=s.sites[id];var expected:=_definition(id,life_save.plant_locations)
		if not row is Dictionary or expected.is_empty() or not row.get("definition") is Dictionary:return false
		if Botanical.is_clipping(expected):
			if s.schema!=BOTANICAL_SCHEMA:return false
			has_clipping=true
		if expected.kind=="plant_cutting" and int(s.schema) not in [BAMBOO_SCHEMA,SCHEMA,WILD_SEED_SCHEMA,BOTANICAL_SCHEMA]:return false
		if expected.kind in ["surface_geology","coastal_debris"] and int(s.schema) not in [SCHEMA,WILD_SEED_SCHEMA,BOTANICAL_SCHEMA]:return false
		if expected.kind=="wild_seed" and int(s.schema) not in [WILD_SEED_SCHEMA,BOTANICAL_SCHEMA]:return false
		var defn:Dictionary=row.definition
		for key in ["id","kind","resource_id","plant_id","evidence"]:
			if defn.get(key)!=expected[key]:return false
		for key in ["capacity","interval","rate"]:
			if not _whole(defn.get(key),int(expected[key]),int(expected[key])):return false
		for key in ["lat","lon"]:
			if typeof(defn.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(defn[key])) or absf(float(defn[key])-float(expected[key]))>0.000000000001:return false
		if not _whole(row.get("initial"),int(expected.capacity),int(expected.capacity)) or not _whole(row.get("remaining"),0,int(expected.capacity)) or not _whole(row.get("regenerated"),0,1000000000) or not _whole(row.get("consumed"),0,1000000000) or not _whole(row.get("registered_day"),0,int(s.clock)) or not _whole(row.get("last_day"),int(row.registered_day),int(s.clock)+(1 if s.pending else 0)):return false
		if int(row.initial)+int(row.regenerated)-int(row.consumed)!=int(row.remaining):return false
		if expected.kind in ["surface_geology","coastal_debris"]:
			if not _whole(row.get("daily_taken"),1,CALDERA_DAILY_LIMIT) or int(row.last_day)>int(s.clock):return false
		elif row.has("daily_taken"):return false
		if expected.kind=="wild_seed" and (int(row.consumed)!=int(expected.capacity) or int(row.remaining)!=0 or int(row.last_day)!=int(row.registered_day)):return false
		if expected.interval>0:renewable.append(id)
		elif row.regenerated!=0:return false
		if expected.interval>0 and int(row.regenerated)>int(expected.rate)*floori(float(int(row.last_day)-int(row.registered_day))/int(expected.interval)):return false
	if (s.schema==BOTANICAL_SCHEMA)!=has_clipping:return false
	for id in s.receipts:
		var r=s.receipts[id]
		if not id is String or not _request_ok(id) or not r is Dictionary or r.get("request_id")!=id or r.get("receipt_id")!=_receipt_id(id) or not r.get("source_id") is String:return false
		var pool_id:=_pool_id(r.source_id)
		if not s.sites.has(pool_id) or (s.schema==LEGACY_SCHEMA and (pool_id!=r.source_id or r.has("pool_id"))) or ((s.schema==SCHEMA or s.schema==BAMBOO_SCHEMA or s.schema==REED_POOL_SCHEMA or s.schema==WILD_SEED_SCHEMA or s.schema==BOTANICAL_SCHEMA) and r.get("pool_id")!=pool_id):return false
		var d:Dictionary=s.sites[pool_id].definition
		var requested:Dictionary=d if r.source_id==pool_id else _definition(r.source_id,life_save.plant_locations)
		if requested.is_empty() or r.get("resource_id")!=requested.get("resource_id") or not _whole(r.get("units"),1,int(d.capacity)) or not _whole(r.get("day"),int(s.sites[pool_id].registered_day),int(s.clock)) or not _whole(r.get("production_hour"),0,int(stock_save.get("clock",-1))):return false
		if d.kind=="wild_seed" and (int(r.units)!=int(d.capacity) or int(r.day)!=int(s.sites[pool_id].registered_day) or not WildSeedSites.accessible(world,float(d.lat),float(d.lon),int(r.day))):return false
		if d.resource_id==GraniteMargin.RESOURCE and d.evidence.contains(GraniteMargin.POLICY) and not WildSeedSites.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if d.resource_id==LimestoneMargin.RESOURCE and d.evidence.contains(LimestoneMargin.POLICY) and not WildSeedSites.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if d.resource_id==PumiceMargin.RESOURCE and d.evidence.contains(PumiceMargin.POLICY) and not WildSeedSites.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if d.resource_id==FireclayMargin.RESOURCE and d.evidence.contains(FireclayMargin.POLICY) and not WildSeedSites.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if d.resource_id==BallClayMargin.RESOURCE and d.evidence.contains(BallClayMargin.POLICY) and not WildSeedSites.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if SpringSeep.is_spring(d) and not SpringSeep.water_open(world,d,int(r.day)):return false
		if HaliteCoast.is_crust(d) and not HaliteCoast.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if SilicaNodule.is_nodule(d) and not SilicaNodule.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if MineralOutcrop.is_outcrop(d) and not MineralOutcrop.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if CoastalDebris.is_debris(d) and not CoastalDebris.accessible(world,float(d.lat),float(d.lon),int(r.day)):return false
		if r.has("worker_id"):
			if not r.worker_id is String or not _request_ok(r.worker_id) or int(r.units)>EXACT_SOURCE_WORKER_MAX or not (SpringSeep.is_spring(d) or HaliteCoast.is_crust(d) or MineralOutcrop.is_outcrop(d) or CoastalDebris.is_debris(d)):return false
			var worker_day:="%d:%s"%[int(r.day),r.worker_id]
			if named_workers.has(worker_day):return false
			named_workers[worker_day]=true
		if not stock_save.external.has(r.receipt_id) or seen.has(r.receipt_id):return false
		var ext:Dictionary=stock_save.external[r.receipt_id]
		if ext.get("resource")!=r.resource_id or ext.get("quantity")!=r.units or ext.get("hour")!=r.production_hour:return false
		seen[r.receipt_id]=true;totals[pool_id]=int(totals.get(pool_id,0))+int(r.units)
		if int(d.interval)>0 or d.kind in ["surface_geology","coastal_debris"]:
			if not consumed_by_day.has(pool_id):consumed_by_day[pool_id]={}
			var by_day:Dictionary=consumed_by_day[pool_id]
			var day:=int(r.day)
			by_day[day]=int(by_day.get(day,0))+int(r.units)
	for id in s.sites:
		if int(totals.get(id,0))!=int(s.sites[id].consumed):return false
		if int(s.sites[id].definition.interval)>0 and not _possible_renewable_history(s.sites[id],consumed_by_day.get(id,{})):return false
		if s.sites[id].definition.kind in ["surface_geology","coastal_debris"]:
			var row:Dictionary=s.sites[id];var by_day:Dictionary=consumed_by_day.get(id,{})
			if by_day.is_empty():return false
			var days:Array=by_day.keys();days.sort()
			if int(days.front())!=int(row.registered_day) or int(days.back())!=int(row.last_day) or int(by_day[days.back()])!=int(row.daily_taken):return false
			for day in days:
				if int(by_day[day])>CALDERA_DAILY_LIMIT:return false
	for key in stock_save.external:
		if str(key).begins_with("loose:") and not seen.has(key):return false
	renewable.sort()
	if not _whole(s.get("cursor"),0,renewable.size()):return false
	if s.pending:
		if int(s.cursor)>=renewable.size() or int(s.clock)>=life_day:return false
		for i in range(renewable.size()):
			if int(s.sites[renewable[i]].last_day)!=int(s.clock)+(1 if i<int(s.cursor) else 0):return false
	elif s.cursor!=0:return false
	else:
		for id in renewable:
			if int(s.sites[id].last_day)!=int(s.clock):return false
	return true

func restore(s:Dictionary)->bool:
	if not validate_snapshot(s,production.validation_external_snapshot("loose:"),ecology.source_validation_snapshot(false)):return false
	sites=s.sites.duplicate(true);receipts=s.receipts.duplicate(true);renewable_ids.clear()
	for id in sites:
		sites[id].definition=_definition(id,ecology.plant_locations)
		for k in ["initial","remaining","regenerated","consumed","registered_day","last_day"]:sites[id][k]=int(sites[id][k])
		if sites[id].definition.kind in ["surface_geology","coastal_debris"]:sites[id].daily_taken=int(sites[id].daily_taken)
		if sites[id].definition.interval>0:renewable_ids.append(id)
	for id in receipts:
		receipts[id].pool_id=_pool_id(receipts[id].source_id)
		for k in ["units","day","production_hour"]:receipts[id][k]=int(receipts[id][k])
	renewable_ids.sort();clock=int(s.clock);pending=bool(s.pending);cursor=int(s.cursor)
	_named_source_day=clock;_named_source_workers.clear()
	for r in receipts.values():
		if int(r.day)==clock and r.has("worker_id"):_named_source_workers[r.worker_id]=true
	return true
