extends Node3D
## Bounded 2km render sectors. Fine terrain remains under the existing 128m
## chunk renderer; this sliding coarse ring renders continuous surrounding
## land at lower geometry density with no individual entity generation.
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const SECTOR_M:=2000
var sectors_per_side:int=Coordinates.SIDE_M/SECTOR_M
const GRID:=16
const TRIANGLES_PER_SECTOR:=GRID*GRID*2
const MAX_SECTORS:=36
const DEFAULT_WINDOW_KM:=12
const MAX_WINDOW_KM:=12
const MIN_WINDOW_KM:=8
var render_window_km:int=DEFAULT_WINDOW_KM
var resident:Dictionary={}
var requested:Dictionary={}
var pending:Array[Vector2i]=[]
var worker:Thread
var worker_key:=Vector2i(-1,-1)
var world
var origin_chunk:=Vector2i.ZERO
var sky_color:=Color("#a1c3d1")
var center_sector:=Vector2i(-1,-1)
var sector_start:=Vector2i.ZERO
var sector_end:=Vector2i(-1,-1)
var material:=ShaderMaterial.new()
var mask:ImageTexture
var _mask_signature:Array=[]
var max_upload_usec:int=0
var published:int=0
var evicted:int=0

func _ready()->void:
	material.shader=preload("res://game/scripts/virtual_horizon.gdshader")
	var image:=Image.create(5,5,false,Image.FORMAT_L8)
	image.fill(Color.BLACK)
	mask=ImageTexture.create_from_image(image)
	material.set_shader_parameter("detailed_mask",mask)
	material.set_shader_parameter("sky_color",sky_color)
	set_process(true)

func configure(w,window_km:int=DEFAULT_WINDOW_KM)->void:
	world=w
	sectors_per_side=int(world.side_length_m)/SECTOR_M
	# Exact 2 km multiples, never round above the hard ceiling.
	render_window_km=clampi(window_km,MIN_WINDOW_KM,MAX_WINDOW_KM)
	render_window_km-=render_window_km%2
	center_sector=Vector2i(-1,-1)
	clear_resident()

func set_window_km(value:int)->void:
	var normalized:=clampi(value,MIN_WINDOW_KM,MAX_WINDOW_KM)
	normalized-=normalized%2
	if normalized!=render_window_km:
		render_window_km=normalized
		center_sector=Vector2i(-1,-1)

func clear_resident()->void:
	requested.clear();pending.clear()
	for holder in resident.values():
		if is_instance_valid(holder):
			holder.hide();holder.queue_free()
	resident.clear()
	center_sector=Vector2i(-1,-1)
	_mask_signature.clear()

func update_window(x:float,z:float,new_origin:Vector2i)->void:
	if world==null:return
	if origin_chunk!=new_origin:
		origin_chunk=new_origin
		_update_sky_bounds()
		for coord in resident:
			_position(resident[coord],coord)
		_mask_signature.clear()
	var sector:=Vector2i(clampi(floori(x/SECTOR_M),0,sectors_per_side-1),clampi(floori(z/SECTOR_M),0,sectors_per_side-1))
	if sector==center_sector:return
	center_sector=sector
	var side:int=render_window_km*1000/SECTOR_M
	sector_start=Vector2i(clampi(sector.x-side/2,0,sectors_per_side-side),clampi(sector.y-side/2,0,sectors_per_side-side))
	sector_end=sector_start+Vector2i(side-1,side-1)
	_update_sky_bounds()
	requested.clear()
	for j in range(sector_start.y,sector_end.y+1):
		for i in range(sector_start.x,sector_end.x+1):
			requested[Vector2i(i,j)]=true
	for key in resident.keys():
		if not requested.has(key):
			var holder:Node3D=resident[key]
			holder.hide();holder.queue_free();resident.erase(key);evicted+=1
	pending.clear()
	for key in requested:
		if not resident.has(key) and not (worker!=null and worker_key==key):
			pending.append(key)
	pending.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=a.distance_squared_to(sector)
		var db:=b.distance_squared_to(sector)
		return da<db if da!=db else a.y<b.y if a.y!=b.y else a.x<b.x)

func set_sky_color(value:Color)->void:
	if value==sky_color:return
	sky_color=value
	material.set_shader_parameter("sky_color",value)

func _update_sky_bounds()->void:
	# Far stream edge fades into the real weather-tinted sky, never a giant
	# green plane beyond the finite map. Rebase updates only two uniforms;
	# sector ownership, heights, collision, and local detailed mesh stay exact.
	var base:=Vector2(origin_chunk*Coordinates.CHUNK_M)
	material.set_shader_parameter("coarse_min",Vector2(sector_start*SECTOR_M)-base)
	material.set_shader_parameter("coarse_max",Vector2((sector_end+Vector2i.ONE)*SECTOR_M)-base)

func _position(holder:Node3D,key:Vector2i)->void:
	holder.position=Vector3(key.x*SECTOR_M-origin_chunk.x*Coordinates.CHUNK_M,0.0,key.y*SECTOR_M-origin_chunk.y*Coordinates.CHUNK_M)

