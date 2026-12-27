extends Node3D
## Development-only interactive world inspection, not game implementation.
const World=preload("res://planet_world.gd")
var world:=World.new()
var chunks:Dictionary={}
var pending:Array[Vector2i]=[]
var camera:Camera3D
var label:Label
var map:TextureRect
var target:=Vector3.ZERO
var zoom:=260.0
var material:=StandardMaterial3D.new()
var water_material:=StandardMaterial3D.new()
var binds:Dictionary={}
var meshes:Dictionary={}
var pack_cache:Dictionary={}
var day:=180
var dragging:=false
var last_mouse:=Vector2.ZERO
var map_open:=false
var worker:Thread
var chunk_worker:Thread
var stream_revision:=0
var job_revision:=-1
var job_cell:=Vector2i.ZERO
var needed_cells:Array[Vector2i]=[]
var max_chunk_apply_ms:=0
var max_decoration_apply_ms:=0
var decoration_queue:Array[Dictionary]=[]
var pack_requests:Dictionary={}
var pack_failures:Dictionary={}
var new_button:Button
var generation_seed:=0

func _ready()->void:
	if not world.load_atlas():
		push_error("Invalid atlas");get_tree().quit(1);return
	material.vertex_color_use_as_albedo=true
	material.roughness=0.95
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	water_material.albedo_color=Color.WHITE
	water_material.vertex_color_use_as_albedo=true
	water_material.roughness=0.24
	water_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,-36,0);sun.light_energy=1.15
	add_child(sun)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#a1c3d1")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#bfc8c1")
	env.environment.ambient_light_energy=0.75
	add_child(env)
	camera=Camera3D.new()
	camera.near=0.5;camera.far=2500.0;camera.fov=52
	add_child(camera);camera.current=true
	var layer:=CanvasLayer.new();add_child(layer)
	var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;layer.add_child(root)
	label=Label.new();label.position=Vector2(18,12);label.add_theme_font_size_override("font_size",18);label.add_theme_color_override("font_color",Color.WHITE);label.add_theme_color_override("font_outline_color",Color("#17282b"));label.add_theme_constant_override("outline_size",6);root.add_child(label)
	var globe:=Button.new();globe.text="Planet map";globe.position=Vector2(18,76);root.add_child(globe);globe.pressed.connect(_toggle_map)
	new_button=Button.new();new_button.text="New planet";new_button.position=Vector2(284,76);root.add_child(new_button);new_button.pressed.connect(_start_new)
	var seasons:=Button.new();seasons.text="Next season";seasons.position=Vector2(148,76);root.add_child(seasons);seasons.pressed.connect(_season)
	map=TextureRect.new();map.texture=ImageTexture.create_from_image(world.environment_map_image());map.position=Vector2(12,120);map.size=Vector2(760,380);map.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;map.stretch_mode=TextureRect.STRETCH_SCALE;map.visible=false;root.add_child(map);map.gui_input.connect(_map_click)
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/natural_asset_bindings.json"))
	for row in data:binds[row.id]=row.path.get_file()
	binds["PRS-000117"]="Gravemica_Cave_Exterior.glb"
	# A reasonable forest/grassland inspection point. The map can jump anywhere.
	for y in range(180,320):
		var found:=false
		for x in range(20,980):
			if world.field(Vector2i(x,y)).biome==2:
				var p:=world.center(Vector2i(x,y));_jump(p[0],p[1]);found=true;break
		if found:break

func _toggle_map()->void:
	map_open=not map_open;map.visible=map_open

func _map_click(event:InputEvent)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var uv:Vector2=event.position/map.size
		_jump(asin(clampf(1-2*uv.y,-1,1)),uv.x*TAU-PI)
		_toggle_map()

func _season()->void:
	day=(day+91)%365
	_jump(world.anchor_lat,world.anchor_lon)

func _jump(lat:float,lon:float)->void:
	stream_revision+=1
	for node in chunks.values():node.queue_free()
	chunks.clear();pending.clear();decoration_queue.clear()
	# Mesh resource caches are bounded to the current biome; no global asset residency.
	meshes.clear();pack_cache.clear()
	world.set_anchor(lat,lon);target=Vector3.ZERO
	_update_camera();_schedule()

