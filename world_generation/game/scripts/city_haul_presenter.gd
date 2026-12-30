extends Node3D
## Read-only rendering of committed, paid local/regional carriers. No simulation step,
## ownership change, fabricated driver, free equipment or future interpolation.
## Local authority already bounds carrier count to 64; choose nearest 32.
const Assets=preload("res://game/scripts/city_haul_catalog.gd")
const Haul=preload("res://game/scripts/city_local_haul.gd")
const MAX_VISIBLE:=32
const MAX_RADIUS_M:=160.0
const PACK:=Assets.VEHICLE_PACK
var async_pack_loading:=true
var _world
var _haul
var _rows:Array[Dictionary]=[]
var _meshes:Dictionary={}
var _buckets:Dictionary={}
var _transforms:Dictionary={}
var _pending:=false
var _failed:=false
var _requests:=0
var _anchor:Array=[]
var last_error:=""

static func _finite_number(value:Variant)->bool:
	return (value is int or value is float) and is_finite(float(value))
static func _endpoint(owner,id:String)->Dictionary:
	if id.is_empty():return {}
	var b:Dictionary=owner.get_instance(id)
	if b.is_empty() or not Assets.has(str(b.get("definition_id",""))) or b.get("status") not in ["complete","repairing"] or not _finite_number(b.get("lat")) or not _finite_number(b.get("lon")):return {}
	return b

