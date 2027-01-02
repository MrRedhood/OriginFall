class_name OriginFallSiteVegetationAssessment
extends RefCounted
## Read-only construction clearance adapter. Never calls registration, gather, fell,
## transfer, seed, or any world-state mutation. Cache only genuine procedural candidates.
const World=preload("res://planet_world.gd")
const PATH:="res://data/site_vegetation_bounds.json"
const MAX_CHUNKS:=16
const MAX_CANDIDATES:=2048
const MAX_OBSTRUCTIONS:=32
const MAX_SITE_SIDE_M:=2000.0
const CLEARANCE_PADDING_M:=.25
const MIN_LARGE_HEIGHT_M:=1.4
const MIN_LARGE_RADIUS_M:=.85
var world
var ecology
var gathering
var _guard:Callable
var _construction_ref:WeakRef
var _models:Dictionary={}
var _max_radius:=0.0
var _cache_view
var _cache_bounds:Array[float]=[]
var _cache_rows:Array[Dictionary]=[]
var _cache_seed:=0
var _cache_environment_revision:=0
var _cache_flora_revision:=0
var valid:=false
var last_error:=""
var generation_calls:=0
var cache_hits:=0
var _async_generation:=false
var _worker:Thread
var _job:Dictionary={}
var _failed_job:Dictionary={}

func bind(w,e,g,read_guard:Callable=Callable())->bool:
	close()
	world=w;ecology=e;gathering=g;_guard=read_guard
	_cache_view=null;_cache_bounds.clear();_cache_rows.clear()
	_models.clear();_max_radius=0;valid=false;last_error=""
	generation_calls=0;cache_hits=0
	if not (world is World) or ecology==null or ecology.world!=world or ecology.plants==null or gathering==null or gathering.world!=world or gathering.ecology!=ecology or not gathering.valid:
		last_error="Site clearance source owners are unavailable"
		return false
	var data=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary or data.get("schema")!=1 or not data.get("models") is Dictionary:
		last_error="Measured vegetation geometry manifest unavailable";return false
	if data.get("natural_binding_sha256")!=FileAccess.get_sha256("res://data/natural_asset_bindings.json") or data.get("motion_binding_sha256")!=FileAccess.get_sha256("res://data/vegetation_motion_bindings.json") or data.get("plant_profiles_sha256")!=FileAccess.get_sha256("res://data/plant_ecology_profiles.json"):
		last_error="Vegetation geometry manifest does not match current plant definitions; regenerate measured bounds";return false
	var max_r:=float(data.get("maximum_standing_radius_m",0.0))
	if not is_finite(max_r) or max_r<=0 or max_r>128.0 or absf(float(data.get("clearance_padding_m",-1))-CLEARANCE_PADDING_M)>.0001:
		last_error="Invalid or unsupported site vegetation radius cap";return false
	var count:=0
	for id in ecology.plants.profiles:
		if not str(id).begins_with("PLT-"):continue
		count+=1
		if not data.models.has(id) or not data.models[id] is Dictionary or not _valid_model(data.models[id],max_r):
			last_error="Unverified plant geometry "+str(id);return false
	if count!=int(data.get("plant_count",0)) or count!=data.models.size():
		last_error="Incomplete measured vegetation coverage";return false
	_models=data.models;_max_radius=max_r;_cache_seed=int(world.world_seed);_cache_environment_revision=int(world.environment_revision);_cache_flora_revision=int(world.flora_revision())
	valid=true
	return true

# Lifecycle policy uses the same measured full-maturity geometry and a conservative
# 1.3 natural scale cap because retained plant locations do not serialize visual scale.
# Return an exact occupied building ID. No camera cache or regeneration call.
func bind_occupation(construction)->void:
	if ecology==null or ecology.plants==null or construction==null:return
	_construction_ref=weakref(construction)
	var self_ref:WeakRef=weakref(self)
	ecology.plants.set_occupation_guard(func(id:String,asset:String):
		var adapter=self_ref.get_ref()
		return adapter.growth_occupation(id,asset) if adapter!=null else "")