func set_detail_mask(needed:Array,loaded:Dictionary)->void:
	if mask==null:return
	var minimum:=Vector2i(2147483647,2147483647)
	for key in needed:
		minimum.x=mini(minimum.x,key.x);minimum.y=mini(minimum.y,key.y)
	if needed.is_empty():minimum=Vector2i.ZERO
	var signature:Array=[minimum]
	for key in needed:
		if not loaded.has(key):continue
		var at:Vector2i=key-minimum
		if at.x>=0 and at.y>=0 and at.x<5 and at.y<5:
			signature.append(at)
	if signature==_mask_signature:return
	_mask_signature=signature
	var image:=Image.create(5,5,false,Image.FORMAT_L8)
	image.fill(Color.BLACK)
	for i in range(1,signature.size()):
		var at:Vector2i=signature[i];image.set_pixel(at.x,at.y,Color.WHITE)
	mask.update(image)
	material.set_shader_parameter("fine_min",Vector2(minimum))
	material.set_shader_parameter("fine_size",Vector2(5,5) if not needed.is_empty() else Vector2.ZERO)

func _prepare(snapshot,key:Vector2i)->Dictionary:
	# No scene tree/GPU work on the worker. Coarse water uses exact sampled
	# surface heights (single opaque surface; no expensive distant reflections).
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var step:=float(SECTOR_M)/GRID
	for j in range(GRID+1):
		var gz:=key.y*SECTOR_M+j*step
		var geo_row:Array=snapshot.from_global_meters(0.0,gz)
		var canonical_row:Array=snapshot.global_meters(geo_row[0],geo_row[1])
		var scanline:PackedFloat64Array=snapshot.terrain.channel_row(canonical_row[1])
		for i in range(GRID+1):
			var gx:=key.x*SECTOR_M+i*step
			var value:Dictionary=snapshot.coarse_render_sample(gx,gz,180,scanline)
			vertices.append(Vector3(i*step,float(value.height),j*step))
			colors.append(value.color)
	for j in range(GRID+1):
		for i in range(GRID+1):
			var a:=vertices[j*(GRID+1)+maxi(0,i-1)]
			var b:=vertices[j*(GRID+1)+mini(GRID,i+1)]
			var c:=vertices[maxi(0,j-1)*(GRID+1)+i]
			var d:=vertices[mini(GRID,j+1)*(GRID+1)+i]
			normals.append((d-c).cross(b-a).normalized())
	for j in range(GRID):
		for i in range(GRID):
			var a:=j*(GRID+1)+i
			var b:=a+1
			var d:=a+GRID+1
			var e:=d+1
			indices.append_array(PackedInt32Array([a,b,d,b,e,d]))
	return {"vertices":vertices,"colors":colors,"normals":normals,"indices":indices}

func _publish(key:Vector2i,data:Dictionary)->void:
	if not requested.has(key) or resident.has(key) or resident.size()>=MAX_SECTORS:return
	var began:=Time.get_ticks_usec()
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=data.vertices
	arrays[Mesh.ARRAY_COLOR]=data.colors
	arrays[Mesh.ARRAY_NORMAL]=data.normals
	arrays[Mesh.ARRAY_INDEX]=data.indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var holder:=MeshInstance3D.new()
	holder.name="Horizon_%d_%d"%[key.x,key.y]
	holder.mesh=mesh;holder.material_override=material
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_position(holder,key)
	add_child(holder)
	resident[key]=holder
	published+=1
	max_upload_usec=maxi(max_upload_usec,Time.get_ticks_usec()-began)

func _process(_delta:float)->void:
	if world==null:return
	if worker!=null:
		if worker.is_alive():return
		var data:Variant=worker.wait_to_finish()
		worker=null
		if data is Dictionary:_publish(worker_key,data)
	# Maximum one mesh publication and one pure CPU preparation in a frame.
	while not pending.is_empty():
		var key:=pending.pop_front() as Vector2i
		if not requested.has(key) or resident.has(key):continue
		worker_key=key;worker=Thread.new()
		var snapshot=world.render_snapshot()
		if worker.start(_prepare.bind(snapshot,key))!=OK:worker=null
		break

func metrics()->Dictionary:
	return {"render_window_km":render_window_km,"coarse_sector_m":SECTOR_M,"coarse_loaded":resident.size(),"coarse_requested":requested.size(),"coarse_pending":pending.size()+(1 if worker!=null else 0),"coarse_triangles":resident.size()*TRIANGLES_PER_SECTOR,"coarse_max_upload_usec":max_upload_usec,"coarse_evictions":evicted,"coarse_publications":published,"coarse_bounds_m":[sector_start.x*SECTOR_M,sector_start.y*SECTOR_M,(sector_end.x+1)*SECTOR_M,(sector_end.y+1)*SECTOR_M]}

func _exit_tree()->void:
	if worker!=null:
		worker.wait_to_finish();worker=null
