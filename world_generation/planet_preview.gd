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
var new_button:Button
var generation_seed:=0

func _ready()->void:
	if not world.load_atlas():
		push_error("Invalid atlas");get_tree().quit(1);return
	material.vertex_color_use_as_albedo=true
	material.roughness=0.95
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	water_material.albedo_color=Color("#397a98")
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
	map=TextureRect.new();map.texture=load("res://data/planet_atlas.png");map.position=Vector2(12,120);map.size=Vector2(760,380);map.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;map.stretch_mode=TextureRect.STRETCH_SCALE;map.visible=false;root.add_child(map);map.gui_input.connect(_map_click)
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
	for node in chunks.values():node.queue_free()
	chunks.clear();pending.clear()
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
	label.text="ORIGINFALL  •  10,000,000,000,000 km²  •  seed %s\n%s | %s | %.2f° / %.2f° | chunks %d/25"%[world.world_seed,title,f.season,rad_to_deg(world.anchor_lat),rad_to_deg(world.anchor_lon),chunks.size()]

func _schedule()->void:
	var c:=Vector2i(floori(target.x/World.CHUNK_M),floori(target.z/World.CHUNK_M))
	var needed:Array[Vector2i]=[]
	for z in range(-2,3):
		for x in range(-2,3):needed.append(c+Vector2i(x,z))
	for key in chunks.keys():
		if key not in needed:
			chunks[key].queue_free();chunks.erase(key)
	pending.clear()
	for key in needed:
		if not chunks.has(key):pending.append(key)
	pending.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))

func _process(_delta:float)->void:
	if worker!=null:
		if not worker.is_alive():
			var generated=worker.wait_to_finish();worker=null;new_button.disabled=false
			if generated!=null:
				world=generated;map.texture=ImageTexture.create_from_image(world.map_image());_jump(0.18,0.4)
			else:label.text="Generation did not meet feature quotas. Try another seed."
		return
	if not pending.is_empty():
		_create_chunk(pending.pop_front())
		_update_camera()

func _create_chunk(c:Vector2i)->void:
	var holder:=Node3D.new();holder.position=Vector3(c.x*World.CHUNK_M,0,c.y*World.CHUNK_M);add_child(holder);chunks[c]=holder
	var ground:=MeshInstance3D.new();ground.mesh=world.build_chunk(c,day);ground.material_override=material;holder.add_child(ground)
	var wm:=world.build_water(c,day)
	if wm.get_surface_count()>0:
		var water:=MeshInstance3D.new();water.mesh=wm;water.material_override=water_material;holder.add_child(water)
	var groups:Dictionary={}
	for item in world.natural_instances(c,day):
		if not groups.has(item.asset):groups[item.asset]=[]
		groups[item.asset].append(item)
	for id in groups:
		var mesh:=_mesh_for(id)
		if mesh==null:continue
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=groups[id].size()
		for i in range(mm.instance_count):
			var item:Dictionary=groups[id][i]
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,item.rotation).scaled(Vector3.ONE*item.scale),item.position))
		var node:=MultiMeshInstance3D.new();node.multimesh=mm;holder.add_child(node)

func _mesh_for(id:String)->Mesh:
	if meshes.has(id):return meshes[id]
	var file:String=binds.get(id,"")
	if file.is_empty():return null
	var path:="res://natural_assets/"+file
	if not ResourceLoader.exists(path):return null
	# Only named R1 geometry; never instantiate a whole multi-asset pack.
	if not pack_cache.has(file):
		if pack_cache.size()>=8:pack_cache.erase(pack_cache.keys()[0])
		var ps:=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if ps==null:return null
		var tree:=ps.instantiate()
		var found:Dictionary={}
		_collect(tree,found)
		tree.free();pack_cache[file]=found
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
