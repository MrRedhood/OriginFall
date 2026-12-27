extends Node3D
## Development-only interactive world inspection, not game implementation.
const World=preload("res://planet_world.gd")
const Living=preload("res://game/scripts/living_world.gd")
const Motion=preload("res://vegetation_motion.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Pick=preload("res://game/scripts/asset_pick.gd")
const ProductionCatalog=preload("res://production_catalog.gd")
var profile_catalog
var profile_panel
var pointer_start:=Vector2.ZERO
var pointer_moved:=false
var touch_index:=-1
var last_pick_ms:=-1000
var last_touch_ms:=-1000

var living
var motion=Motion.new()
var wind_cache:Dictionary={}
var chunk_natural:Dictionary={}
var plant_chunks:Dictionary={}
var dirty_chunks:Dictionary={}
var falling_nodes:Array[Dictionary]=[]
var life_label:Label
var vegetation_bindings:Dictionary={}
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
	living=Living.new();add_child(living);living.vegetation_changed.connect(_vegetation_changed)
	profile_catalog=Profiles.new(ProductionCatalog.new())
	profile_panel=ProfilePanel.new();root.add_child(profile_panel)
	var vb=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	if vb is Dictionary:vegetation_bindings=vb
	label=Label.new();label.position=Vector2(18,12);label.add_theme_font_size_override("font_size",18);label.add_theme_color_override("font_color",Color.WHITE);label.add_theme_color_override("font_outline_color",Color("#17282b"));label.add_theme_constant_override("outline_size",6);root.add_child(label)
	var globe:=Button.new();globe.text="Planet map";globe.position=Vector2(18,76);root.add_child(globe);globe.pressed.connect(_toggle_map)
	new_button=Button.new();new_button.text="New planet";new_button.position=Vector2(284,76);root.add_child(new_button);new_button.pressed.connect(_start_new)
	var seasons:=Button.new();seasons.text="Next season";seasons.position=Vector2(148,76);root.add_child(seasons);seasons.pressed.connect(_season)
	var cut:=Button.new();cut.text="Cut tree";cut.position=Vector2(405,76);root.add_child(cut);cut.pressed.connect(func():living.cut_nearest())
	var save_life:=Button.new();save_life.text="Save life";save_life.position=Vector2(505,76);root.add_child(save_life);save_life.pressed.connect(func():living.request_save())
	var restore_life:=Button.new();restore_life.text="Load life";restore_life.position=Vector2(605,76);root.add_child(restore_life);restore_life.pressed.connect(func():living.request_restore())
	var days:=Button.new();days.text="+30 days";days.position=Vector2(710,76);root.add_child(days);days.pressed.connect(func():living.request_days(30))
	var year:=Button.new();year.text="+1 year";year.position=Vector2(825,76);root.add_child(year);year.pressed.connect(func():living.request_days(365))
	life_label=Label.new();life_label.position=Vector2(18,112);life_label.add_theme_color_override("font_outline_color",Color("#17282b"));life_label.add_theme_constant_override("outline_size",5);root.add_child(life_label)
	map=TextureRect.new();map.texture=ImageTexture.create_from_image(world.environment_map_image());map.position=Vector2(12,145);map.size=Vector2(760,380);map.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;map.stretch_mode=TextureRect.STRETCH_SCALE;map.visible=false;root.add_child(map);map.gui_input.connect(_map_click)
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/natural_asset_bindings.json"))
	for row in data:binds[row.id]=row.path.get_file()
	binds["PRS-000117"]="Gravemica_Cave_Exterior.glb"
	# Deterministically choose an actual eligible wooded habitat, not merely a
	# macro biome label. This gives the living preview an honest tree fixture.
	var found:=false
	for i in range(world.environment.provinces.size()):
		if world.environment.provinces[i] not in [6,42,44]:continue
		var p:=world.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:=world.sample(p[0],p[1],180)
		if sample.water!="none":continue
		var eligible:Array=world.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,p[0])
		var trees:=false
		for plant_id in eligible:
			var id:="PLT-%06d"%int(plant_id)
			if vegetation_bindings.get(id,{}).get("can_fell",false):trees=true;break
		if trees:
			_jump(p[0],p[1]);found=true;break
	if not found:_jump(.18,.4)