func _update_camera()->void:
	camera.position=target+Vector3(0,zoom*0.8,zoom*0.78)
	camera.look_at(target,Vector3.UP)
	var f:=world.local_sample(target.x,target.z,day)
	var title:String=World.BIOMES[f.biome]
	if f.ocean>0:title=world.features.oceans[f.ocean-1].name
	elif f.forest_id>0:title=world.features.forests[f.forest_id-1].name+" • "+title
	label.text="ORIGINFALL  •  10,000,000,000,000 km²  •  seed %s\n%s | %s | %.1f°C | %s | chunks %d/25"%[world.world_seed,f.get("landform",title),f.season,f.temp,f.get("soil_type","terrain"),chunks.size()]

func _schedule()->void:
	var c:=Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M))
	var needed:Array[Vector2i]=[]
	for z in range(-2,3):
		for x in range(-2,3):needed.append(c+Vector2i(x,z))
	needed_cells=needed
	for key in chunks.keys():
		if key not in needed:
			chunks[key].queue_free();chunks.erase(key)
	pending.clear()
	for key in needed:
		if not chunks.has(key) and not (chunk_worker!=null and job_revision==stream_revision and key==job_cell):pending.append(key)
	pending.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))

func _process(_delta:float)->void:
	if worker!=null:
		if not worker.is_alive():
			var generated=worker.wait_to_finish();worker=null;new_button.disabled=false
			if generated!=null:
				world=generated;map.texture=ImageTexture.create_from_image(world.environment_map_image());_jump(0.18,0.4)
			else:label.text="Generation did not meet feature quotas. Try another seed."
		return
	_process_decorations()
	if chunk_worker!=null:
		if chunk_worker.is_alive():return
		var prepared=chunk_worker.wait_to_finish();chunk_worker=null
		if job_revision==stream_revision and job_cell in needed_cells and not chunks.has(job_cell):
			var began:=Time.get_ticks_msec()
			_create_chunk(job_cell,prepared)
			max_chunk_apply_ms=maxi(max_chunk_apply_ms,Time.get_ticks_msec()-began)
			_update_camera()
	if not pending.is_empty():
		job_cell=pending.pop_front();job_revision=stream_revision
		var snapshot=world.render_snapshot()
		chunk_worker=Thread.new()
		chunk_worker.start(_prepare.bind(snapshot,job_cell,day))

func _prepare(snapshot,c:Vector2i,d:int)->Dictionary:
	return snapshot.prepare_chunk_data(c,d)

func _create_chunk(c:Vector2i,prepared:Dictionary)->void:
	var holder:=Node3D.new();holder.position=Vector3(c.x*World.CHUNK_M,0,c.y*World.CHUNK_M);add_child(holder);chunks[c]=holder
	var ground:=MeshInstance3D.new();ground.mesh=world.mesh_from_prepared(prepared,false);ground.material_override=material;holder.add_child(ground)
	var wm:=world.mesh_from_prepared(prepared,true)
	if wm.get_surface_count()>0:
		var water:=MeshInstance3D.new();water.mesh=wm;water.material_override=water_material;holder.add_child(water)
	var groups:Dictionary={}
	for item in prepared.natural:
		if not groups.has(item.asset):groups[item.asset]=[]
		groups[item.asset].append(item)
	for id in groups:
		decoration_queue.append({"cell":c,"revision":stream_revision,"holder":holder,"id":id,"items":groups[id]})

