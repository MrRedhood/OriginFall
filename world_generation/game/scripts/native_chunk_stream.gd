class_name OriginFallNativeChunkStream
extends RefCounted
## Read-only, bounded presentation of actual native chunk terrain classes.
## Native world is authoritative; a flat class tile is not sampled elevation,
## navigable ground, a specific river shoreline, or a resource deposit.
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Surface=preload("res://native_terrain_surface.gdshader")
const DetailTexture=preload("res://game/assets/terrain_detail.png")
const CHUNK_SIDE:=32
const CELL_M:=100
const CHUNK_M:=3200
const CHUNK_LIMIT:=625000
const MAX_NODES:=9
const MAX_STARTUP_QUERIES:=4
const MAX_PUMP_QUERIES:=1
const COLORS:=[Color("#66845a"),Color("#304d38"),Color("#93815c"),Color("#686d78"),Color("#426f8b"),Color("#305d83"),Color("#536b60"),Color("#bc9d69"),Color("#8b9b83")]
const COSTS:=[1,2,2,3,0,0,3,2,1]
const DETAIL_LEVELS:={"low":0,"balanced":1,"high":2}
var nodes:Dictionary={}
var wanted:Array[Vector2i]=[]
var pending:Array[Vector2i]=[]
var last_error:=""
var origin_cell:=Vector2i.ZERO
var queries:=0
var failed_queries:=0
var max_resident:=0
var _root:Node3D
var _session:Session
var _world_key:=""
var _detail:Texture2D
var _mesh:PlaneMesh
var _detail_level:=1
var _relief:RefCounted

func set_relief(relief:RefCounted)->void:
	# Only called at a new verified scene/source boundary, before chunks.
	_relief=relief

func ground_height(x:float,z:float)->float:
	return _relief.height_at(x+float(origin_cell.x)*CELL_M,z+float(origin_cell.y)*CELL_M) if _relief!=null else 0.0

func bind(root:Node3D,session:Session,origin:Vector2i)->void:
	clear()
	_root=root;_session=session;_world_key=session.world_key;origin_cell=origin
	queries=0;failed_queries=0;max_resident=0
	if _mesh==null:
		_mesh=PlaneMesh.new();_mesh.size=Vector2(CHUNK_M,CHUNK_M)
	if _detail==null:
		_detail=DetailTexture
		# The staged Android texture already has actual ETC2+mipmaps. Avoid
		# materializing a second image on the low-memory native path.
		if not OS.has_feature("android") and ProjectSettings.get_setting("application/config/v1_content_tier","legacy")!="v1":
			var image:=DetailTexture.get_image()
			if image!=null and not image.has_mipmaps():
				if not image.is_compressed() or image.decompress()==OK:
					if image.generate_mipmaps()==OK:_detail=ImageTexture.create_from_image(image)

static func valid_chunk(c:Vector2i)->bool:
	return c.x>=-CHUNK_LIMIT and c.x<CHUNK_LIMIT and c.y>=-CHUNK_LIMIT and c.y<CHUNK_LIMIT

func _position(c:Vector2i)->Vector3:
	var offset:=c*CHUNK_SIDE-origin_cell
	return Vector3(float(offset.x)*CELL_M+CHUNK_M*0.5,0.0 if _relief!=null else -0.1,float(offset.y)*CELL_M+CHUNK_M*0.5)

func rebase(origin:Vector2i)->bool:
	# Keep the render anchor exactly chunk aligned, never adjust native positions.
	if origin.x%CHUNK_SIDE!=0 or origin.y%CHUNK_SIDE!=0:return false
	var c:=Vector2i(floori(float(origin.x)/CHUNK_SIDE),floori(float(origin.y)/CHUNK_SIDE))
	if not valid_chunk(c):return false
	origin_cell=origin
	for key in nodes:
		if is_instance_valid(nodes[key]):nodes[key].position=_position(key)
	return true

func _remove(c:Vector2i)->void:
	if not nodes.has(c):return
	var n:Node3D=nodes[c]
	if is_instance_valid(n):
		if n.get_parent()!=null:n.get_parent().remove_child(n)
		n.queue_free()
	nodes.erase(c)

func clear()->void:
	for c in nodes.keys():_remove(c)
	wanted.clear();pending.clear();last_error=""
	_world_key=""