func _toggle_map()->void:
	map_open=not map_open;map.visible=map_open
	if map_open and profile_panel!=null:profile_panel.close_profile()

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
	if profile_panel!=null:profile_panel.close_profile()
	for node in chunks.values():node.queue_free()
	chunks.clear();pending.clear();decoration_queue.clear();chunk_natural.clear();plant_chunks.clear();dirty_chunks.clear();falling_nodes.clear()
	if living!=null:living.clear_watches()
	# Mesh resource caches are bounded to the current biome; no global asset residency.
	meshes.clear();pack_cache.clear();wind_cache.clear()
	world.set_anchor(lat,lon);target=Vector3.ZERO
	if living!=null:living.focus(world,lat,lon)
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
			for item in chunk_natural.get(key,[]):plant_chunks.erase(item.id)
			chunk_natural.erase(key);dirty_chunks.erase(key)
			if living!=null:living.unwatch_chunk(key)
	pending.clear()
	for key in needed:
		if not chunks.has(key) and not (chunk_worker!=null and job_revision==stream_revision and key==job_cell):pending.append(key)
	pending.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))
	if living!=null:
		var ll:=world.geodesic(world.anchor_lat,world.anchor_lon,target.x,-target.z)
		living.focus(world,ll[0],ll[1])

func _process(_delta:float)->void:
	if living!=null and life_label!=null:life_label.text=living.status_text()
	_update_vegetation_motion()
	if worker!=null:
		if not worker.is_alive():
			var generated=worker.wait_to_finish();worker=null;new_button.disabled=false
			if generated!=null:
				world=generated;map.texture=ImageTexture.create_from_image(world.environment_map_image());_jump(0.18,0.4)
			else:label.text="Generation did not meet feature quotas. Try another seed."
		return
	_process_dirty_vegetation()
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
	chunk_natural[c]=prepared.natural
	if living!=null:living.watch_chunk(c,prepared.natural)
	for item in prepared.natural:plant_chunks[item.id]=c
	_queue_life_decorations(c,holder)

func _queue_life_decorations(c:Vector2i,holder:Node3D)->void:
	var groups:Dictionary={}
	for raw in chunk_natural.get(c,[]):
		var item:Dictionary=raw.duplicate(true)
		var asset:String=item.asset
		var v:Dictionary=living.vegetation_visual(item.id,asset) if living!=null else {"visible":true,"state":"mature","mesh":asset+"_R1"}
		if not v.visible:continue
		var mesh_name:String=v.mesh
		var falling:bool=v.state=="falling"
		var key:=mesh_name+(":"+str(item.id) if falling else "")
		item.growth_scale=v.get("growth_scale",1.0)
		if not groups.has(key):groups[key]={"asset":asset,"mesh":mesh_name,"falling":falling,"items":[]}
		groups[key].items.append(item)
	for key in groups:
		var group:Dictionary=groups[key]
		decoration_queue.append({"cell":c,"revision":stream_revision,"holder":holder,"id":group.asset,"mesh_name":group.mesh,"falling":group.falling,"items":group.items})

func _vegetation_changed(ids:Array)->void:
	for id in ids:
		if plant_chunks.has(id):dirty_chunks[plant_chunks[id]]=true

func _process_dirty_vegetation()->void:
	if dirty_chunks.is_empty():return
	var c=dirty_chunks.keys()[0];dirty_chunks.erase(c)
	if not chunks.has(c):return
	var holder:Node3D=chunks[c]
	for i in range(decoration_queue.size()-1,-1,-1):
		if decoration_queue[i].cell==c:decoration_queue.remove_at(i)
	for node in holder.get_children():
		if node is MultiMeshInstance3D:node.queue_free()
	_queue_life_decorations(c,holder)

