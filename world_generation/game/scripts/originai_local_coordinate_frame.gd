class_name OriginFallNativeCoordinateFrame
extends RefCounted
## Immutable bounded geometry adapter, not simulation or terrain authority.
## Native x grows east, native y grows south relative to an explicit fixed anchor.
## A frame never expands or rebases when the camera moves. It is not a global
## bijection from the native planar address space to the spherical planet.
const Planet=preload("res://planet_world.gd")
const SCHEMA:=1
const CELL_METRES:=100
const NATIVE_LIMIT:=20000000
const MAX_RADIUS_CELLS:=1280 # up to 128 km, not a planet-wide projection
const PICORAD:=1000000000000.0
const MAX_LAT_PRAD:=1570796326794
const MAX_LON_PRAD:=3141592653589
const CENTRE_TOLERANCE_M:=0.1
const MAX_PAGE:=100
const FIELDS:=["schema","native_world_key","native_seed_u64","planet_seed","atlas_sha256","environment_sha256","generator_revision","environment_revision","flora_revision","flora_contract","origin_x","origin_y","latitude_prad","longitude_prad","radius_cells"]
var _descriptor:Dictionary={}
var _fingerprint:=""
var _planet_math:=Planet.new()

static func _integer(v:Variant,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and v>=lo and v<=hi

static func _u64(s:Variant)->bool:
	if not s is String or s.is_empty() or s.length()>20 or (s.length()>1 and s.begins_with("0")):return false
	for c in s:
		if c not in "0123456789":return false
	return s.length()<20 or s<="18446744073709551615"

static func _token(s:Variant)->bool:
	return s is String and not s.is_empty() and s.to_utf8_buffer().size()<=160 and not s.contains("\n") and not s.contains("\r") and not s.to_utf8_buffer().has(0)

static func _hash(s:Variant)->bool:
	if not s is String or s.length()!=64:return false
	for c in s:
		if c not in "0123456789abcdef":return false
	return true

static func _cell_valid(x:Variant,y:Variant)->bool:
	return _integer(x,-NATIVE_LIMIT,NATIVE_LIMIT-1) and _integer(y,-NATIVE_LIMIT,NATIVE_LIMIT-1)

static func _planet_identity(planet:Variant)->Dictionary:
	# A real loaded/generated OriginFall atlas, never metadata supplied by a caller.
	# Hash only at bind/create, never per rendered actor.
	if not planet is Planet or planet.atlas.size()!=Planet.WIDTH*Planet.HEIGHT*Planet.RECORD or planet.environment_revision<=0:return {}
	var atlas_hash:String=planet.atlas_hash()
	var environment_hash:String=planet.environment_hash()
	if not _hash(atlas_hash) or not _hash(environment_hash) or planet.environment.provinces.size()!=Planet.WIDTH*Planet.HEIGHT:return {}
	return {"planet_seed":str(planet.world_seed),"atlas_sha256":atlas_hash,"environment_sha256":environment_hash,"generator_revision":planet.generator_revision,"environment_revision":planet.environment_revision,"flora_revision":planet.flora_revision(),"flora_contract":Planet.flora_contract(planet.flora_revision())}

static func describe(planet:Variant,native_key:String,native_seed_u64:String,origin:Vector2i,latitude:float,longitude:float,radius_cells:int=MAX_RADIUS_CELLS)->Dictionary:
	if not is_finite(latitude) or not is_finite(longitude) or absf(latitude)>=PI/2.0-0.00000001 or longitude< -PI or longitude>=PI:return {}
	if not _token(native_key) or not _u64(native_seed_u64) or not _cell_valid(origin.x,origin.y) or not _integer(radius_cells,1,MAX_RADIUS_CELLS):return {}
	var ident:=_planet_identity(planet)
	if ident.is_empty():return {}
	ident.merge({"schema":SCHEMA,"native_world_key":native_key,"native_seed_u64":native_seed_u64,"origin_x":origin.x,"origin_y":origin.y,"latitude_prad":roundi(latitude*PICORAD),"longitude_prad":clampi(roundi(longitude*PICORAD),-MAX_LON_PRAD,MAX_LON_PRAD),"radius_cells":radius_cells})
	return ident

func bind(planet:Variant,descriptor:Variant,expected_native_key:String,expected_native_seed_u64:String)->bool:
	_descriptor={};_fingerprint=""
	if not descriptor is Dictionary or descriptor.size()!=FIELDS.size():return false
	for k in FIELDS:
		if not descriptor.has(k):return false
	if not _integer(descriptor.schema,SCHEMA,SCHEMA) or not _token(expected_native_key) or not _u64(expected_native_seed_u64) or not _token(descriptor.native_world_key) or not _u64(descriptor.native_seed_u64) or descriptor.native_world_key!=expected_native_key or descriptor.native_seed_u64!=expected_native_seed_u64:return false
	if not _cell_valid(descriptor.origin_x,descriptor.origin_y) or not _integer(descriptor.radius_cells,1,MAX_RADIUS_CELLS) or not _integer(descriptor.latitude_prad,-MAX_LAT_PRAD,MAX_LAT_PRAD) or not _integer(descriptor.longitude_prad,-MAX_LON_PRAD,MAX_LON_PRAD):return false
	if absf(float(descriptor.latitude_prad)/PICORAD)>=PI/2.0-0.00000001:return false
	# Revalidate current actual geography only on explicit bind (including restore).
	var ident:=_planet_identity(planet)
	if ident.is_empty():return false
	var canonical:Dictionary={}
	var positional_ints:=["schema","generator_revision","environment_revision","flora_revision","origin_x","origin_y","latitude_prad","longitude_prad","radius_cells"]
	for k in positional_ints:
		if typeof(descriptor[k]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(descriptor[k])) or float(descriptor[k])!=floorf(float(descriptor[k])):return false
	for k in ident:
		if k not in positional_ints and typeof(descriptor[k])!=typeof(ident[k]):return false
		if descriptor[k]!=ident[k]:return false
	var ordered:Array=[]
	for k in FIELDS:
		canonical[k]=int(descriptor[k]) if k in positional_ints else descriptor[k]
		ordered.append(canonical[k])
	_descriptor=canonical
	_fingerprint=JSON.stringify(ordered).sha256_text()
	_planet_math.anchor_lat=float(_descriptor.latitude_prad)/PICORAD
	_planet_math.anchor_lon=float(_descriptor.longitude_prad)/PICORAD
	return true

func is_bound()->bool:return not _descriptor.is_empty()
func fingerprint()->String:return _fingerprint
func descriptor()->Dictionary:return _descriptor.duplicate(true)

func project(x:Variant,y:Variant)->Dictionary:
	if not is_bound():return {"ok":false,"reason":"unbound frame"}
	if not _cell_valid(x,y):return {"ok":false,"reason":"invalid native cell"}
	var dx:int=int(x)-_descriptor.origin_x
	var dy:int=int(y)-_descriptor.origin_y
	var radius:int=_descriptor.radius_cells
	if dx*dx+dy*dy>radius*radius:return {"ok":false,"reason":"outside local coordinate frame"}
	var geo:=_planet_math.geodesic(_planet_math.anchor_lat,_planet_math.anchor_lon,float(dx*CELL_METRES),-float(dy*CELL_METRES))
	return {"ok":true,"latitude_radians":geo[0],"longitude_radians":geo[1],"native_cell":Vector2i(int(x),int(y)),"frame_sha256":_fingerprint}

func cell_at_center(latitude:float,longitude:float)->Dictionary:
	# This is deliberately only an exact-centre inverse, not arbitrary click
	# picking or permission to move NPCs to the nearest cell.
	if not is_bound() or not is_finite(latitude) or not is_finite(longitude) or absf(latitude)>PI/2.0 or longitude< -PI or longitude>=PI:return {"ok":false,"reason":"invalid geographic point"}
	var local:=_planet_math.local_xy(latitude,longitude)
	var east:float=local[0]
	var south:float=local[1]
	if not is_finite(east) or not is_finite(south) or absf(east)>float(MAX_RADIUS_CELLS*CELL_METRES)+CENTRE_TOLERANCE_M or absf(south)>float(MAX_RADIUS_CELLS*CELL_METRES)+CENTRE_TOLERANCE_M:return {"ok":false,"reason":"outside local coordinate frame"}
	var dx:=roundi(east/CELL_METRES)
	var dy:=roundi(south/CELL_METRES)
	if absf(east-dx*CELL_METRES)>CENTRE_TOLERANCE_M or absf(south-dy*CELL_METRES)>CENTRE_TOLERANCE_M:return {"ok":false,"reason":"not a native cell centre"}
	return project(_descriptor.origin_x+dx,_descriptor.origin_y+dy)

func project_page(decoded:Variant)->Dictionary:
	# Accept the existing read-only CitizenPageAdapter output. Fail a malformed
	# batch atomically; out-of-frame identities are explicitly unbound.
	if not is_bound() or not decoded is Dictionary or typeof(decoded.get("ok"))!=TYPE_BOOL or not decoded.ok or not _token(decoded.get("world_key")) or decoded.world_key!=_descriptor.native_world_key or not _integer(decoded.get("day"),0,4294967295) or not decoded.get("rows") is Array or not decoded.get("unsupported") is Array or decoded.rows.size()+decoded.unsupported.size()>MAX_PAGE:return {"ok":false,"reason":"invalid or mismatched local view"}
	var seen:Dictionary={}
	var rows:Array=[]
	var unsupported:Array=[]
	for source in decoded.unsupported:
		if not source is Dictionary or not _u64(source.get("entity_id")) or source.entity_id=="0" or seen.has(source.entity_id):return {"ok":false,"reason":"invalid unsupported identity"}
		seen[source.entity_id]=true
		unsupported.append(source.duplicate(true))
	for source in decoded.rows:
		if not source is Dictionary or not _u64(source.get("entity_id")) or source.entity_id=="0" or seen.has(source.entity_id) or not source.get("native_cell") is Vector2i:return {"ok":false,"reason":"invalid local view identity"}
		seen[source.entity_id]=true
		var point:=project(source.native_cell.x,source.native_cell.y)
		if not point.ok:
			if point.reason!="outside local coordinate frame":return point
			unsupported.append({"entity_id":source.entity_id,"display_name":source.get("display_name",""),"reason":point.reason})
			continue
		var entry:Dictionary=source.duplicate(true)
		entry["geo_latitude_radians"]=point.latitude_radians
		entry["geo_longitude_radians"]=point.longitude_radians
		rows.append(entry)
	return {"ok":true,"world_key":decoded.world_key,"day":int(decoded.day),"frame_sha256":_fingerprint,"rows":rows,"unsupported":unsupported}