func schedule(focus:Vector3,camera_size:float,aspect:float)->bool:
	if _session==null or _world_key!=_session.world_key or not focus.is_finite() or not is_finite(camera_size) or not is_finite(aspect) or camera_size<=0 or aspect<=0 or absf(focus.x)>CHUNK_M*4.0 or absf(focus.z)>CHUNK_M*4.0:return false
	# 2x2 around the initial view; zoom/ultrawide may require up to 3x3.
	# Retain nearest bounded classes if a pathological aspect asks for more.
	var half_x:=maxf(CHUNK_M*0.5,minf(camera_size,1800.0)*clampf(aspect,0.5,3.0)*0.5+100.0)
	var half_z:=maxf(CHUNK_M*0.5,minf(camera_size,1800.0)*0.75+100.0)
	var anchor:=Vector2i(floori(float(origin_cell.x)/CHUNK_SIDE),floori(float(origin_cell.y)/CHUNK_SIDE))
	var lo:=Vector2i(clampi(anchor.x+floori((focus.x-half_x)/CHUNK_M),-CHUNK_LIMIT,CHUNK_LIMIT-1),clampi(anchor.y+floori((focus.z-half_z)/CHUNK_M),-CHUNK_LIMIT,CHUNK_LIMIT-1))
	var hi:=Vector2i(clampi(anchor.x+floori((focus.x+half_x)/CHUNK_M),-CHUNK_LIMIT,CHUNK_LIMIT-1),clampi(anchor.y+floori((focus.z+half_z)/CHUNK_M),-CHUNK_LIMIT,CHUNK_LIMIT-1))
	if hi.x<lo.x or hi.y<lo.y or hi.x-lo.x>2 or hi.y-lo.y>2:return false
	var candidates:Array[Vector2i]=[]
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):candidates.append(Vector2i(x,y))
	candidates.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=_position(a).distance_squared_to(focus);var db:=_position(b).distance_squared_to(focus)
		return da<db if da!=db else (a.y<b.y if a.y!=b.y else a.x<b.x))
	wanted=candidates.slice(0,MAX_NODES)
	pending.clear()
	for c in wanted:
		if not nodes.has(c):pending.append(c)
	if pending.is_empty():
		for c in nodes.keys():
			if c not in wanted:_remove(c)
	return true

# Uniform count is intentionally bounded: one shared original mipmapped
# texture and one packed vec4. Changing effective quality never queries or
# rebuilds native chunks; exact phase/class stay fixed on every tile.
func set_quality(profile:String)->bool:
	if not DETAIL_LEVELS.has(profile):return false
	var level:=int(DETAIL_LEVELS[profile])
	if level==_detail_level:return true
	_detail_level=level
	for tile in nodes.values():
		if not is_instance_valid(tile):continue
		var m:=tile.material_override as ShaderMaterial
		var phase:Vector4=m.get_shader_parameter("chunk_phase")
		phase.w=float(level+4 if _relief!=null else level)
		m.set_shader_parameter("chunk_phase",phase)
	return true

func _material(terrain:int,c:Vector2i)->ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=Surface
	m.set_shader_parameter("detail_texture",_detail)
	# 720m is divisible by all 240m/24m/8m shader periods (including
	# directional grain scales); integer-derived phase survives rebasing.
	m.set_shader_parameter("chunk_phase",Vector4(posmod(c.x*CHUNK_M+CHUNK_M/2,720),posmod(c.y*CHUNK_M+CHUNK_M/2,720),terrain,_detail_level+4 if _relief!=null else _detail_level))
	return m

func _install(c:Vector2i,receipt:Dictionary)->bool:
	if not receipt.get("ok",false) or not Session.Adapter._integer(receipt.get("x"),-CHUNK_LIMIT,CHUNK_LIMIT-1) or not Session.Adapter._integer(receipt.get("y"),-CHUNK_LIMIT,CHUNK_LIMIT-1) or int(receipt.x)!=c.x or int(receipt.y)!=c.y or not Session.Adapter._integer(receipt.get("terrain"),1,COLORS.size()) or not Session.Adapter._integer(receipt.get("travel_cost"),0,3):
		return false
	var terrain:=int(receipt.terrain)
	if int(receipt.travel_cost)!=COSTS[terrain-1]:return false
	while nodes.size()>=MAX_NODES:
		var removed:=false
		for old in nodes.keys():
			if old not in wanted:
				_remove(old);removed=true;break
		if not removed:return false
	var model:Mesh=_relief.mesh(c) if _relief!=null else _mesh
	if model==null:return false
	var tile:=MeshInstance3D.new();tile.mesh=model;tile.material_override=_material(terrain,c);tile.position=_position(c)
	tile.set_meta("native_chunk",c);tile.set_meta("native_terrain",terrain);tile.set_meta("native_travel_cost",int(receipt.travel_cost));tile.set_meta("native_world_key",_world_key)
	_root.add_child(tile);nodes[c]=tile;max_resident=maxi(max_resident,nodes.size());return true

func pump(startup:bool=false)->Dictionary:
	var made:=0;var success:=true
	if _session==null or not is_instance_valid(_root) or _session.world_key!=_world_key or _session.last_state.is_empty() or _session.last_state.get("pending_days",1)>0:
		return {"ok":false,"loaded":0,"pending":pending.size()}
	var budget:=MAX_STARTUP_QUERIES if startup else MAX_PUMP_QUERIES
	while made<budget and not pending.is_empty():
		var c:Vector2i=pending.pop_front()
		if c not in wanted or nodes.has(c):continue
		if not valid_chunk(c):failed_queries+=1;last_error="Invalid planned native chunk";success=false;break
		queries+=1;made+=1
		var receipt:=_session.chunk(c.x,c.y)
		if not _install(c,receipt):
			failed_queries+=1;last_error="Native chunk unavailable";success=false;break
	if pending.is_empty():
		for c in nodes.keys():
			if c not in wanted:_remove(c)
	return {"ok":success,"loaded":made,"pending":pending.size()}

func release_tree()->void:
	nodes.clear();wanted.clear();pending.clear();_world_key=""
	_root=null;_session=null;_mesh=null;_detail=null;_relief=null