func _process_decorations()->void:
	# Drop groups from unloaded chunks and stale anchors. At most two engine
	# background requests; one small instancing group per frame.
	for i in range(decoration_queue.size()-1,-1,-1):
		var q:=decoration_queue[i]
		if q.revision!=stream_revision or not is_instance_valid(q.holder) or not chunks.has(q.cell) or chunks[q.cell]!=q.holder:decoration_queue.remove_at(i)
	for file in pack_requests.keys():
		var path:String=pack_requests[file]
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		pack_requests.erase(file)
		if state!=ResourceLoader.THREAD_LOAD_LOADED:
			pack_failures[file]=true;continue
		var ps:=ResourceLoader.load_threaded_get(path) as PackedScene
		if ps==null:pack_failures[file]=true;continue
		var start:=Time.get_ticks_msec()
		var tree:=ps.instantiate()
		var found:Dictionary={}
		_collect(tree,found);tree.free()
		if pack_cache.size()>=8:pack_cache.erase(pack_cache.keys()[0])
		pack_cache[file]=found
		max_decoration_apply_ms=maxi(max_decoration_apply_ms,Time.get_ticks_msec()-start)
		return
	for i in range(decoration_queue.size()):
		var q:=decoration_queue[i]
		var id:String=q.id
		var file:String=binds.get(id,"")
		if file.is_empty() or pack_failures.has(file):
			decoration_queue.remove_at(i);return
		var mesh:=_cached_mesh(id,file)
		if mesh!=null:
			var start:=Time.get_ticks_msec()
			var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=q.items.size()
			for j in range(mm.instance_count):
				var item:Dictionary=q.items[j]
				mm.set_instance_transform(j,Transform3D(Basis(Vector3.UP,item.rotation).scaled(Vector3.ONE*item.scale),item.position))
			var node:=MultiMeshInstance3D.new();node.multimesh=mm;q.holder.add_child(node)
			decoration_queue.remove_at(i)
			max_decoration_apply_ms=maxi(max_decoration_apply_ms,Time.get_ticks_msec()-start)
			return
		if pack_cache.has(file):
			# Checked pack without the needed mesh is a genuine binding error.
			push_warning("Missing named R1 mesh: "+id+" in "+file);decoration_queue.remove_at(i);return
		if not pack_requests.has(file) and pack_requests.size()<2:
			var path:="res://natural_assets/"+file
			if not ResourceLoader.exists(path):
				pack_failures[file]=true;decoration_queue.remove_at(i);return
			var error:=ResourceLoader.load_threaded_request(path,"PackedScene",true,ResourceLoader.CACHE_MODE_IGNORE)
			if error==OK:pack_requests[file]=path
			else:pack_failures[file]=true
			return

func _cached_mesh(id:String,file:String)->Mesh:
	if meshes.has(id):return meshes[id]
	if not pack_cache.has(file):return null
	for meshname in pack_cache[file]:
		if str(meshname).replace("_","-").contains(id) and str(meshname).ends_with("R1"):
			if meshes.size()>=32:meshes.erase(meshes.keys()[0])
			meshes[id]=pack_cache[file][meshname];return meshes[id]
	return null

func _collect(n:Node,found:Dictionary)->void:
	if n is MeshInstance3D and str(n.name).ends_with("R1"):
		found[str(n.name)]=n.mesh
	for child in n.get_children():_collect(child,found)

func _unhandled_input(e:InputEvent)->void:
	if map_open:return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=clampf(zoom*0.88,35,600)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=clampf(zoom*1.12,35,600)
		elif e.button_index==MOUSE_BUTTON_LEFT:dragging=e.pressed;last_mouse=e.position
	elif e is InputEventMouseMotion and dragging:
		target+=Vector3(-e.relative.x,0,-e.relative.y)*zoom/550
	elif e is InputEventScreenDrag:
		target+=Vector3(-e.relative.x,0,-e.relative.y)*zoom/550
	elif e is InputEventMagnifyGesture:
		zoom=clampf(zoom/e.factor,35,600)
	else:return
	# Rebase before coordinates are large. Global atlas queries remain double precision.
	if absf(target.x)>10000 or absf(target.z)>10000:
		var p:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z);_jump(p[0],p[1]);return
	target.y=world.local_sample(target.x,target.z,day).height-world.anchor_height
	_update_camera();_schedule()

func _start_new()->void:
	if worker!=null:return
	generation_seed=int(Time.get_unix_time_from_system())*1000+int(randi()%1000)
	new_button.disabled=true;label.text="Generating new 10 trillion km² planet offline…"
	worker=Thread.new();worker.start(_generate.bind(generation_seed))
func _generate(seed:int):
	var generated:=World.new()
	if generated.new_world(seed):return generated
	return null
func _exit_tree()->void:
	if worker!=null:worker.wait_to_finish()
	if chunk_worker!=null:chunk_worker.wait_to_finish()