func growth_occupation(id:String,asset:String)->String:
	var construction=_construction_ref.get_ref() if _construction_ref!=null else null
	if construction==null:return ""
	var loc:Dictionary=ecology.plant_locations.get(id,{})
	# Current world has only real registered natural plant locations; no new
	# player-seeded coordinates are accepted without a future spatial adapter.
	if loc.get("asset")!=asset or not _position_ok(float(loc.get("lat",INF)),float(loc.get("lon",INF))):return "unverified_plant_location"
	var model:Dictionary=_models.get(asset,{})
	var radius:=128.0
	if valid and not model.is_empty():
		var mature:Dictionary=model.states.R1
		var max_stage_radius:=float(mature.radius_m)
		if model.states.has("seedling"):
			var seedling:Dictionary=model.states.seedling
			max_stage_radius=maxf(max_stage_radius,float(seedling.radius_m)*clampf(float(mature.height_m)/maxf(.01,float(seedling.height_m)),.08,6.0))
		if str(model.kind) not in ["tree","palm"] and float(mature.height_m)*1.3<MIN_LARGE_HEIGHT_M and max_stage_radius*1.3<MIN_LARGE_RADIUS_M:return ""
		radius=max_stage_radius*1.3+CLEARANCE_PADDING_M
	return construction.vegetation_occupation(float(loc.lat),float(loc.lon),radius)

func _valid_model(model:Dictionary,max_r:float)->bool:
	if not model.get("name") is String or not model.get("kind") in ["tree","palm","shrub","flexible","herb","stiff","aquatic"] or not model.get("states") is Dictionary or not model.states.has("R1"):return false
	var mature:Dictionary=model.states.R1
	for key in model.states:
		var stage:Dictionary=model.states[key]
		var h:=float(stage.get("height_m",0.0));var r:=float(stage.get("radius_m",0.0))
		if not is_finite(h) or not is_finite(r) or h<=0 or r<=0:return false
		var growth_factor:=maxf(1.0,minf(6.0,float(mature.get("height_m",0.0))/maxf(.01,h))) if key!="R1" else 1.0
		if r*growth_factor*1.3+CLEARANCE_PADDING_M>max_r+.001:return false
	return true

func _unavailable(reason:String)->Dictionary:
	return {"ok":false,"clear":false,"status":"unavailable","reason":reason,"obstruction_count":0,"obstructions":[],"truncated":false}

func _at_boundary(day:int)->bool:
	if not valid or world==null or ecology==null or gathering==null or ecology.world!=world or ecology.plants==null or gathering.ecology!=ecology or gathering.world!=world:return false
	if _guard.is_valid() and not bool(_guard.call()):return false
	return int(world.world_seed)==_cache_seed and int(world.flora_revision())==_cache_flora_revision and int(ecology.tick)/ecology.DAY_TICKS==day and ecology.pending.is_empty() and ecology.fast_day==0 and not ecology.plants.pending and int(ecology.plants.clock)==day and not gathering.production.is_tick_pending()