func _update_vegetation_motion()->void:
	if living==null:return
	for mesh in wind_cache.values():
		motion.update_weather(mesh,living.climate,living.visual_seconds)
	for i in range(falling_nodes.size()-1,-1,-1):
		var row:Dictionary=falling_nodes[i]
		if not is_instance_valid(row.node):falling_nodes.remove_at(i);continue
		var v:Dictionary=living.vegetation_visual(row.item.id,row.item.asset)
		if not v.visible or v.state!="falling":
			row.node.multimesh.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ZERO),row.base.origin));falling_nodes.remove_at(i);continue
		row.node.multimesh.set_instance_transform(0,living.journal.apply_visual(row.base,v))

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
		var mesh:=_cached_mesh(id,file,q.get("mesh_name",id+"_R1"))
		if mesh!=null:
			var start:=Time.get_ticks_msec()
			var mm:MultiMesh
			if vegetation_bindings.has(id):
				var mkey:String=q.get("mesh_name",id+"_R1")
				if not wind_cache.has(mkey):
					if wind_cache.size()>=64:wind_cache.erase(wind_cache.keys()[0])
					wind_cache[mkey]=motion.build_mesh(mesh,vegetation_bindings[id],"R1")
				var wind_mesh:Mesh=wind_cache[mkey]
				motion.update_weather(wind_mesh,living.climate if living!=null else {},living.visual_seconds if living!=null else 0.0)
				var base_mesh:=_cached_mesh(id,file,id+"_R1")
				var adjusted:Array=[]
				for raw in q.items:
					var item:Dictionary=raw.duplicate(true)
					var growth:float=item.get("growth_scale",1.0)
					if growth<.999 and base_mesh!=null:item.scale*=clampf(base_mesh.get_aabb().size.y*growth/maxf(.01,mesh.get_aabb().size.y),.08,6.0)
					adjusted.append(item)
				mm=motion.prepare_multimesh(wind_mesh,adjusted)
			else:
				mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=q.items.size()
				for j in range(mm.instance_count):
					var item:Dictionary=q.items[j]
					mm.set_instance_transform(j,Transform3D(Basis(Vector3.UP,item.rotation).scaled(Vector3.ONE*item.scale),item.position))
			var node:=MultiMeshInstance3D.new();node.multimesh=mm;q.holder.add_child(node)
			node.set_meta("inspect_items",q.items)
			if q.get("falling",false) and mm.instance_count==1:
				falling_nodes.append({"node":node,"item":q.items[0],"base":mm.get_instance_transform(0)})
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

func _cached_mesh(id:String,file:String,mesh_name:String="")->Mesh:
	var selected:=mesh_name if not mesh_name.is_empty() else id+"_R1"
	if meshes.has(selected):return meshes[selected]
	if not pack_cache.has(file):return null
	for meshname in pack_cache[file]:
		if str(meshname)==selected or (selected==id+"_R1" and str(meshname).replace("_","-").contains(id) and str(meshname).ends_with("R1")):
			if meshes.size()>=48:meshes.erase(meshes.keys()[0])
			meshes[selected]=pack_cache[file][meshname];return meshes[selected]
	return null

func _collect(n:Node,found:Dictionary)->void:
	if n is MeshInstance3D:
		var nm:=str(n.name)
		if nm.ends_with("R1") or nm.ends_with("_seedling") or nm.ends_with("_harvested") or nm.ends_with("_dead") or nm.ends_with("_vegetative") or nm.ends_with("_flowering") or nm.ends_with("_stressed"):
			found[nm]=n.mesh
	for child in n.get_children():_collect(child,found)