static func _geo(world,lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI and (not world.has_method("valid_location") or world.valid_location(lat,lon))

static func _ground(world,lat:float,lon:float,day:int)->Vector3:
	var xy:Array=world.local_xy(lat,lon)
	if xy.size()!=2 or not _finite_number(xy[0]) or not _finite_number(xy[1]):return Vector3.INF
	var sample:Dictionary=world.sample(lat,lon,180+day)
	if not _finite_number(sample.get("height")):return Vector3.INF
	return Vector3(float(xy[0]),float(sample.height)-float(world.anchor_height),float(xy[1]))

## Returns only actual paid, completed identities at their committed locations.
## Refuse incomplete days instead of consulting partially executed jobs.
static func projected_rows(world,haul,focus_lat:float,focus_lon:float,radius:float=MAX_RADIUS_M)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if world==null or haul==null or haul.world!=world or not haul.valid or not haul._boundary(int(haul.last_day)) or not _geo(world,focus_lat,focus_lon) or not is_finite(radius) or radius<=0:return out
	var limit:=minf(radius,MAX_RADIUS_M)
	if haul.vehicles.size()>Haul.MAX_VEHICLES:return out
	var day:int=haul.last_day
	for id in haul.vehicles:
		var v:Dictionary=haul.vehicles[id]
		var spec:=Assets.vehicle(str(v.get("type","")))
		if spec.is_empty() or v.get("id")!=id or v.get("status")!="ready" or int(v.get("built_day",-1))<0 or int(v.built_day)>day or int(v.get("assembly_steps",-1))!=int(spec.assembly_days):continue
		var receipt:Dictionary=haul.stock.reservation(Haul.ASSEMBLY_PREFIX+"%08d"%int(v.serial))
		if receipt.get("status")!="consumed" or receipt.get("requirements")!=spec.materials:continue
		var site:=_endpoint(haul.owner,str(v.get("location","")))
		if site.is_empty():continue
		var lat:=float(site.lat);var lon:=float(site.lon)
		var heading:=deg_to_rad(float(site.get("orientation_deg",0)))
		var parked_heading:=heading
		var progress:=0.0
		var job_id:=str(v.get("active_job",""))
		var status:="parked"
		if not job_id.is_empty():
			var job:Dictionary=haul.jobs.get(job_id,{})
			if job.get("vehicle_id")!=id or job.get("status") not in ["queued","outbound","returning"]:continue
			var src:=_endpoint(haul.owner,str(job.get("source","")));var dst:=_endpoint(haul.owner,str(job.get("destination","")))
			if src.is_empty() or dst.is_empty() or v.location!=job.source or not _finite_number(job.get("distance_m")) or not _finite_number(job.get("progress_m")):continue
			var distance:=float(job.distance_m);var moved:=float(job.progress_m)
			if distance<=0 or distance>(Haul.Regional.MAX_DISTANCE_M if job.has("regional") else MAX_RADIUS_M) or moved<0 or moved>distance or (job.status=="queued" and moved!=0):continue
			progress=moved/distance
			status=str(job.status)
			lat=lerpf(float(src.lat),float(dst.lat),progress)
			var delta_lon:=fposmod(float(dst.lon)-float(src.lon)+PI,TAU)-PI
			lon=lerpf(float(src.lon),float(dst.lon),progress) if world.has_method("virtual_contract") else fposmod(float(src.lon)+delta_lon*progress+PI,TAU)-PI
			if not world.has_method("virtual_contract") and world.has_method("geodesic"):
				var bearing:=atan2(sin(delta_lon)*cos(float(dst.lat)),cos(float(src.lat))*sin(float(dst.lat))-sin(float(src.lat))*cos(float(dst.lat))*cos(delta_lon))
				var actual_distance:float=world.distance_m(src.lat,src.lon,dst.lat,dst.lon)
				var point:Array=world.geodesic(src.lat,src.lon,actual_distance*progress*sin(bearing),actual_distance*progress*cos(bearing))
				if point.size()!=2:continue
				lat=float(point[0]);lon=float(point[1])
			var a:Array=world.local_xy(src.lat,src.lon);var b:Array=world.local_xy(dst.lat,dst.lon)
			if a.size()!=2 or b.size()!=2:continue
			var direction:=Vector2(float(b[0])-float(a[0]),float(b[1])-float(a[1]))
			if direction.length_squared()>0.0001:heading=atan2(-direction.y,direction.x)+(PI if status=="returning" else 0.0)
		if not _geo(world,lat,lon):continue
		var visible_distance:float=world.distance_m(lat,lon,focus_lat,focus_lon)
		if not is_finite(visible_distance) or visible_distance>limit:continue
		var pos:=_ground(world,lat,lon,day)
		if not pos.is_finite():continue
		out.append({"id":str(id),"asset":str(v.type),"pos":pos,"heading":heading,"status":status,"progress":progress,"distance":visible_distance,"station":str(v.location) if status in ["parked","queued"] else "","park_heading":parked_heading})
	out.sort_custom(func(a,b):return float(a.distance)<float(b.distance) if float(a.distance)!=float(b.distance) else str(a.id)<str(b.id))
	if out.size()>MAX_VISIBLE:out.resize(MAX_VISIBLE)
	return out

func _ready()->void:set_process(false)

func refresh(world,haul,focus_lat:float,focus_lon:float,radius:float=MAX_RADIUS_M)->void:
	if world!=_world or haul!=_haul:
		clear();_world=world;_haul=haul
	if world==null or haul==null:return
	var anchor:Array=[world.anchor_lat,world.anchor_lon,world.anchor_height]
	if not haul.valid or haul.world!=world or not haul._boundary(int(haul.last_day)):
		# A changed render origin invalidates old local transforms. Do not
		# read staged world state just to preserve a picture while work runs.
		if anchor!=_anchor:_hide_buckets();_rows=[]
		return
	var rows:=projected_rows(world,haul,focus_lat,focus_lon,radius)
	_anchor=anchor
	if rows==_rows and (_pending or _meshes.size()==Assets.VEHICLES.size() or rows.is_empty() or _failed):return
	_rows=rows
	if rows.is_empty():_hide_buckets();return
	if _meshes.size()==Assets.VEHICLES.size():_sync();return
	_request_pack()

func _request_pack()->void:
	if _pending or _failed:return
	if not ResourceLoader.exists(PACK):_fail("Missing staged vehicle art pack.");return
	_requests+=1
	if async_pack_loading:
		if ResourceLoader.load_threaded_request(PACK,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:_fail("Carrier art request refused.");return
		_pending=true;set_process(true)
	else:_accept_pack(ResourceLoader.load(PACK,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene)

func _process(_delta:float)->void:
	if not _pending:set_process(false);return
	var status:=ResourceLoader.load_threaded_get_status(PACK)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	_pending=false;set_process(false)
	if status!=ResourceLoader.THREAD_LOAD_LOADED:_fail("Carrier art import unavailable.");return
	var pack:=ResourceLoader.load_threaded_get(PACK) as PackedScene
	if not _rows.is_empty():_accept_pack(pack)

func _fail(reason:String)->void:
	_failed=true;last_error=reason;_hide_buckets()

static func _triangle_count(mesh:Mesh)->int:
	if mesh==null:return -1
	var total:=0
	for i in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:return -1
		var arr:=mesh.surface_get_arrays(i)
		var idx:Variant=arr[Mesh.ARRAY_INDEX]
		var vertices:Variant=arr[Mesh.ARRAY_VERTEX]
		if vertices==null:return -1
		var count:int=idx.size() if idx!=null and not idx.is_empty() else vertices.size()
		if count<=0 or count%3!=0:return -1
		@warning_ignore("integer_division")
		total+=count/3
	return total

func _accept_pack(pack:PackedScene)->void:
	if pack==null:_fail("Invalid staged carrier scene.");return
	var scene:=pack.instantiate()
	if not scene is Node3D:scene.free();_fail("Invalid carrier scene root.");return
	var checked:Dictionary={}
	for id in Assets.VEHICLES:
		var spec:=Assets.vehicle(id)
		var source:=scene.find_child(str(spec.far_node),true,false) as MeshInstance3D
		if source==null or source.mesh==null or _triangle_count(source.mesh)!=int(spec.r1_triangles) or source.skin!=null:
			scene.free();_fail("Missing or invalid exact R1 carrier mesh: "+id);return
		var bounds:=source.mesh.get_aabb()
		if not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.length_squared()<=0 or bounds.size.length()>20:
			scene.free();_fail("Invalid carrier bounds: "+id);return
		# Original GLB nodes have identity basis/position. Keep the authored
		# mesh/material, centre its footprint and ground its actual base.
		checked[id]={"mesh":source.mesh,"triangles":int(spec.r1_triangles),"offset":Vector3(-(bounds.position.x+bounds.size.x*.5),-bounds.position.y,-(bounds.position.z+bounds.size.z*.5))}
	scene.free()
	_meshes=checked;_failed=false;last_error="";_sync()

func _sync()->void:
	# Only visual parking layout: grouped actual depot IDs remain the same
	# logical coordinates. Near carriers occupy a deterministic compact
	# footprint instead of rendering all instances on top of each other.
	var parking:Dictionary={}
	for row in _rows:
		var station:String=row.station
		if station.is_empty():continue
		if not parking.has(station):parking[station]=[]
		parking[station].append(row.id)
	var parking_offsets:Dictionary={}
	for station in parking:
		var ids:Array=parking[station];ids.sort()
		var columns:=mini(5,ids.size())
		var lines:=ceili(float(ids.size())/float(columns))
		for i in ids.size():
			@warning_ignore("integer_division")
			parking_offsets[ids[i]]=Vector3((float(i%columns)-float(columns-1)*.5)*2.65,0,(float(i/columns)-float(lines-1)*.5)*1.15)
	var groups:Dictionary={}
	for row in _rows:
		var id:String=row.asset
		if not groups.has(id):groups[id]=[]
		groups[id].append(row)
	for id in Assets.VEHICLES:
		var list:Array=groups.get(id,[])
		if list.is_empty():
			if _buckets.has(id):_buckets[id].hide()
			_transforms.erase(id);continue
		var transforms:Array=[]
		var mesh:Mesh=_meshes[id].mesh
		var bounds:=AABB()
		for row in list:
			var basis:=Basis(Vector3.UP,float(row.heading))
			var pos:Vector3=row.pos
			if parking_offsets.has(row.id):
				basis=Basis(Vector3.UP,float(row.park_heading))
				pos+=basis*parking_offsets[row.id]
			var offset:Vector3=_meshes[id].offset
			var t:=Transform3D(basis,pos+basis*offset)
			transforms.append(t)
			var b:AABB=t*mesh.get_aabb()
			bounds=b if transforms.size()==1 else bounds.merge(b)
		if _buckets.has(id) and _transforms.get(id)==transforms:
			_buckets[id].show();continue
		var node:MultiMeshInstance3D
		if _buckets.has(id):node=_buckets[id]
		else:
			node=MultiMeshInstance3D.new();node.name="Carrier_"+id;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node);_buckets[id]=node
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=transforms.size()
		for i in transforms.size():mm.set_instance_transform(i,transforms[i])
		mm.custom_aabb=bounds.grow(0.1);node.multimesh=mm;node.show()
		_transforms[id]=transforms

func _hide_buckets()->void:
	for node in _buckets.values():
		if is_instance_valid(node):node.hide()
	_transforms.clear()

func clear()->void:
	_rows=[];_world=null;_haul=null;_anchor=[];_failed=false;last_error=""
	for node in _buckets.values():
		if is_instance_valid(node):node.hide();node.queue_free()
	_buckets.clear();_transforms.clear();_meshes.clear()
	# A running threaded loader cannot be cancelled safely. Poll and discard
	# the one outstanding result if no current paid carrier requires it.
	if not _pending:set_process(false)

func view_snapshot()->Array[Dictionary]:return _rows.duplicate(true)

func metrics()->Dictionary:
	var visible_count:=0;var triangles:=0
	for id in _transforms:
		visible_count+=_transforms[id].size();triangles+=_transforms[id].size()*int(_meshes[id].triangles)
	return {"selected":_rows.size(),"visible":visible_count,"triangles":triangles,"buckets":_transforms.size(),"cached_models":_meshes.size(),"pack_requests":_requests,"pending":_pending,"error":last_error}

## Bounded, read-only selection candidates share the actual drawn transforms
## (including visual parking spacing), never a secondary carrier population.
func inspection_candidates()->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for id in _transforms:
		if not _buckets.has(id) or not is_instance_valid(_buckets[id]) or not _buckets[id].is_visible_in_tree():continue
		var rows:Array=_rows.filter(func(row):return row.asset==id)
		var transforms:Array=_transforms[id]
		for i in mini(rows.size(),transforms.size()):
			var row:Dictionary=rows[i]
			result.append({"id":row.id,"asset":id,"kind":"carrier","bounds":_meshes[id].mesh.get_aabb(),"transform":global_transform*transforms[i],"observed":{"Carrier ID":row.id,"Transport status":row.status,"Committed route progress":"%d%%"%roundi(float(row.progress)*100.0)}})
	return result