func _position_ok(lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and lon>=-PI and lon<=PI

func _offset(origin_lat:float,origin_lon:float,lat:float,lon:float)->Array[float]:
	# Same double-precision inverse-geodesic convention as world.local_xy.
	var dl:=fposmod(lon-origin_lon+PI,TAU)-PI
	var bearing:=atan2(sin(dl)*cos(lat),cos(origin_lat)*sin(lat)-sin(origin_lat)*cos(lat)*cos(dl))
	var distance:float=world.distance_m(origin_lat,origin_lon,lat,lon)
	return [distance*sin(bearing),-distance*cos(bearing)]

func _circle_rect(east:float,z:float,hw:float,hd:float,radius:float)->bool:
	var dx:=maxf(0.0,absf(east)-hw)
	var dz:=maxf(0.0,absf(z)-hd)
	return dx*dx+dz*dz<=radius*radius

func _cache_contains(lat:float,lon:float,hw:float,hd:float)->bool:
	if _cache_view==null or _cache_bounds.size()!=4 or _cache_environment_revision!=int(world.environment_revision) or _cache_flora_revision!=int(world.flora_revision()):return false
	var pos:Array=_cache_view.local_xy(lat,lon)
	# Conservative extra metre guards tiny local-axis changes when reusing nearby sites.
	var x:=hw+_max_radius+1.0
	var z:=hd+_max_radius+1.0
	return pos[0]-x>=_cache_bounds[0] and pos[0]+x<_cache_bounds[1] and pos[1]-z>=_cache_bounds[2] and pos[1]+z<_cache_bounds[3]

func set_async_generation(enabled:bool)->void:
	if not enabled and _worker!=null:close()
	_async_generation=enabled

func close()->void:
	# At most one immutable geography worker. Join before an owner is replaced.
	if _worker!=null:
		_worker.wait_to_finish()
		_worker=null
	_job={}
	_failed_job={}

func _notification(what:int)->void:
	if what==NOTIFICATION_PREDELETE and _worker!=null:
		_worker.wait_to_finish()
		_worker=null

func poll()->bool:
	# Called from the main thread only. No plant/inventory owner is touched.
	if _worker==null or _worker.is_alive():return false
	var result=_worker.wait_to_finish()
	_worker=null
	var job:=_job
	_job={}
	if result is Dictionary and _install_cache(job,result):
		return true
	_failed_job={"lat":job.get("lat",0.0),"lon":job.get("lon",0.0),"hw":job.get("hw",-1.0),"hd":job.get("hd",-1.0),"reason":str(result.get("reason","Background geography proof failed")) if result is Dictionary else "Background geography proof failed"}
	return true

func _install_cache(job:Dictionary,result:Dictionary)->bool:
	if not result.get("ok",false) or world==null or int(world.world_seed)!=int(job.get("seed",0)) or int(world.environment_revision)!=int(job.get("environment_revision",-1)) or int(world.flora_revision())!=int(job.get("flora_revision",-1)):return false
	_cache_view=job.view
	_cache_rows=result.rows
	_cache_bounds=[int(job.left)*float(World.CHUNK_M),(int(job.right)+1)*float(World.CHUNK_M),int(job.top)*float(World.CHUNK_M),(int(job.bottom)+1)*float(World.CHUNK_M)]
	_cache_environment_revision=int(job.environment_revision);_cache_flora_revision=int(job.flora_revision)
	# Never approve a cache that does not cover the exact requested site's
	# conservative geometry margin. Synchronous callers also fail closed.
	if not _cache_contains(float(job.lat),float(job.lon),float(job.hw),float(job.hd)):
		_cache_view=null;_cache_rows.clear();_cache_bounds.clear()
		return false
	generation_calls+=1
	return true

# Worker input is read-only snapshot geography and integer chunk bounds.
# No mutable ecology, gathering, construction, GUI, or stock state crosses the boundary.
static func _build_candidates(view,left:int,right:int,top:int,bottom:int)->Dictionary:
	var candidates:Array[Dictionary]=[]
	var seen:Dictionary={}
	for z in range(top,bottom+1):
		for x in range(left,right+1):
			for row in view.natural_instances(Vector2i(x,z),180):
				if not str(row.get("id","")).begins_with("PLANT:"):continue
				if seen.has(row.id):continue
				if not row.has("lat") or not row.has("lon") or not row.has("scale") or not is_finite(float(row.lat)) or not is_finite(float(row.lon)) or absf(float(row.lat))>PI/2 or absf(float(row.lon))>PI or not is_finite(float(row.scale)) or float(row.scale)<=0 or float(row.scale)>1.30001:return {"ok":false,"reason":"Invalid procedural plant location or scale"}
				seen[row.id]=true
				candidates.append({"id":str(row.id),"asset":str(row.asset),"lat":float(row.lat),"lon":float(row.lon),"scale":float(row.scale)})
				if candidates.size()>MAX_CANDIDATES:return {"ok":false,"reason":"Dense site exceeds bounded candidate assessment"}
	candidates.sort_custom(func(a,b):return str(a.id)<str(b.id))
	return {"ok":true,"rows":candidates}

func _collect_candidates(lat:float,lon:float,hw:float,hd:float)->Dictionary:
	if _cache_contains(lat,lon,hw,hd):
		cache_hits+=1
		return {"ok":true,"cache_hit":true,"chunks":0}
	if _worker!=null:
		poll()
		if _worker!=null:return {"ok":false,"reason":"Preparing exact seeded vegetation clearance…"}
		if _cache_contains(lat,lon,hw,hd):
			cache_hits+=1
			return {"ok":true,"cache_hit":true,"chunks":0}
	if not _failed_job.is_empty() and float(_failed_job.hw)==hw and float(_failed_job.hd)==hd and world.distance_m(lat,lon,float(_failed_job.lat),float(_failed_job.lon))<.05:
		return {"ok":false,"reason":str(_failed_job.reason)}
	_failed_job={}
	var margin:=_max_radius+1.0
	var size:=float(World.CHUNK_M)
	# The spherical world anchors exactly at the request, but planar worlds
	# snap their immutable render anchor to a chunk corner. A requested
	# site may therefore be anywhere in the 128 m chunk, not at (0,0).
	# Cover the real footprint plus standing vegetation margin in snapshot
	# coordinates before enumerating chunks. Otherwise a completed async
	# job can never satisfy its own cache coverage at a chunk edge, and
	# synchronous callers could omit genuine adjacent-chunk vegetation.
	var view=world.render_snapshot()
	view.set_anchor(lat,lon)
	var offset:Array=view.local_xy(lat,lon)
	if offset.size()!=2 or not is_finite(float(offset[0])) or not is_finite(float(offset[1])):return {"ok":false,"reason":"Invalid snapshot-local clearance position"}
	var left:=floori((float(offset[0])-hw-margin)/size)
	var right:=floori((float(offset[0])+hw+margin)/size)
	var top:=floori((float(offset[1])-hd-margin)/size)
	var bottom:=floori((float(offset[1])+hd+margin)/size)
	var chunks:=(right-left+1)*(bottom-top+1)
	if chunks<1 or chunks>MAX_CHUNKS:return {"ok":false,"reason":"Footprint exceeds bounded vegetation assessment; select a smaller verified site"}
	var job:Dictionary={"view":view,"left":left,"right":right,"top":top,"bottom":bottom,"lat":lat,"lon":lon,"hw":hw,"hd":hd,"seed":int(world.world_seed),"environment_revision":int(world.environment_revision),"flora_revision":int(world.flora_revision())}
	if _async_generation:
		_job=job
		_worker=Thread.new()
		var err:=_worker.start(_build_candidates.bind(view,left,right,top,bottom))
		if err!=OK:
			_worker=null;_job={}
			return {"ok":false,"reason":"Background vegetation assessment could not start"}
		return {"ok":false,"reason":"Preparing exact seeded vegetation clearance…"}
	var result:=_build_candidates(view,left,right,top,bottom)
	if not result.ok:return result
	if not _install_cache(job,result):return {"ok":false,"reason":"Site geography changed during assessment"}
	return {"ok":true,"cache_hit":false,"chunks":chunks}

func _actual_stage(item:Dictionary,model:Dictionary)->Dictionary:
	var plants=ecology.plants
	var id:String=item.id
	var state:Dictionary=plants.view(id)
	var loc:Dictionary=ecology.plant_locations.get(id,{})
	var known:=not state.is_empty()
	if known:
		if loc.is_empty() or state.get("asset")!=item.asset or loc.get("asset")!=item.asset or not _position_ok(float(loc.get("lat",INF)),float(loc.get("lon",INF))) or world.distance_m(float(loc.get("lat",INF)),float(loc.get("lon",INF)),item.lat,item.lon)>.05:
			return {"ok":false,"reason":"Authoritative plant identity/location mismatch "+id}
	elif not loc.is_empty():
		return {"ok":false,"reason":"Plant location missing authoritative state "+id}
	var stage:="mature"
	var growth:=1.0
	if known:
		stage=plants.visual_stage(id)
		if stage.is_empty():return {"ok":false,"reason":"Unknown retained plant state "+id}
		# Authoritative harvested whole tree (felled), buried seed or removed remnant
		# is not a standing plant. No render/journal or camera visibility decides this.
		if stage in ["felled","seed","removed"]:return {"ok":true,"standing":false}
		growth=plants.visual_scale(id)
		if not is_finite(growth) or growth<0 or growth>1.0:return {"ok":false,"reason":"Invalid authoritative plant growth"}
	var mesh_stage:="R1" if stage=="mature" else stage
	var fallback:bool=not model.states.has(mesh_stage)
	var measured:Dictionary=model.states.get(mesh_stage,model.states.R1)
	var mature:Dictionary=model.states.R1
	var scale:=float(item.scale)
	if growth<.999:
		scale*=clampf(float(mature.height_m)*growth/maxf(.01,float(measured.height_m)),.08,6.0)
	var height:=float(measured.height_m)*scale
	var radius:=float(measured.radius_m)*scale+CLEARANCE_PADDING_M
	if not is_finite(height) or not is_finite(radius) or radius>_max_radius+.001:return {"ok":false,"reason":"Unbounded plant geometry "+id}
	# All standing trees and palms obstruct; other plant forms must meet explicit
	# physical visual-size threshold. Small groundcover does not prevent placing.
	var obstructs:=str(model.kind) in ["tree","palm"] or height>=MIN_LARGE_HEIGHT_M or radius-CLEARANCE_PADDING_M>=MIN_LARGE_RADIUS_M
	if not obstructs:return {"ok":true,"standing":false}
	var mapping:Dictionary=gathering.bindings.get(item.asset,{})
	var wood_resource:String=str(mapping.get("lanes",{}).get("wood",""))
	var can_attempt:bool=not wood_resource.is_empty() and (not known or (state.get("stage")=="mature" and int(state.get("wood",0))>0))
	var why:=""
	if wood_resource.is_empty():why="No verified canonical wood lane; explicit waste removal is not implemented"
	elif known and state.get("stage")!="mature":why="Plant not mature standing timber; no supported whole-tree transfer"
	elif known and int(state.get("wood",0))<=0:why="No finite wood stock to transfer"
	else:why="May attempt explicit reachable whole-tree gathering; actual quote checks stock, capacity and source identity"
	return {"ok":true,"standing":true,"materialized":known,"stage":stage,"geometry_stage":"R1 fallback" if fallback else mesh_stage,"height_m":height,"clearance_radius_m":radius,"can_attempt_fell":can_attempt,"wood_resource_id":wood_resource,"reason":why}

func assess(lat:float,lon:float,width_m:float,depth_m:float,day:int)->Dictionary:
	if not _position_ok(lat,lon) or not is_finite(width_m) or not is_finite(depth_m) or width_m<=0 or depth_m<=0 or width_m>MAX_SITE_SIDE_M or depth_m>MAX_SITE_SIDE_M:return _unavailable("Invalid bounded site footprint")
	if not _at_boundary(day):return _unavailable(last_error if not last_error.is_empty() else "Wait for authoritative plant state and game calendar")
	var hw:=width_m/2.0;var hd:=depth_m/2.0
	var found:=_collect_candidates(lat,lon,hw,hd)
	if not found.ok:return _unavailable(str(found.reason))
	var out:Array[Dictionary]=[]
	var count:=0
	for item in _cache_rows:
		var pos:=_offset(lat,lon,item.lat,item.lon)
		if not _circle_rect(pos[0],pos[1],hw,hd,_max_radius):continue
		if not _models.has(item.asset):return _unavailable("Unverified procedural plant geometry "+str(item.asset))
		var model:Dictionary=_models[item.asset]
		var actual:=_actual_stage(item,model)
		if not actual.ok:return _unavailable(str(actual.reason))
		if not actual.standing:continue
		if not _circle_rect(pos[0],pos[1],hw,hd,float(actual.clearance_radius_m)):continue
		count+=1
		if out.size()>=MAX_OBSTRUCTIONS:continue
		out.append({"id":item.id,"asset_id":item.asset,"name":model.name,"latitude":item.lat,"longitude":item.lon,"east_m":pos[0],"north_m":-pos[1],"distance_m":sqrt(pos[0]*pos[0]+pos[1]*pos[1]),"materialized":actual.materialized,"stage":actual.stage,"geometry_stage":actual.geometry_stage,"height_m":actual.height_m,"clearance_radius_m":actual.clearance_radius_m,"can_attempt_fell":actual.can_attempt_fell,"wood_resource_id":actual.wood_resource_id,"reason":actual.reason,"candidate":item.duplicate(true)})
	return {"ok":true,"clear":count==0,"status":"clear" if count==0 else "clearance_required","reason":"" if count==0 else "%d standing trees or large plants overlap this site"%count,"obstruction_count":count,"obstructions":out,"truncated":count>out.size(),"cache_hit":found.cache_hit,"generated_chunks":found.chunks,"candidate_count":_cache_rows.size(),"site_width_m":width_m,"site_depth_m":depth_m,"world_seed":int(world.world_seed)}