func _inspect_candidates()->Array:
	var candidates:Array=[]
	for holder in chunks.values():
		if not is_instance_valid(holder):continue
		for n in holder.get_children():
			if not n is MultiMeshInstance3D or n.is_queued_for_deletion() or not n.is_visible_in_tree() or not n.has_meta("inspect_items"):continue
			var mm:MultiMesh=n.multimesh
			if mm==null or mm.mesh==null:continue
			var items:Array=n.get_meta("inspect_items")
			for i in range(mini(mm.instance_count,items.size())):
				var xf:Transform3D=n.global_transform*mm.get_instance_transform(i)
				if absf(xf.basis.determinant())<.0000001:continue
				var item:Dictionary=items[i]
				candidates.append({"id":item.id,"asset":item.asset,"kind":"natural","bounds":mm.mesh.get_aabb(),"transform":xf})
	if living!=null and living.presenter!=null:candidates.append_array(living.presenter.inspection_candidates())
	if has_method("construction_inspection_candidates"):candidates.append_array(call("construction_inspection_candidates"))
	return candidates

func inspect_screen(pos:Vector2)->Dictionary:
	if map_open or camera==null:return {}
	var hit:=Pick.nearest(camera.project_ray_origin(pos),camera.project_ray_normal(pos),_inspect_candidates())
	if hit.is_empty():return {}
	var observed:Dictionary={}
	var asset:String=hit.asset
	if hit.kind=="animal":
		for actor in living.actor_snapshots:
			if actor.id!=hit.id:continue
			observed={"Observed life stage":actor.get("life_stage","unknown"),"Activity":actor.get("action","unknown"),"Age (game days)":int(actor.get("age_days",0)),"Health":"%.0f%%"%(actor.get("health",0)/10.0)}
			if actor.get("represented_count",1)>1:observed["Visible group represents"]=int(actor.represented_count)
			break
		if profile_catalog.definition(asset).is_empty():asset=str(hit.get("adult",asset))
	elif hit.kind=="natural":
		observed["World object"]="Observed exterior at current location"
		if living!=null and living.focus_job==null and living.plants!=null:
			var row:Dictionary=living.plants.view(hit.id)
			if not row.is_empty():
				observed["Current growth stage"]=row.get("stage","unknown")
				observed["Remaining edible units"]=int(row.get("edible",0))
				observed["Remaining wood units"]=int(row.get("wood",0))
		if str(hit.id).begins_with("DETAIL:"):observed["Availability"]="Decorative terrain; not an authoritative resource stock."
	return profile_catalog.inspect(asset,hit.id,observed)

func _tap_profile(pos:Vector2)->void:
	if Time.get_ticks_msec()-last_pick_ms<100:return
	last_pick_ms=Time.get_ticks_msec()
	var selected:=inspect_screen(pos)
	if not selected.is_empty():profile_panel.open_profile(selected)

func _unhandled_input(e:InputEvent)->void:
	if map_open:return
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION and (touch_index>=0 or Time.get_ticks_msec()-last_touch_ms<250):return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=clampf(zoom*0.88,35,600)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=clampf(zoom*1.12,35,600)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				pointer_start=e.position;pointer_moved=false;dragging=true
			else:
				if dragging and not pointer_moved and pointer_start.distance_to(e.position)<12:_tap_profile(e.position)
				dragging=false
			last_mouse=e.position
			return
		else:return
	elif e is InputEventMouseMotion and dragging:
		if pointer_start.distance_to(e.position)<12 and not pointer_moved:return
		pointer_moved=true;target+=Vector3(-e.relative.x,0,-e.relative.y)*zoom/550
	elif e is InputEventScreenTouch:
		last_touch_ms=Time.get_ticks_msec()
		if e.pressed and touch_index<0:
			touch_index=e.index;pointer_start=e.position;pointer_moved=false
		elif not e.pressed and touch_index==e.index:
			if not pointer_moved and pointer_start.distance_to(e.position)<12:_tap_profile(e.position)
			touch_index=-1
		return
	elif e is InputEventScreenDrag:
		last_touch_ms=Time.get_ticks_msec()
		if pointer_start.distance_to(e.position)<12 and not pointer_moved:return
		pointer_moved=true;target+=Vector3(-e.relative.x,0,-e.relative.y)*zoom/550
	elif e is InputEventMagnifyGesture:
		pointer_moved=true;zoom=clampf(zoom/e.factor,35,600)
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
